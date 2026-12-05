bits 32
org 0x40000000
db 'FEX1'
dd start - $$

; One extra directory record tells us whether there is another page.
%define RECORDS  64
%define BUFFER   284
%define FIRST    0
%define ROW      4
%define COUNT    8
%define MORE     12
%define OFFSET   16
%define MODE     20
%define SIZE     24
%define SELECTED 28
%define PAGE_ROWS 10
%define CHUNK 128
%define KEY_UP 0x82
%define KEY_DOWN 0x83

start:
    sub esp, BUFFER + CHUNK
    mov ebp, esp
    xor eax, eax
    mov [ebp+FIRST], eax
    mov [ebp+ROW], eax
    jmp load_directory

load_directory:
    mov eax, 11
    mov ebx, [ebp+FIRST]
    lea ecx, [ebp+RECORDS]
    mov edx, PAGE_ROWS + 1
    int 0x80
    mov dword [ebp+MORE], 0
    cmp eax, -1
    je .ready
    test eax, eax
    jnz .limit
    cmp [ebp+FIRST], eax
    je .ready
    mov [ebp+FIRST], eax
    mov [ebp+ROW], eax
    jmp load_directory
.limit:
    cmp eax, PAGE_ROWS
    jbe .clamp
    mov dword [ebp+MORE], 1
    mov eax, PAGE_ROWS
.clamp:
    test eax, eax
    jz .ready
    cmp [ebp+ROW], eax
    jb .ready
    lea edx, [eax-1]
    mov [ebp+ROW], edx
.ready:
    mov [ebp+COUNT], eax

directory:
    call clear
    mov esi, title
    call print
    mov eax, [ebp+FIRST]
    xor edx, edx
    mov ecx, PAGE_ROWS
    div ecx
    inc eax
    call print_number
    mov esi, directory_menu
    call print
    mov eax, [ebp+COUNT]
    cmp eax, -1
    je .disk_error
    test eax, eax
    jz .empty
    lea edi, [ebp+RECORDS]
    xor ecx, ecx
.row:
    mov al, ' '
    cmp ecx, [ebp+ROW]
    jne .marker
    mov al, '>'
.marker:
    call put
    mov al, ' '
    call put
    mov esi, edi
    call print
    sub esi, edi
    mov edx, 16
    sub edx, esi
.pad:
    mov al, ' '
    call put
    dec edx
    jnz .pad
    mov eax, [edi+16]
    push ecx
    call print_number
    pop ecx
    call newline
    add edi, 20
    inc ecx
    cmp ecx, [ebp+COUNT]
    jb .row
    jmp .key
.disk_error:
    mov esi, disk_error
    jmp .message
.empty:
    mov esi, empty_directory
.message:
    call print
.key:
    call key
    cmp al, 'q'
    je quit
    cmp al, 27
    je quit
    cmp al, '4'
    je load_directory
    cmp dword [ebp+COUNT], 0
    jle .key
    cmp al, KEY_UP
    je .up
    cmp al, 'w'
    je .up
    cmp al, KEY_DOWN
    je .down
    cmp al, 's'
    je .down
    cmp al, 'n'
    je .next
    cmp al, 'p'
    je .previous
    cmp al, '1'
    je open_file
    cmp al, 10
    je enter_file
    cmp al, '2'
    je open_file
    cmp al, '3'
    je details
    jmp .key
.up:
    cmp dword [ebp+ROW], 0
    je .key
    dec dword [ebp+ROW]
    jmp directory
.down:
    mov edx, [ebp+ROW]
    inc edx
    cmp edx, [ebp+COUNT]
    jae .key
    mov [ebp+ROW], edx
    jmp directory
.next:
    cmp dword [ebp+MORE], 0
    je .key
    add dword [ebp+FIRST], PAGE_ROWS
    jmp .page
.previous:
    cmp dword [ebp+FIRST], 0
    je .key
    sub dword [ebp+FIRST], PAGE_ROWS
.page:
    mov dword [ebp+ROW], 0
    jmp load_directory

select_record:
    imul edi, [ebp+ROW], 20
    lea edi, [edi+ebp+RECORDS]
    mov [ebp+SELECTED], edi
    mov edx, [edi+16]
    mov [ebp+SIZE], edx
    ret

details:
    call select_record
    call clear
    mov esi, details_title
    call print
    mov esi, edi
    call print
    mov esi, size_label
    call print
    mov eax, [ebp+SIZE]
    call print_number
    mov esi, attr_label
    call print
    mov al, [edi+13]
    call print_hex
    mov esi, return_menu
    call print
.wait:
    call key
    cmp al, 'q'
    je quit
    cmp al, 'b'
    je directory
    cmp al, 27
    jne .wait
    jmp directory

enter_file:
    call select_record
    mov esi, edi
    xor ecx, ecx
.extension:
    lodsb
    test al, al
    jz .check
    inc ecx
    jmp .extension
.check:
    cmp ecx, 5
    jb .text
    mov eax, [edi+ecx-4]
    or eax, 0x20202000
    cmp eax, '.fex'
    jne .text
    mov eax, 13
    mov ebx, edi
    int 0x80
    mov esi, launch_error
    call print
    jmp directory.key
.text:
    mov al, '1'

open_file:
    mov [ebp+MODE], al
    call select_record
    mov dword [ebp+OFFSET], 0
preview:
    call clear
    mov esi, text_title
    cmp byte [ebp+MODE], '2'
    jne .title
    mov esi, hex_title
.title:
    call print
    mov esi, [ebp+SELECTED]
    call print
    mov esi, offset_label
    call print
    mov eax, [ebp+OFFSET]
    call print_number
    mov esi, preview_menu
    call print

    mov eax, 12
    mov ebx, [ebp+SELECTED]
    lea ecx, [ebp+BUFFER]
    mov edx, CHUNK
    mov esi, [ebp+OFFSET]
    int 0x80
    cmp eax, -1
    je .read_error
    test eax, eax
    jz .empty
    mov ecx, eax
    xor edx, edx
    lea edi, [ebp+BUFFER]
.byte:
    mov al, [edi+edx]
    cmp byte [ebp+MODE], '2'
    je .hex
    cmp al, 9
    je .space
    cmp al, 10
    je .space
    cmp al, 13
    je .space
    cmp al, 32
    jb .dot
    cmp al, 126
    jbe .text
.dot:
    mov al, '.'
    jmp .text
.space:
    mov al, ' '
.text:
    call put
    jmp .advance
.hex:
    call print_hex
    mov al, ' '
    call put
.advance:
    inc edx
    test edx, 15
    jnz .remain
    call newline
.remain:
    cmp edx, ecx
    jb .byte
    test edx, 15
    jz .key
    call newline
    jmp .key
.read_error:
    mov esi, read_error
    call print
    jmp .key
.empty:
    mov esi, empty_file
    call print
.key:
    call key
    cmp al, 'q'
    je quit
    cmp al, 'b'
    je directory
    cmp al, 27
    je directory
    cmp al, 'n'
    je .next
    cmp al, 'p'
    jne .key
    cmp dword [ebp+OFFSET], 0
    je .key
    sub dword [ebp+OFFSET], CHUNK
    jmp preview
.next:
    mov eax, [ebp+OFFSET]
    add eax, CHUNK
    jc .key
    cmp eax, [ebp+SIZE]
    jae .key
    mov [ebp+OFFSET], eax
    jmp preview

quit:
    xor ebx, ebx
    mov eax, 1
    int 0x80

clear:
    mov eax, 7
    int 0x80
    ret

key:
    mov eax, 4
    int 0x80
    test al, al
    jz key
    cmp al, 27
    je terminal_escape
    cmp al, 'A'
    jb .done
    cmp al, 'Z'
    ja .done
    or al, 32
.done:
    ret

terminal_escape:
    call escape_byte
    test al, al
    jz .standalone
    cmp al, '['
    je .sequence
    cmp al, 'O'
    jne .ignore
.sequence:
    ; CSI parameters are optional. Consume the final byte as well so the
    ; escape sequence cannot leak into the interactive prompt.
    mov ecx, 16
.next:
    call escape_byte
    cmp al, 'A'
    je .up
    cmp al, 'B'
    je .down
    cmp al, 0x20
    jb .ignore
    cmp al, 0x3f
    ja .ignore
    loop .next
.ignore:
    jmp key
.standalone:
    mov al, 27
    ret
.up:
    mov al, KEY_UP
    ret
.down:
    mov al, KEY_DOWN
    ret

; UART input can arrive across several polls. Distinguish a standalone
; Escape from a terminal key sequence with a short tick-based timeout.
escape_byte:
    mov eax, 0
    int 0x80
    mov edx, eax
.wait:
    mov eax, 4
    int 0x80
    test al, al
    jnz .done
    mov eax, 0
    int 0x80
    sub eax, edx
    cmp eax, 8
    jb .wait
    xor eax, eax
.done:
    ret

print_number:
    xor edx, edx
    mov ecx, 10
    div ecx
    push edx
    test eax, eax
    jz .digit
    call print_number
.digit:
    pop eax
    add al, '0'
    jmp put

print_hex:
    movzx eax, al
    push eax
    shr eax, 4
    mov al, [digits+eax]
    call put
    pop eax
    and eax, 15
    mov al, [digits+eax]
    jmp put

print:
    lodsb
    test al, al
    jz .end
    call put
    jmp print
.end:
    ret

newline:
    mov al, 10
put:
    movzx ebx, al
    mov eax, 3
    int 0x80
    ret

title db 'GlyphJet OS FILE MANAGER  /  FAT16 root  /  Page ', 0
directory_menu db 10, 'Up/Down or W/S Select   N/P Page   Enter Run FEX / View Text', 10
               db '1 Text   2 Hex   3 Details   4 Refresh   Q Quit', 10
               db 10, '  Name             Bytes', 10, 0
text_title db 'TEXT PREVIEW  /  ', 0
hex_title db 'HEX PREVIEW  /  ', 0
offset_label db '  /  Byte ', 0
preview_menu db 10, 'N/P Page   B Back   Q Quit', 10, 10, 0
details_title db 'FILE DETAILS  /  ', 0
size_label db 10, 'Size in bytes: ', 0
attr_label db 10, 'FAT attributes: 0x', 0
return_menu db 10, 10, 'B Back   Q Quit', 10, 0
disk_error db 'Cannot read the FAT16 root. Press 4 to retry.', 10, 0
empty_directory db 'No files in the FAT16 root.', 10, 0
empty_file db 'No bytes to display.', 10, 0
read_error db 'Cannot read the selected file.', 10, 0
launch_error db 'Unable to request this executable.', 10, 0
digits db '0123456789ABCDEF'
