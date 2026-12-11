bits 32
org 0x40000000
db 'FEX1'
dd start - $$

; GlyphJet OS 0.6.8 HB-10P edition: open the MSX cartridge browser.
start:
    mov eax, 24
    int 0x80

    ; The standard 0.6.8 kernel returns here instead.
    mov esi, needs_kernel
.next:
    lodsb
    test al, al
    jz .exit
    movzx ebx, al
    mov eax, 3
    int 0x80
    jmp .next
.exit:
    mov ebx, 1
    mov eax, 1
    int 0x80

needs_kernel db 'Use the GlyphJet OS 0.6.8 HB-10P edition.', 10, 0
