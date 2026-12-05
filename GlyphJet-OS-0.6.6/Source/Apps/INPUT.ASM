bits 32
org 0x40000000
db "FEX1"
dd start - $$

start:
    jmp .first
    mov ebx, 1
.first:
    mov ebx, answer - padding + 40
    jmp finish
padding: db 0, 0
answer:
    nop

finish:
    jmp .first
    mov ebx, 2
.first:
    mov eax, 1
    int 0x80
