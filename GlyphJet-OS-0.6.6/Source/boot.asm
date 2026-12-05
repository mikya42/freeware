bits 16
org 0x7c00

    jmp 0x0000:start
start:
    cli
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00
    cld
    mov [drive], dl
    sti

    ; Establish 80x25 VGA text mode.
    mov ax, 3
    int 0x10

    ; Transfer one sector at a time so the same image boots from floppy and IDE.
    mov dl, [drive]
    test dl, 0x80
    jz .load
    mov ah, 8
    int 0x13
    jc disk_error
    and cl, 0x3f
    cmp cl, 2
    jb disk_error
    mov [sectors_per_track], cl
    mov [max_head], dh
.load:
    mov ax, 0x1000
    mov es, ax
    xor bx, bx
    mov cx, 2
    xor dh, dh
.next_sector:
    mov dl, [drive]
    mov ax, 0x0201
    push bx
    push cx
    push dx
    int 0x13
    pop dx
    pop cx
    pop bx
    jc disk_error
    add bx, 512
    cmp bx, 32 * 512
    je .loaded
    inc cl
    cmp cl, [sectors_per_track]
    jbe .next_sector
    mov cl, 1
    inc dh
    cmp dh, [max_head]
    jbe .next_sector
    xor dh, dh
    inc ch
    jmp .next_sector
.loaded:

    call memory_map
    in al, 0x92
    and al, 0xfe
    or al, 2
    out 0x92, al

    cli
    lgdt [gdt_ptr]
    mov eax, cr0
    or eax, 1
    mov cr0, eax
    jmp 0x08:protected_mode

; Count at 0x5000, followed by up to 128 packed E820 records.
memory_map:
    xor ax, ax
    mov es, ax
    mov word [0x5000], 0
    mov di, 0x5004
    xor ebx, ebx
.next:
    mov dword [es:di+20], 1
    mov eax, 0xe820
    mov edx, 0x534d4150
    mov ecx, 24
    int 0x15
    jc .done
    cmp eax, 0x534d4150
    jne .invalid
    cmp ecx, 20
    jb .invalid
    inc word [0x5000]
    add di, 24
    test ebx, ebx
    jz .done
    cmp word [0x5000], 128
    jb .next
.invalid:
    mov word [0x5000], 0
.done:
    ret

disk_error:
    mov si, error_message
.print:
    lodsb
    test al, al
    jz .halt
    mov ah, 0x0e
    mov bx, 7
    int 0x10
    jmp .print
.halt:
    cli
    hlt
    jmp .halt

drive db 0
sectors_per_track db 18
max_head db 1
error_message db 'GlyphJet OS: kernel disk read failed', 0

align 8
gdt:
    dq 0
    dq 0x00cf9a000000ffff
    dq 0x00cf92000000ffff
gdt_ptr:
    dw gdt_ptr - gdt - 1
    dd gdt

bits 32
protected_mode:
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    mov esp, 0x90000
    cld
    jmp 0x08:0x10000

times 510 - ($ - $$) db 0
dw 0xaa55
