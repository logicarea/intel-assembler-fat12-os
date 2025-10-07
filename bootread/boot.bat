fasm boot
tlink boot /t /x
@ECHO OFF
del boot.bin
ren boot.com boot.bin
del boot.obj