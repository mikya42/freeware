bits 32
org 0x40000000
db 'FEX1'
dd start - $$

start:
    sub esp, 2064
    mov esi, prompt
    call print
    mov edi, esp
    xor ebp, ebp
.key:
    mov eax, 4
    int 0x80
    test eax, eax
    jz .key
    cmp al, 27
    je .done
    cmp al, 10
    je .open
    cmp al, 8
    je .erase
    cmp al, 33
    jb .key
    cmp al, 126
    ja .key
    cmp ebp, 12
    jae .key
    mov [edi + ebp], al
    inc ebp
    call put
    jmp .key
.erase:
    test ebp, ebp
    jz .key
    dec ebp
    call put
    jmp .key
.open:
    mov al, 10
    call put
    mov byte [edi + ebp], 0
    mov ebx, edi
    lea ecx, [edi + 16]
    mov edx, 2048
    mov eax, 8
    int 0x80
    cmp eax, -1
    je .error
    mov ecx, eax
    lea esi, [edi + 16]
.next:
    test ecx, ecx
    jz .newline
    lodsb
    dec ecx
    cmp al, 13
    je .next
    cmp al, 10
    je .show
    cmp al, 32
    jb .binary
    cmp al, 126
    jbe .show
.binary:
    mov al, '.'
.show:
    call put
    jmp .next
.newline:
    mov al, 10
    call put
.done:
    xor ebx, ebx
    jmp .exit
.error:
    mov esi, failure
    call print
    mov ebx, 1
.exit:
    mov eax, 1
    int 0x80

print:
    lodsb
    test al, al
    jz .done
    call put
    jmp print
.done:
    ret

put:
    movzx ebx, al
    mov eax, 3
    int 0x80
    ret

prompt db 'FAT16 text viewer. Enter an 8.3 filename (Esc cancels): ', 0
failure db 'Cannot read file (missing, read error, or more than 2048 bytes).', 10, 0
