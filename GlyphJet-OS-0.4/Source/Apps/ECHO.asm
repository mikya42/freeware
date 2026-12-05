bits 32
org 0x40000000
db 'FEX1'
dd start - $$

start:
    mov esi, prompt
.banner:
    lodsb
    test al, al
    jz .read
    movzx ebx, al
    mov eax, 3
    int 0x80
    jmp .banner
.read:
    mov eax, 4
    int 0x80
    test eax, eax
    jz .read
    cmp al, 10
    je .finish
    mov ebx, eax
    mov eax, 3
    int 0x80
    jmp .read
.finish:
    xor ebx, ebx
    mov eax, 1
    int 0x80

prompt db 'Type a line, then press Return: ', 0
