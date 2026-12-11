; Print a message from a GlyphJet FEX1 app.
bits 32
org 0x40000000
db 'FEX1'
dd start - $$

start:
    mov eax, 3
    mov ebx, 'G'
    int 0x80
    mov eax, 3
    mov ebx, 'J'
    int 0x80
    mov eax, 1
    xor ebx, ebx
    int 0x80
