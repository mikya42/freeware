bits 32
org 0x40000000
db 'FEX1'
dd start - $$

start:
    mov esi, message
.next:
    lodsb
    test al, al
    jz .finish
    movzx ebx, al
    mov eax, 3
    int 0x80
    jmp .next
.finish:
    xor ebx, ebx
    mov eax, 1
    int 0x80

message db 'Hello from a separately loaded GlyphJet OS app!', 10, 0
