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

opcode_table:
db "add eax,edx", 0,2,0,0,0,1,208
db "add edi,eax", 0,2,0,0,0,1,199
db "add edx,eax", 0,2,0,0,0,1,194
db "clc", 0,1,0,0,0,248
db "cld", 0,1,0,0,0,252
db "cmp al,[esi]", 0,2,0,0,0,58,6
db "cmp al,dl", 0,2,0,0,0,56,208
db "cmp eax,ecx", 0,2,0,0,0,57,200
db "cmp esi,edi", 0,2,0,0,0,57,254
db "dec eax", 0,1,0,0,0,72
db "dec ebp", 0,1,0,0,0,77
db "dec ebx", 0,1,0,0,0,75
db "dec ecx", 0,1,0,0,0,73
db "dec edi", 0,1,0,0,0,79
db "dec edx", 0,1,0,0,0,74
db "dec esi", 0,1,0,0,0,78
db "dec esp", 0,1,0,0,0,76
db "div ecx", 0,2,0,0,0,247,241
db "hlt", 0,1,0,0,0,244
db "inc dword [ebp]", 0,3,0,0,0,255,69,0
db "inc eax", 0,1,0,0,0,64
db "inc ebp", 0,1,0,0,0,69
db "inc ebx", 0,1,0,0,0,67
db "inc ecx", 0,1,0,0,0,65
db "inc edi", 0,1,0,0,0,71
db "inc edx", 0,1,0,0,0,66
db "inc esi", 0,1,0,0,0,70
db "inc esp", 0,1,0,0,0,68
db "leave", 0,1,0,0,0,201
db "lodsb", 0,1,0,0,0,172
db "mov [ebp],eax", 0,3,0,0,0,137,69,0
db "mov [edi+ecx],al", 0,3,0,0,0,136,4,15
db "mov [edi],al", 0,2,0,0,0,136,7
db "mov [edi],ebx", 0,2,0,0,0,137,31
db "mov [edx+ebx],al", 0,3,0,0,0,136,4,26
db "mov al,[edi]", 0,2,0,0,0,138,7
db "mov al,[esi]", 0,2,0,0,0,138,6
db "mov dl,[esi]", 0,2,0,0,0,138,22
db "mov eax,eax", 0,2,0,0,0,137,192
db "mov eax,ebp", 0,2,0,0,0,137,232
db "mov eax,ebx", 0,2,0,0,0,137,216
db "mov eax,ecx", 0,2,0,0,0,137,200
db "mov eax,edi", 0,2,0,0,0,137,248
db "mov eax,edx", 0,2,0,0,0,137,208
db "mov eax,esi", 0,2,0,0,0,137,240
db "mov eax,esp", 0,2,0,0,0,137,224
db "mov ebp,eax", 0,2,0,0,0,137,197
db "mov ebp,ebp", 0,2,0,0,0,137,237
db "mov ebp,ebx", 0,2,0,0,0,137,221
db "mov ebp,ecx", 0,2,0,0,0,137,205
db "mov ebp,edi", 0,2,0,0,0,137,253
db "mov ebp,edx", 0,2,0,0,0,137,213
db "mov ebp,esi", 0,2,0,0,0,137,245
db "mov ebp,esp", 0,2,0,0,0,137,229
db "mov ebx,eax", 0,2,0,0,0,137,195
db "mov ebx,ebp", 0,2,0,0,0,137,235
db "mov ebx,ebx", 0,2,0,0,0,137,219
db "mov ebx,ecx", 0,2,0,0,0,137,203
db "mov ebx,edi", 0,2,0,0,0,137,251
db "mov ebx,edx", 0,2,0,0,0,137,211
db "mov ebx,esi", 0,2,0,0,0,137,243
db "mov ebx,esp", 0,2,0,0,0,137,227
db "mov ecx,eax", 0,2,0,0,0,137,193
db "mov ecx,ebp", 0,2,0,0,0,137,233
db "mov ecx,ebx", 0,2,0,0,0,137,217
db "mov ecx,ecx", 0,2,0,0,0,137,201
db "mov ecx,edi", 0,2,0,0,0,137,249
db "mov ecx,edx", 0,2,0,0,0,137,209
db "mov ecx,esi", 0,2,0,0,0,137,241
db "mov ecx,esp", 0,2,0,0,0,137,225
db "mov edi,[edi]", 0,2,0,0,0,139,63
db "mov edi,eax", 0,2,0,0,0,137,199
db "mov edi,ebp", 0,2,0,0,0,137,239
db "mov edi,ebx", 0,2,0,0,0,137,223
db "mov edi,ecx", 0,2,0,0,0,137,207
db "mov edi,edi", 0,2,0,0,0,137,255
db "mov edi,edx", 0,2,0,0,0,137,215
db "mov edi,esi", 0,2,0,0,0,137,247
db "mov edi,esp", 0,2,0,0,0,137,231
db "mov edx,eax", 0,2,0,0,0,137,194
db "mov edx,ebp", 0,2,0,0,0,137,234
db "mov edx,ebx", 0,2,0,0,0,137,218
db "mov edx,ecx", 0,2,0,0,0,137,202
db "mov edx,edi", 0,2,0,0,0,137,250
db "mov edx,edx", 0,2,0,0,0,137,210
db "mov edx,esi", 0,2,0,0,0,137,242
db "mov edx,esp", 0,2,0,0,0,137,226
db "mov esi,eax", 0,2,0,0,0,137,198
db "mov esi,ebp", 0,2,0,0,0,137,238
db "mov esi,ebx", 0,2,0,0,0,137,222
db "mov esi,ecx", 0,2,0,0,0,137,206
db "mov esi,edi", 0,2,0,0,0,137,254
db "mov esi,edx", 0,2,0,0,0,137,214
db "mov esi,esi", 0,2,0,0,0,137,246
db "mov esi,esp", 0,2,0,0,0,137,230
db "mov esp,eax", 0,2,0,0,0,137,196
db "mov esp,ebp", 0,2,0,0,0,137,236
db "mov esp,ebx", 0,2,0,0,0,137,220
db "mov esp,ecx", 0,2,0,0,0,137,204
db "mov esp,edi", 0,2,0,0,0,137,252
db "mov esp,edx", 0,2,0,0,0,137,212
db "mov esp,esi", 0,2,0,0,0,137,244
db "mov esp,esp", 0,2,0,0,0,137,228
db "movzx eax,byte [edi]", 0,3,0,0,0,15,182,7
db "movzx eax,byte [esi]", 0,3,0,0,0,15,182,6
db "movzx ebx,al", 0,3,0,0,0,15,182,216
db "movzx ecx,byte [edi]", 0,3,0,0,0,15,182,15
db "movzx edx,byte [esi]", 0,3,0,0,0,15,182,22
db "mul ecx", 0,2,0,0,0,247,225
db "neg eax", 0,2,0,0,0,247,216
db "neg ebp", 0,2,0,0,0,247,221
db "neg ebx", 0,2,0,0,0,247,219
db "neg ecx", 0,2,0,0,0,247,217
db "neg edi", 0,2,0,0,0,247,223
db "neg edx", 0,2,0,0,0,247,218
db "neg esi", 0,2,0,0,0,247,222
db "neg esp", 0,2,0,0,0,247,220
db "nop", 0,1,0,0,0,144
db "not eax", 0,2,0,0,0,247,208
db "not ebp", 0,2,0,0,0,247,213
db "not ebx", 0,2,0,0,0,247,211
db "not ecx", 0,2,0,0,0,247,209
db "not edi", 0,2,0,0,0,247,215
db "not edx", 0,2,0,0,0,247,210
db "not esi", 0,2,0,0,0,247,214
db "not esp", 0,2,0,0,0,247,212
db "pop eax", 0,1,0,0,0,88
db "pop ebp", 0,1,0,0,0,93
db "pop ebx", 0,1,0,0,0,91
db "pop ecx", 0,1,0,0,0,89
db "pop edi", 0,1,0,0,0,95
db "pop edx", 0,1,0,0,0,90
db "pop esi", 0,1,0,0,0,94
db "pop esp", 0,1,0,0,0,92
db "popa", 0,1,0,0,0,97
db "push eax", 0,1,0,0,0,80
db "push ebp", 0,1,0,0,0,85
db "push ebx", 0,1,0,0,0,83
db "push ecx", 0,1,0,0,0,81
db "push edi", 0,1,0,0,0,87
db "push edx", 0,1,0,0,0,82
db "push esi", 0,1,0,0,0,86
db "push esp", 0,1,0,0,0,84
db "pusha", 0,1,0,0,0,96
db "repe cmpsb", 0,2,0,0,0,243,166
db "ret", 0,1,0,0,0,195
db "stc", 0,1,0,0,0,249
db "std", 0,1,0,0,0,253
db "sub eax,ecx", 0,2,0,0,0,41,200
db "sub edx,eax", 0,2,0,0,0,41,194
db "test al,al", 0,2,0,0,0,132,192
db "test eax,eax", 0,2,0,0,0,133,192
db "test ebx,ebx", 0,2,0,0,0,133,219
db "test ecx,ecx", 0,2,0,0,0,133,201
db "test edx,edx", 0,2,0,0,0,133,210
db "ud2", 0,2,0,0,0,15,11
db "xor eax,eax", 0,2,0,0,0,49,192
db "xor ebx,ebx", 0,2,0,0,0,49,219
db "xor ecx,ecx", 0,2,0,0,0,49,201
db "xor edx,edx", 0,2,0,0,0,49,210
db "add al,#", 0,2,1,1,0,4,25
db "add eax,#", 0,5,1,4,0,5,68,51,34,17
db "add eax,[ebp+#]", 0,6,2,4,0,3,133,68,51,34,17
db "add ebp,#", 0,6,2,4,0,129,197,68,51,34,17
db "add ebx,#", 0,6,2,4,0,129,195,68,51,34,17
db "add ecx,#", 0,6,2,4,0,129,193,68,51,34,17
db "add edi,#", 0,6,2,4,0,129,199,68,51,34,17
db "add edx,#", 0,6,2,4,0,129,194,68,51,34,17
db "add esi,#", 0,6,2,4,0,129,198,68,51,34,17
db "add esp,#", 0,6,2,4,0,129,196,68,51,34,17
db "and eax,#", 0,5,1,4,0,37,68,51,34,17
db "and ebp,#", 0,6,2,4,0,129,229,68,51,34,17
db "and ebx,#", 0,6,2,4,0,129,227,68,51,34,17
db "and ecx,#", 0,6,2,4,0,129,225,68,51,34,17
db "and edi,#", 0,6,2,4,0,129,231,68,51,34,17
db "and edx,#", 0,6,2,4,0,129,226,68,51,34,17
db "and esi,#", 0,6,2,4,0,129,230,68,51,34,17
db "and esp,#", 0,6,2,4,0,129,228,68,51,34,17
db "call #", 0,5,1,4,1,232,225,41,34,17
db "cmp ah,#", 0,3,2,1,0,128,252,25
db "cmp al,#", 0,2,1,1,0,60,25
db "cmp ax,#", 0,4,2,2,0,102,61,34,17
db "cmp bh,#", 0,3,2,1,0,128,255,25
db "cmp bl,#", 0,3,2,1,0,128,251,25
db "cmp bp,#", 0,5,3,2,0,102,129,253,34,17
db "cmp bx,#", 0,5,3,2,0,102,129,251,34,17
db "cmp byte [ebx],#", 0,3,2,1,0,128,59,25
db "cmp byte [edi+2],#", 0,4,3,1,0,128,127,2,25
db "cmp byte [edi+3],#", 0,4,3,1,0,128,127,3,25
db "cmp byte [edi],#", 0,3,2,1,0,128,63,25
db "cmp byte [esi],#", 0,3,2,1,0,128,62,25
db "cmp ch,#", 0,3,2,1,0,128,253,25
db "cmp cl,#", 0,3,2,1,0,128,249,25
db "cmp cx,#", 0,5,3,2,0,102,129,249,34,17
db "cmp dh,#", 0,3,2,1,0,128,254,25
db "cmp di,#", 0,5,3,2,0,102,129,255,34,17
db "cmp dl,#", 0,3,2,1,0,128,250,25
db "cmp dword [ebp+12],#", 0,7,3,4,0,129,125,12,68,51,34,17
db "cmp dword [ebp+20],#", 0,7,3,4,0,129,125,20,68,51,34,17
db "cmp dword [ebp+60],#", 0,7,3,4,0,129,125,60,68,51,34,17
db "cmp dword [ebp+64],#", 0,7,3,4,0,129,125,64,68,51,34,17
db "cmp dword [ebp+8],#", 0,7,3,4,0,129,125,8,68,51,34,17
db "cmp dword [ebp],#", 0,7,3,4,0,129,125,0,68,51,34,17
db "cmp dx,#", 0,5,3,2,0,102,129,250,34,17
db "cmp eax,#", 0,5,1,4,0,61,68,51,34,17
db "cmp eax,[edi+#]", 0,6,2,4,0,59,135,68,51,34,17
db "cmp ebp,#", 0,6,2,4,0,129,253,68,51,34,17
db "cmp ebx,#", 0,6,2,4,0,129,251,68,51,34,17
db "cmp ecx,#", 0,6,2,4,0,129,249,68,51,34,17
db "cmp ecx,[edi+#]", 0,6,2,4,0,59,143,68,51,34,17
db "cmp edi,#", 0,6,2,4,0,129,255,68,51,34,17
db "cmp edx,#", 0,6,2,4,0,129,250,68,51,34,17
db "cmp esi,#", 0,6,2,4,0,129,254,68,51,34,17
db "cmp esp,#", 0,6,2,4,0,129,252,68,51,34,17
db "cmp si,#", 0,5,3,2,0,102,129,254,34,17
db "cmp sp,#", 0,5,3,2,0,102,129,252,34,17
db "cmp word [esi],#", 0,5,3,2,0,102,129,62,34,17
db "inc dword [ebp+#]", 0,6,2,4,0,255,133,68,51,34,17
db "int #", 0,2,1,1,0,205,25
db "ja #", 0,6,2,4,1,15,135,84,40,34,17
db "jae #", 0,6,2,4,1,15,131,72,40,34,17
db "jb #", 0,6,2,4,1,15,130,60,40,34,17
db "jbe #", 0,6,2,4,1,15,134,48,40,34,17
db "jc #", 0,6,2,4,1,15,130,36,40,34,17
db "je #", 0,6,2,4,1,15,132,24,40,34,17
db "jg #", 0,6,2,4,1,15,143,12,40,34,17
db "jge #", 0,6,2,4,1,15,141,0,40,34,17
db "jl #", 0,6,2,4,1,15,140,244,39,34,17
db "jle #", 0,6,2,4,1,15,142,232,39,34,17
db "jmp #", 0,5,1,4,1,233,221,39,34,17
db "jna #", 0,6,2,4,1,15,134,210,39,34,17
db "jnae #", 0,6,2,4,1,15,130,198,39,34,17
db "jnb #", 0,6,2,4,1,15,131,186,39,34,17
db "jnbe #", 0,6,2,4,1,15,135,174,39,34,17
db "jnc #", 0,6,2,4,1,15,131,162,39,34,17
db "jne #", 0,6,2,4,1,15,133,150,39,34,17
db "jng #", 0,6,2,4,1,15,142,138,39,34,17
db "jnge #", 0,6,2,4,1,15,140,126,39,34,17
db "jnl #", 0,6,2,4,1,15,141,114,39,34,17
db "jnle #", 0,6,2,4,1,15,143,102,39,34,17
db "jno #", 0,6,2,4,1,15,129,90,39,34,17
db "jnp #", 0,6,2,4,1,15,139,78,39,34,17
db "jns #", 0,6,2,4,1,15,137,66,39,34,17
db "jnz #", 0,6,2,4,1,15,133,54,39,34,17
db "jo #", 0,6,2,4,1,15,128,42,39,34,17
db "jp #", 0,6,2,4,1,15,138,30,39,34,17
db "js #", 0,6,2,4,1,15,136,18,39,34,17
db "jz #", 0,6,2,4,1,15,132,6,39,34,17
db "lea eax,[ebp+#]", 0,6,2,4,0,141,133,68,51,34,17
db "lea edi,[ebp+#]", 0,6,2,4,0,141,189,68,51,34,17
db "lea edi,[edi+eax+#]", 0,7,3,4,0,141,188,7,68,51,34,17
db "lea esi,[edi+#]", 0,6,2,4,0,141,183,68,51,34,17
db "mov [ebp+#],eax", 0,6,2,4,0,137,133,68,51,34,17
db "mov [ebp+#],ebx", 0,6,2,4,0,137,157,68,51,34,17
db "mov [ebp+#],edi", 0,6,2,4,0,137,189,68,51,34,17
db "mov [ebp+#],esi", 0,6,2,4,0,137,181,68,51,34,17
db "mov [edi+#],eax", 0,6,2,4,0,137,135,68,51,34,17
db "mov [edi+#],ecx", 0,6,2,4,0,137,143,68,51,34,17
db "mov ah,#", 0,2,1,1,0,180,25
db "mov al,#", 0,2,1,1,0,176,25
db "mov ax,#", 0,4,2,2,0,102,184,34,17
db "mov bh,#", 0,2,1,1,0,183,25
db "mov bl,#", 0,2,1,1,0,179,25
db "mov bp,#", 0,4,2,2,0,102,189,34,17
db "mov bx,#", 0,4,2,2,0,102,187,34,17
db "mov ch,#", 0,2,1,1,0,181,25
db "mov cl,#", 0,2,1,1,0,177,25
db "mov cx,#", 0,4,2,2,0,102,185,34,17
db "mov dh,#", 0,2,1,1,0,182,25
db "mov di,#", 0,4,2,2,0,102,191,34,17
db "mov dl,#", 0,2,1,1,0,178,25
db "mov dx,#", 0,4,2,2,0,102,186,34,17
db "mov eax,#", 0,5,1,4,0,184,68,51,34,17
db "mov eax,[ebp+#]", 0,6,2,4,0,139,133,68,51,34,17
db "mov eax,[edi+#]", 0,6,2,4,0,139,135,68,51,34,17
db "mov ebp,#", 0,5,1,4,0,189,68,51,34,17
db "mov ebx,#", 0,5,1,4,0,187,68,51,34,17
db "mov ebx,[ebp+#]", 0,6,2,4,0,139,157,68,51,34,17
db "mov ecx,#", 0,5,1,4,0,185,68,51,34,17
db "mov ecx,[ebp+#]", 0,6,2,4,0,139,141,68,51,34,17
db "mov edi,#", 0,5,1,4,0,191,68,51,34,17
db "mov edi,[ebp+#]", 0,6,2,4,0,139,189,68,51,34,17
db "mov edx,#", 0,5,1,4,0,186,68,51,34,17
db "mov edx,[ebp+#]", 0,6,2,4,0,139,149,68,51,34,17
db "mov esi,#", 0,5,1,4,0,190,68,51,34,17
db "mov esi,[ebp+#]", 0,6,2,4,0,139,181,68,51,34,17
db "mov esp,#", 0,5,1,4,0,188,68,51,34,17
db "mov si,#", 0,4,2,2,0,102,190,34,17
db "mov sp,#", 0,4,2,2,0,102,188,34,17
db "movzx edx,byte [edi+#]", 0,7,3,4,0,15,182,151,68,51,34,17
db "or al,#", 0,2,1,1,0,12,25
db "or eax,#", 0,5,1,4,0,13,68,51,34,17
db "or ebp,#", 0,6,2,4,0,129,205,68,51,34,17
db "or ebx,#", 0,6,2,4,0,129,203,68,51,34,17
db "or ecx,#", 0,6,2,4,0,129,201,68,51,34,17
db "or edi,#", 0,6,2,4,0,129,207,68,51,34,17
db "or edx,#", 0,6,2,4,0,129,202,68,51,34,17
db "or esi,#", 0,6,2,4,0,129,206,68,51,34,17
db "or esp,#", 0,6,2,4,0,129,204,68,51,34,17
db "push #", 0,5,1,4,0,104,68,51,34,17
db "shr eax,#", 0,3,2,1,0,193,232,25
db "sub eax,#", 0,5,1,4,0,45,68,51,34,17
db "sub eax,[ebp+#]", 0,6,2,4,0,43,133,68,51,34,17
db "sub ebp,#", 0,6,2,4,0,129,237,68,51,34,17
db "sub ebx,#", 0,6,2,4,0,129,235,68,51,34,17
db "sub ecx,#", 0,6,2,4,0,129,233,68,51,34,17
db "sub edi,#", 0,6,2,4,0,129,239,68,51,34,17
db "sub edx,#", 0,6,2,4,0,129,234,68,51,34,17
db "sub esi,#", 0,6,2,4,0,129,238,68,51,34,17
db "sub esp,#", 0,6,2,4,0,129,236,68,51,34,17
db "xor eax,#", 0,5,1,4,0,53,68,51,34,17
db "xor ebp,#", 0,6,2,4,0,129,245,68,51,34,17
db "xor ebx,#", 0,6,2,4,0,129,243,68,51,34,17
db "xor ecx,#", 0,6,2,4,0,129,241,68,51,34,17
db "xor edi,#", 0,6,2,4,0,129,247,68,51,34,17
db "xor edx,#", 0,6,2,4,0,129,242,68,51,34,17
db "xor esi,#", 0,6,2,4,0,129,246,68,51,34,17
db "xor esp,#", 0,6,2,4,0,129,244,68,51,34,17
db 0
