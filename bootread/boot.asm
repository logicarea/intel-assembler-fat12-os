;Загрузочный сектор для AsmOs
;

.model tiny
.code
.386P
	org 0100H
bb:					;Booter Begin
	db	0EBh
	db	pp2-pp1
pp1:
	nop			;Иначе продукты Microsoft глючат...
	;Важные только для ДОСа данные:
	db	'FASTSOFT'
	dw	512		;Байт в секторе
	db	1		;Секторов в кластере
	dw	1		;Секторов в резерве для FAT
	db	2		;Кол-во  FAT
	dw	224		;Число элементов в корне
	dw	2880		;Общее число секторов
	db	0F0h		;Описатель (дескриптор) накопителя 1.44
	dw	9		;Число секторов в FAT	
	dw	18		;Секторов на дороге - for 1.44
	dw	2 		;Количество поверхностей - 2
	dd	0		;Hidden секторов for PART<32
	dd	0		;>32 Mbytes
	dw	0		;Общее кол-во секторов for PART>32
	db	29h		;Сигнатура какая-то
	db	1;(sbuf-bb)/512+1	;\________;Размер загрузчика в секторах 39
	db	0		; |Место серийного номера диска
	dw	0FADEh		;/~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
	db	'AsmOs MUSIC'	;Label
	db	'HPFS    '	;Идентификатор файловой системы.
pp2:
	cld
	cli
	xor	ax,ax
	mov	es,ax
	mov	ds,ax
	mov	ss,ax
	mov	sp,7c00h
	sti

					;Вывод надписи об уСпешном старте.
mov	si,7b00h+offset starting	;7b00h=(7c00h учетом -100h досовой проги)
call	texttype1
	;Прочтем FAT в память - может пригодится :)
	mov	bx,offset sbuf+512+7b00h
	mov	cx,2
	mov	ax,0209h	;Прочитать.девять секторов.
	cwd			;Очистить DX
	int	13h
	;FAT начинается сразу за буфером sbuf (обем его=512)

;-------------------------------------------------------------------------
;    Поиск в корневом каталоге файла "KERNELL.X" и его загрузка в память!
;-------------------------------------------------------------------------
	;Корневой каталог дискеты - это [0,1,2...0,1,15] сектора!
	mov	cx,2		;Со второго сектора
	mov	dx,0100h	;Второй стороны флоппи.
	mov	bx,offset sbuf+7b00h

read_begin:
	mov	ax,0201h	;чтение,один.
	int	13h
	jc	short all_read	;Ошибка.
	;Анализ прочитанного:
	mov	ax,0e00h+'>'
	int	10h

	mov	di,bx				;Сначала буффера.
	mov	bp,16				;max 16 записей в каталоге
analyz:
	push	cx	;<---------------------------------------\
	push	di
	mov	si,offset filename+7b00h			;|
	dec	bp
	mov	cx,11				;FILENAMEEXT	;|
	repe	cmpsb						;|
	;Иначе: продолжить просмотр:				;|
	pop	di
	pop	cx	;<---------------------------------------/
	je	short found
	or	bp,bp
	jz	short rep_read
	;Иначе: просматривать буффер дальше.
	add	di,20h			;pop di+20h - след. надпись
	jmp	analyz
rep_read:
	cmp	cl,15		;не последний ли мы сейчас прочитали?
	jae	short all_read	;Или конец или что-то с триггерами в CX.
	;Иначе прочитать следующий сектор:
	inc	cl
	jmp	read_begin
all_read:
	;Все прочитано и ничего "хорошего" не найдено.
	mov	si,offset no_kernell+7b00h
	call	texttype1
	xor	ax,ax
	int	16h
reboot:
	db	0eah				;REBOOT!
	dw	0
	dw	0ffffh
found:
	mov	si,offset reading+7b00h
	call	texttype1
	;Прочитать весь "KERNELL XYZ"
	;По кластерам через FAT!
	;Прочитать первый кластер:
	;di=kernell ext

	mov	ebp,dword ptr [di+1ch]	;Размер
	mov	ax,word ptr [di+1ah]	;начальный номер кластера

	mov	si,offset sbuf+512+7b00h	;FAT!
				;Чтение файла в цикле в адрес 0000:7C00+512+2
	mov	di,1000h
	mov	es,di
	xor	bx,bx
				;НОВЫЙ СЕГМЕНТ ДЛЯ ПРОГРАММЫ.
readcluster:
	;Прочитать очередной кластер (1.44:сектор)
	push	ax		;Этот кластер
	mov	cx,ax
	add	cx,1+9*2+14-1	;BOOT+FAT+ROOT-MICROSOFT_GLUK#2
	call	_TSScalc_
	mov	ax,0201h	;Читать, один.
	int	13h
	mov	ax,0e00h+'s'
	int	10h
	add	bx,512		;след. кусок.
	pop	ax
	;Найти в FAT:
	;OFFSET= (ax*3)/2
	mov	cx,ax	;Алгоритм можно красивее отгрохать.
	add	ax,ax
	add	ax,cx
	shr	ax,1	;Разделить на два.
	mov	di,si
	add	di,ax
	mov	ax,word ptr ds:[di]	;FAT начинается со второго кластера.
	bt	cx,0	;Set CF если в число нечетное.
	jnc	short no_roll
	shr	ax,4
no_roll:
	and	ax,0fffh
	;ax - новое значение кластера !!!
	cmp	ax,0ff8h
	jb	readcluster
	;Иначе - это последний кластер

lastcluster:
	;прочитан последний кластер файла.
	;Вывести содержимое файла на экран:
	mov	ax,3
	int	10h
	mov	cx,bp
	mov	ax,1000h
	mov	ds,ax
	xor	si,si
	mov	ah,0eh
outfile:
	lodsb
	int	10h
	loop	outfile
	xor	ax,ax
	int	16h
	jmp	reboot	

;================== ПОДПРОГРАММЫ =========================
;=========================================================
texttype1:
	mov	ah,0eh
texttypeccl:
	lodsb
	or	al,al
	jz	short iss1
	int	10h
	jmp	texttypeccl
iss1:
	ret
;===============================
filename	db	"KOLODIN TXT"
starting	db	'Search...',0
reading		db	13,10,'Reading...',0
no_kernell	db	13,10,'FASTSOFT.TXT not found!',0
include lba.inc
		org	300h-2
		db	055h,0AAh	;Зачем и отнимали 2
;;;;;;;;;КОНЕЦ ПЕРВОГО СЕКТОРА;;;;;;;;;;;
sbuf:		;Буфер для сектора.
end bb
