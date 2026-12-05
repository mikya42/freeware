bits 32
org 0x40000000
db 'FEX1'
dd start - $$
start:
    mov eax, 14
    int 0x80
    ud2
