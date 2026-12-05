; GlyphJet OS native assembler. Opcode rows are appended by make_asm_source.py.
bits 32
org 0x40000000
db "FEX1"
dd start - $$

; Frame layout, in bytes:
; 0 pass, 4 origin, 8 output length, 12 symbol count, 16 line number
; 20 pending undefined symbol, 24 source start, 28 output start
; 32 symbol table pointer, 36 line start, 40 instruction start
; 44 candidate pattern, 48 expression value
; 60 current global label, 64 ORG already seen
; Fixed buffers: source 32768, output 32768, symbols 512 x 16.
start:
    sub esp, 73824
    mov ebp, esp
    lea eax, [ebp+96]
    mov [ebp+24], eax
    lea eax, [ebp+32864]
    mov [ebp+28], eax
    lea eax, [ebp+65632]
    mov [ebp+32], eax
    mov esi, prompt
    call print
    lea edi, [ebp+68]
    xor ecx, ecx
read_key:
    mov eax, 4
    int 0x80
    test eax, eax
    jz read_key
    cmp al, 27
    je exit_ok
    cmp al, 10
    je read_file
    cmp al, 8
    je erase_key
    cmp al, 33
    jb read_key
    cmp al, 126
    ja read_key
    cmp ecx, 12
    jae read_key
    mov [edi+ecx], al
    inc ecx
    call put
    jmp read_key
erase_key:
    test ecx, ecx
    jz read_key
    dec ecx
    call put
    jmp read_key
read_file:
    mov al, 10
    call put
    xor eax, eax
    mov [edi+ecx], al
    test ecx, ecx
    jnz named_file
    mov edi, default_name
named_file:
    mov ebx, edi
    mov ecx, [ebp+24]
    mov edx, 32767
    mov eax, 8
    int 0x80
    cmp eax, -1
    je read_error
    mov edi, ecx
    add edi, eax
    mov esi, ecx
validate_source:
    cmp esi, edi
    je source_valid
    lodsb
    test al, al
    jz read_error
    jmp validate_source
source_valid:
    xor eax, eax
    mov [edi], al
    mov [ebp], eax
    mov [ebp+12], eax
pass_start:
    xor eax, eax
    mov [ebp+4], eax
    mov [ebp+8], eax
    mov [ebp+16], eax
    mov [ebp+60], eax
    mov [ebp+64], eax
    mov esi, [ebp+24]

next_line:
    inc dword [ebp+16]
    call skip_spaces
    mov [ebp+36], esi
    mov al, [esi]
    test al, al
    jz pass_end
    cmp al, 10
    je consume_line
    cmp al, ';'
    je comment
    call identifier
    test ecx, ecx
    jz syntax_error
    cmp byte [esi], ':'
    jne instruction
    inc esi
    call define_label
    call skip_spaces
    mov [ebp+36], esi
    cmp byte [esi], 10
    je consume_line
    cmp byte [esi], ';'
    je comment
    cmp byte [esi], 0
    je pass_end
instruction:
    mov esi, [ebp+36]
    mov eax, bits_word
    call directive
    jnc bits_directive
    mov eax, org_word
    call directive
    jnc org_directive
    mov eax, byte_word
    call directive
    jnc byte_directive
    mov eax, dword_word
    call directive
    jnc dword_directive
    jmp opcode_start

bits_directive:
    call expression
    jc syntax_error
    cmp eax, 32
    jne syntax_error
    jmp end_line

org_directive:
    cmp dword [ebp+8], 0
    jne syntax_error
    cmp dword [ebp+60], 0
    jne syntax_error
    cmp dword [ebp+64], 0
    jne syntax_error
    call expression
    jc syntax_error
    cmp dword [ebp+20], 0
    jne syntax_error
    mov [ebp+4], eax
    inc dword [ebp+64]
    jmp end_line

byte_directive:
    call skip_spaces
    mov dl, [esi]
    cmp dl, 34
    je byte_string
    cmp dl, 39
    je byte_string
    call expression
    jc syntax_error
    call checked_byte
    jmp byte_separator
byte_string:
    inc esi
string_char:
    lodsb
    cmp al, dl
    je byte_separator
    test al, al
    jz syntax_error
    cmp al, 10
    je syntax_error
    call emit_byte
    jmp string_char
byte_separator:
    call skip_spaces
    cmp byte [esi], ','
    jne end_line
    inc esi
    jmp byte_directive

dword_directive:
    call expression
    jc syntax_error
    call emit_dword
    call skip_spaces
    cmp byte [esi], ','
    jne end_line
    inc esi
    jmp dword_directive

opcode_start:
    mov [ebp+40], esi
    mov edi, opcode_table
opcode_candidate:
    mov [ebp+44], edi
    mov esi, [ebp+40]
    cmp byte [edi], 0
    je syntax_error
opcode_char:
    mov al, [edi]
    inc edi
    test al, al
    jz opcode_matched
    cmp al, '#'
    je opcode_expression
    cmp al, ' '
    je opcode_space
    cmp al, [esi]
    jne opcode_try_next
    inc esi
    cmp al, ','
    jne opcode_char
    call skip_spaces
    jmp opcode_char
opcode_space:
    cmp byte [esi], ' '
    je opcode_skip
    cmp byte [esi], 9
    jne opcode_try_next
opcode_skip:
    call skip_spaces
    jmp opcode_char
opcode_expression:
    push edi
    call expression
    pop edi
    jc opcode_try_next
    mov [ebp+48], eax
    jmp opcode_char

opcode_matched:
    call skip_spaces
    mov al, [esi]
    test al, al
    jz opcode_emit
    cmp al, 10
    je opcode_emit
    cmp al, ';'
    jne opcode_try_next
opcode_emit:
    movzx ecx, byte [edi]
    movzx edx, byte [edi+1]
    mov eax, [ebp+48]
    cmp byte [edi+3], 0
    je opcode_copy
    sub eax, [ebp+4]
    sub eax, [ebp+8]
    sub eax, ecx
opcode_copy:
    push esi
    push eax
    lea esi, [edi+4]
opcode_byte:
    test ecx, ecx
    jz opcode_done
    test edx, edx
    jnz opcode_literal
    cmp byte [edi+2], 0
    je opcode_literal
    pop eax
    cmp byte [edi+2], 1
    je opcode_byte_patch
    cmp byte [edi+2], 2
    je opcode_word_patch
    call emit_dword
    add esi, 4
    sub ecx, 4
    jmp opcode_patch_done
opcode_word_patch:
    cmp dword [ebp], 0
    je opcode_word_emit
    cmp eax, 65535
    jbe opcode_word_emit
    cmp eax, -32768
    jb syntax_error
opcode_word_emit:
    call emit_byte
    shr eax, 8
    call emit_byte
    add esi, 2
    sub ecx, 2
    jmp opcode_patch_done
opcode_byte_patch:
    call checked_byte
    inc esi
    dec ecx
opcode_patch_done:
    push eax
    mov edx, -1
    jmp opcode_byte
opcode_literal:
    lodsb
    call emit_byte
    dec edx
    dec ecx
    jmp opcode_byte
opcode_done:
    pop eax
    pop esi
    jmp end_line

opcode_try_next:
    mov edi, [ebp+44]
opcode_skip_pattern:
    mov al, [edi]
    inc edi
    test al, al
    jnz opcode_skip_pattern
    movzx eax, byte [edi]
    lea edi, [edi+eax+4]
    jmp opcode_candidate

end_line:
    call skip_spaces
    mov al, [esi]
    test al, al
    jz pass_end
    cmp al, 10
    je consume_line
    cmp al, ';'
    jne syntax_error
comment:
    lodsb
    test al, al
    jz pass_end
    cmp al, 10
    jne comment
    jmp next_line
consume_line:
    inc esi
    jmp next_line

pass_end:
    cmp dword [ebp], 0
    jne publish
    inc dword [ebp]
    jmp pass_start
publish:
    mov ecx, [ebp+8]
    test ecx, ecx
    jz syntax_error
    mov ebx, [ebp+28]
    mov eax, 10
    int 0x80
    push eax
    mov eax, 9
    int 0x80
    cmp eax, ecx
    jne syntax_error
    mov esi, success_message
    call print
    mov eax, [ebp+8]
    call print_decimal
    mov esi, output_message
    call print
    pop eax
    cmp eax, 1
    jne exit_ok
    mov esi, identical_message
    call print
exit_ok:
    xor ebx, ebx
    jmp exit
read_error:
    mov esi, read_message
    call print
    jmp exit_bad
syntax_error:
    mov esi, error_message
    call print
    mov eax, [ebp+16]
    call print_decimal
    mov al, 10
    call put
exit_bad:
    mov ebx, 1
exit:
    mov eax, 1
    int 0x80

; EAX points to a directive name. Restore ESI on mismatch.
directive:
    push esi
    mov edi, eax
directive_char:
    mov al, [edi]
    inc edi
    test al, al
    jz directive_end
    cmp al, [esi]
    jne directive_miss
    inc esi
    jmp directive_char
directive_end:
    cmp byte [esi], ' '
    je directive_found
    cmp byte [esi], 9
    jne directive_miss
directive_found:
    pop eax
    clc
    ret
directive_miss:
    pop esi
    stc
    ret

skip_spaces:
    cmp byte [esi], ' '
    je space_char
    cmp byte [esi], 9
    je space_char
    cmp byte [esi], 13
    jne spaces_done
space_char:
    inc esi
    jmp skip_spaces
spaces_done:
    ret

; Return the identifier length in ECX, advancing ESI.
identifier:
    xor ecx, ecx
    mov al, [esi]
    call name_letter
    jc identifier_done
identifier_next:
    inc ecx
    inc esi
    mov al, [esi]
    call name_letter
    jnc identifier_next
    cmp al, '0'
    jb identifier_done
    cmp al, '9'
    jbe identifier_next
identifier_done:
    ret
name_letter:
    cmp al, '_'
    je valid_letter
    cmp al, '.'
    je valid_letter
    or al, 32
    cmp al, 'a'
    jb invalid_letter
    cmp al, 'z'
    ja invalid_letter
valid_letter:
    clc
    ret
invalid_letter:
    stc
    ret

; Search for ECX bytes at EBX. EDI points at the matching or next entry.
find_label:
    push esi
    push ecx
    mov edi, [ebp+32]
    mov edx, [ebp+12]
find_next:
    test edx, edx
    jz label_missing
    cmp ecx, [edi+4]
    jne label_advance
    xor eax, eax
    cmp byte [ebx], '.'
    jne label_scope
    mov eax, [ebp+60]
label_scope:
    cmp eax, [edi+12]
    jne label_advance
    push edi
    push ecx
    mov esi, ebx
    mov edi, [edi]
    repe cmpsb
    pop ecx
    pop edi
    je label_found
label_advance:
    add edi, 16
    dec edx
    jmp find_next
label_missing:
    pop ecx
    pop esi
    stc
    ret
label_found:
    pop ecx
    pop esi
    clc
    ret

define_label:
    mov ebx, [ebp+36]
    cmp byte [ebx], '.'
    je define_local
    cmp dword [ebp], 0
    jne restore_global
    call find_label
    jnc syntax_error
    xor eax, eax
    jmp store_label
define_local:
    cmp dword [ebp+60], 0
    je syntax_error
    cmp dword [ebp], 0
    jne define_done
    call find_label
    jnc syntax_error
    mov eax, [ebp+60]
store_label:
    cmp dword [ebp+12], 512
    jae syntax_error
    mov [edi], ebx
    mov [edi+4], ecx
    mov [edi+12], eax
    mov eax, [ebp+4]
    add eax, [ebp+8]
    mov [edi+8], eax
    inc dword [ebp+12]
    cmp byte [ebx], '.'
    je define_done
restore_global:
    mov [ebp+60], ebx
define_done:
    ret

; Expressions use 32-bit arithmetic. Unresolved references are permitted
; in pass one. During matching, failure lets another operand form try.
expression:
    call skip_spaces
    xor eax, eax
    mov [ebp+20], eax
    mov al, [esi]
    cmp al, '-'
    je expression_negative
    cmp al, '+'
    jne expression_first
    inc esi
expression_first:
    call term
    jc expression_bad
    mov edx, eax
    jmp expression_next
expression_negative:
    inc esi
    call term
    jc expression_bad
    neg eax
    mov edx, eax
expression_next:
    call skip_spaces
    mov al, [esi]
    cmp al, '+'
    je expression_add
    cmp al, '-'
    je expression_sub
    mov eax, edx
    clc
    ret
expression_add:
    inc esi
    push edx
    call term
    pop edx
    jc expression_bad
    add edx, eax
    jmp expression_next
expression_sub:
    inc esi
    push edx
    call term
    pop edx
    jc expression_bad
    sub edx, eax
    jmp expression_next
expression_bad:
    stc
    ret

term:
    call skip_spaces
    mov al, [esi]
    cmp al, 39
    je term_character
    cmp al, '$'
    je term_location
    cmp al, '0'
    jb term_identifier
    cmp al, '9'
    jbe number
term_identifier:
    mov ebx, esi
    call identifier
    test ecx, ecx
    jz expression_bad
    push edi
    call find_label
    jc term_unknown
    mov eax, [edi+8]
    pop edi
    clc
    ret
term_unknown:
    pop edi
    cmp dword [ebp], 0
    jne expression_bad
    inc dword [ebp+20]
    xor eax, eax
    ret
term_character:
    inc esi
    movzx eax, byte [esi]
    test eax, eax
    jz expression_bad
    cmp al, 10
    je expression_bad
    inc esi
    cmp byte [esi], 39
    jne expression_bad
    inc esi
    clc
    ret
term_location:
    inc esi
    mov eax, [ebp+4]
    cmp byte [esi], '$'
    je term_origin
    add eax, [ebp+8]
    clc
    ret
term_origin:
    inc esi
    clc
    ret

number:
    xor eax, eax
    xor ebx, ebx
    mov ecx, 10
    cmp word [esi], 0x7830
    jne number_digit
    add esi, 2
    mov ecx, 16
number_digit:
    movzx edx, byte [esi]
    sub edx, '0'
    cmp edx, 9
    jbe number_value
    cmp ecx, 16
    jne number_end
    add edx, '0'
    or edx, 32
    sub edx, 'a'
    cmp edx, 5
    ja number_end
    add edx, 10
number_value:
    push edx
    mul ecx
    test edx, edx
    pop edx
    jnz expression_bad
    add eax, edx
    jc expression_bad
    inc esi
    inc ebx
    jmp number_digit
number_end:
    test ebx, ebx
    jz expression_bad
    clc
    ret

checked_byte:
    cmp dword [ebp], 0
    je emit_byte
    cmp eax, 255
    jbe emit_byte
    cmp eax, -128
    jb syntax_error
    jmp emit_byte

emit_dword:
    call emit_byte
    shr eax, 8
    call emit_byte
    shr eax, 8
    call emit_byte
    shr eax, 8
emit_byte:
    push ebx
    push edx
    mov ebx, [ebp+8]
    cmp ebx, 32768
    jae syntax_error
    mov edx, [ebp+28]
    mov [edx+ebx], al
    inc dword [ebp+8]
    pop edx
    pop ebx
    ret

print:
    lodsb
    test al, al
    jz print_done
    call put
    jmp print
print_done:
    ret
print_decimal:
    xor edx, edx
    mov ecx, 10
    div ecx
    push edx
    test eax, eax
    jz decimal_digit
    call print_decimal
decimal_digit:
    pop eax
    add al, '0'
    call put
    ret
put:
    movzx ebx, al
    mov eax, 3
    int 0x80
    ret

bits_word: db "bits", 0
org_word: db "org", 0
byte_word: db "db", 0
dword_word: db "dd", 0
prompt: db "Source file (Enter for ASM.ASM, Esc cancels): ", 0
default_name: db "ASM.ASM", 0
success_message: db "Assembled ", 0
output_message: db " bytes. Run @output to load a FEX1 image.", 10, 0
identical_message: db "Output matches the previous image byte for byte.", 10, 0
read_message: db "Cannot read source (limit 32767 bytes, no NUL characters).", 10, 0
error_message: db "Assembly error on line ", 0
