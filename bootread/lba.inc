;╔════════════════════════════════════╗╔══════════╗
;║      Track-Side-Sector Calculator  ║║          ║
;╚════════════════════════════════════╝╚══════════╝
_TSSCalc_:
; INPUT: cx-логический номер сектора
;OUTPUT: ФИЗИЧЕСКИЙ АДРЕС СЕКТОРА: cx=ДОРОЖКА,СЕКТОР; DX=СТОРОНА,0
        push    ax
        push    bx
;Надо сейчас прибавить к cx число секторов системы: BOOT,VSBM,MASTERNODE=1sect
        xor     dx,dx           ;На всех
	dec	cx
        push    cx
        push    cx
        pop     ax
	mov	CL,36
	div	CL
	mov     BL,AL           ;СОХРАНИТЬ НОМЕР ДОРОЖКИ.
        cbw
        mul     cl
        pop     cx
        sub     cx,ax           ;Отнять все сектора в "целых" дорожках
        PUSH    CX
        PUSH    CX
        POP     AX
        MOV     CL,18
        div     CL
        MOV     BH,AL           ;СТОРОНА.
        CBW
        MUL     cl
        POP     CX
        SUB     CX,AX
	inc	cx
        ;ТЕПЕРЬ CL=НОМЕР СЕКТОРА
        mov     ch,bl
        mov     dh,bh
        ;dl остается равным нулю.
        pop     bx
        pop     ax
        ret
