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
%define DIR 32
%define DEPTH 36
%define USB_STATUS 40
%define USB_POLL 44
%define HISTORY 412
%define MAX_DEPTH 16
%define PAGE_ROWS 10
%define CHUNK 128
%define KEY_UP 0x82
%define KEY_DOWN 0x83

start:
    sub esp, HISTORY + MAX_DEPTH * 4
    mov ebp, esp
    xor eax, eax
    mov [ebp+DIR], eax
    mov [ebp+DEPTH], eax
    mov [ebp+FIRST], eax
    mov [ebp+ROW], eax
    jmp load_directory

load_directory:
    mov eax, 15
    mov edi, [ebp+DIR]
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
    mov eax, 18
    int 0x80
    mov [ebp+USB_STATUS], eax
    mov eax, 0
    int 0x80
    mov [ebp+USB_POLL], eax

directory:
    call clear
    mov esi, title
    test dword [ebp+DIR], 0x80000000
    jz .volume
    mov esi, usb_title
.volume:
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
    test byte [edi+13], 16
    jz .size
    mov esi, folder
    call print
    jmp .end_row
.size:
    mov eax, [edi+16]
    push ecx
    call print_number
    pop ecx
.end_row:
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
    call directory_key
    cmp al, 'q'
    je quit
    cmp al, 27
    je .back
    cmp al, 'b'
    je .back
    cmp al, '4'
    je load_directory
    cmp al, 'u'
    je .switch_volume
    cmp al, 'i'
    je install_selected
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
.switch_volume:
    and dword [ebp+DIR], 0x80000000
    xor dword [ebp+DIR], 0x80000000
    mov dword [ebp+DEPTH], 0
    jmp reset_page
.back:
    mov eax, [ebp+DEPTH]
    test eax, eax
    jz quit
    dec eax
    mov [ebp+DEPTH], eax
    mov eax, [ebp+HISTORY+eax*4]
    mov [ebp+DIR], eax
    jmp reset_page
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

install_selected:
    test dword [ebp+DIR], 0x80000000
    jz directory.key
    cmp dword [ebp+COUNT], 0
    jle directory.key
    call select_record
    test byte [edi+13], 16
    jnz directory.key
    mov esi, install_prompt
    call print
    mov esi, edi
    call print
    mov esi, install_prompt_end
    call print
    call key
    cmp al, 'y'
    jne directory
    mov eax, 19
    mov ebx, [ebp+SELECTED]
    mov edi, [ebp+DIR]
    int 0x80
    cmp eax, 6
    jbe .report
    mov eax, 6
.report:
    mov esi, [install_messages+eax*4]
    call print
    mov esi, install_continue
    call print
    call key
    jmp load_directory

enter_file:
    call select_record
    test byte [edi+13], 16
    jnz enter_directory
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
    mov eax, 17
    mov ebx, edi
    mov edi, [ebp+DIR]
    int 0x80
    mov esi, launch_error
    call print
    jmp directory.key
.text:
    mov al, '1'

open_file:
    mov [ebp+MODE], al
    call select_record
    test byte [edi+13], 16
    jnz enter_directory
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

    mov eax, 16
    mov edi, [ebp+DIR]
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

enter_directory:
    mov eax, [ebp+DEPTH]
    cmp eax, MAX_DEPTH
    jae directory.key
    movzx edx, word [edi+14]
    cmp edx, 2
    jb directory.key
    mov ecx, [ebp+DIR]
    mov [ebp+HISTORY+eax*4], ecx
    and ecx, 0x80000000
    or edx, ecx
    inc dword [ebp+DEPTH]
    mov [ebp+DIR], edx
reset_page:
    xor eax, eax
    mov [ebp+ROW], eax
    mov [ebp+FIRST], eax
    jmp load_directory

quit:
    xor ebx, ebx
    mov eax, 1
    int 0x80

clear:
    mov eax, 7
    int 0x80
    ret

directory_key:
    test dword [ebp+DIR], 0x80000000
    jz key
.poll:
    mov eax, 4
    int 0x80
    test al, al
    jnz key_decode
    mov eax, 0
    int 0x80
    mov edx, eax
    sub edx, [ebp+USB_POLL]
    cmp edx, 10
    jb .poll
    mov [ebp+USB_POLL], eax
    mov eax, 18
    int 0x80
    cmp eax, [ebp+USB_STATUS]
    je .poll
    ; Discard the return address from the previous menu before reloading.
    add esp, 4
    mov dword [ebp+DEPTH], 0
    mov dword [ebp+DIR], 0x80000000
    jmp reset_page

key:
    mov eax, 4
    int 0x80
    test al, al
    jz key
key_decode:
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

title db 'GlyphJet OS FILE MANAGER  /  System disk  /  Page ', 0
usb_title db 'GlyphJet OS FILE MANAGER  /  USB drive  /  Page ', 0
directory_menu db 10, 'Up/Down or W/S Select   N/P Page   Enter Open / Run', 10
               db '1 Text   2 Hex   3 Details   4 Refresh   U USB/System   I Install from USB   B Parent   Q Quit', 10
               db 10, '  Name             Bytes', 10, 0
text_title db 'TEXT PREVIEW  /  ', 0
hex_title db 'HEX PREVIEW  /  ', 0
offset_label db '  /  Byte ', 0
preview_menu db 10, 'N/P Page   B Back   Q Quit', 10, 10, 0
details_title db 'FILE DETAILS  /  ', 0
size_label db 10, 'Size in bytes: ', 0
attr_label db 10, 'FAT attributes: 0x', 0
return_menu db 10, 10, 'B Back   Q Quit', 10, 0
disk_error db 'Cannot read directory or drive. Press 4 to retry.', 10, 0
empty_directory db 'This directory is empty.', 10, 0
empty_file db 'No bytes to display.', 10, 0
read_error db 'Cannot read the selected file.', 10, 0
launch_error db 'Unable to request this executable.', 10, 0
folder db '<DIR>', 0
digits db '0123456789ABCDEF'

install_prompt db 10, 'Install ', 0
install_prompt_end db ' to the system disk? [Y/N] ', 0
install_continue db 'Press a key to return to the list.', 10, 0
install_messages dd install_ok, install_invalid, install_usb, install_disk
                 dd install_exists, install_full, install_io
install_ok db 10, 'Installed to the system disk.', 10, 0
install_invalid db 10, 'Choose a valid FEX1 app with an 8.3 name.', 10, 0
install_usb db 10, 'Could not read the source USB file.', 10, 0
install_disk db 10, 'The writable GlyphJet OS IDE app disk is unavailable.', 10, 0
install_exists db 10, 'An entry with this name already exists.', 10, 0
install_full db 10, 'The system disk has no space for this app.', 10, 0
install_io db 10, 'Install could not be confirmed. Refresh before retrying.', 10, 0
