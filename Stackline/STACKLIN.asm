; Stackline for GlyphJet OS 0.6.8
; NASM Workbench target: GlyphJet OS FEX1
bits 32
org 0x40000000
db 'FEX1'
dd start - $$

%define WIDTH 10
%define HEIGHT 20
%define board ebp-256
%define score ebp-56
%define lines ebp-52
%define level ebp-48
%define delay ebp-44
%define deadline ebp-40
%define rng ebp-36
%define x ebp-32
%define y ebp-28
%define shape ebp-24
%define next_piece ebp-20
%define ended ebp-16
%define paused ebp-12
%define prefix ebp-8

start:
    mov ebp, esp
    sub esp, 256
    cld
    xor eax, eax
    int 0x80
    xor eax, 0x72937a51
    mov [rng], eax
restart:
    lea edi, [board]
    xor eax, eax
    mov ecx, WIDTH*HEIGHT/4
    rep stosd
    mov [score], eax
    mov [lines], eax
    mov [level], eax
    mov [ended], eax
    mov [paused], eax
    mov [prefix], eax
    call choose_piece
    mov [next_piece], eax
    call spawn
    mov eax, 7
    int 0x80
    call frame
    call render
    call reset_timer

main:
    mov eax, 4
    int 0x80
    call decode
    cmp al, 'q'
    je quit
    cmp al, 'r'
    je restart
    cmp dword [ended], 0
    jne main
    cmp al, 'p'
    je pause
    cmp dword [paused], 0
    jne main
    cmp al, 'a'
    je left
    cmp al, 'd'
    je right
    cmp al, 'w'
    je rotate
    cmp al, 's'
    je descend
    cmp al, ' '
    je drop
check_timer:
    xor eax, eax
    int 0x80
    sub eax, [deadline]
    js main
    jmp descend
descend:
    call step_down
    jc land
    cmp dword [score], 0
    je update_timer
    dec dword [score]
    jmp update_timer
drop:
    call step_down
    jnc drop
land:
    call lock_piece
    call clear_rows_with_audio
    call spawn
update_timer:
    call render
    call reset_timer
    jmp main
left:
    mov eax, [x]
    dec eax
    jmp shift
right:
    mov eax, [x]
    inc eax
shift:
    mov edx, [y]
    mov ecx, [shape]
    call fits
    jc check_timer
    mov [x], eax
    call render
    jmp check_timer
rotate:
    mov ecx, [shape]
    mov ebx, ecx
    inc ecx
    and ecx, 3
    and ebx, -4
    or ecx, ebx
    mov eax, [x]
    mov edx, [y]
    call fits
    jnc .commit
    dec eax
    call fits
    jnc .commit
    add eax, 2
    call fits
    jc check_timer
.commit:
    mov [x], eax
    mov [shape], ecx
    call render
    jmp check_timer
pause:
    xor dword [paused], 1
    call render
    call reset_timer
    jmp main
quit:
    mov eax, 7
    int 0x80
    xor ebx, ebx
    mov eax, 1
    int 0x80

; Accept serial ANSI arrows and the kernel's translated arrow codes.
decode:
    test al, al
    jz .done
    cmp byte [prefix], 2
    je .ansi
    cmp byte [prefix], 1
    je .escape
    cmp al, 27
    je .start_ansi
    cmp al, 0x80
    je .left
    cmp al, 0x81
    je .right
    cmp al, 0x82
    je .ignore
    cmp al, 0x83
    je .down
    cmp al, 'A'
    jb .done
    cmp al, 'Z'
    ja .done
    or al, 32
.done:
    ret
.start_ansi:
    mov byte [prefix], 1
    jmp .ignore
.escape:
    mov byte [prefix], 0
    cmp al, '['
    je .arrow_prefix
    cmp al, 'O'
    jne decode
.arrow_prefix:
    mov byte [prefix], 2
    jmp .ignore
.ansi:
    mov byte [prefix], 0
    cmp al, 'A'
    je .ignore
    cmp al, 'B'
    je .down
    cmp al, 'C'
    je .right
    cmp al, 'D'
    je .left
    jmp .ignore
.ignore:
    xor eax, eax
    ret
.down:
    mov al, 's'
    ret
.right:
    mov al, 'd'
    ret
.left:
    mov al, 'a'
    ret

reset_timer:
    imul edx, [level], 5
    neg edx
    add edx, 60
    mov [delay], edx
    xor eax, eax
    int 0x80
    add eax, [delay]
    mov [deadline], eax
    ret

choose_piece:
    mov eax, [rng]
    imul eax, eax, 1664525
    add eax, 1013904223
    mov [rng], eax
    shr eax, 16
    xor edx, edx
    mov ecx, 7
    div ecx
    mov eax, edx
    shl eax, 2
    ret

spawn:
    mov eax, [next_piece]
    mov [shape], eax
    call choose_piece
    mov [next_piece], eax
    mov eax, 4
    xor edx, edx
    mov [x], eax
    mov [y], edx
    mov ecx, [shape]
    call fits
    setc byte [ended]
    ret

step_down:
    mov eax, [x]
    mov edx, [y]
    inc edx
    mov ecx, [shape]
    call fits
    jc .blocked
    mov [y], edx
.blocked:
    ret

; EAX/EDX are the candidate origin. ECX indexes the rotation table.
; CF signals an occupied cell or a boundary. Preserve the candidate.
fits:
    pushad
    lea esi, [pieces+ecx*8]
    mov ecx, 4
.cell:
    movsx ebx, byte [esi]
    add ebx, eax
    cmp ebx, WIDTH
    jae .collision
    movsx edi, byte [esi+1]
    add edi, edx
    cmp edi, HEIGHT
    jae .collision
    imul edi, WIDTH
    add edi, ebx
    cmp byte [board+edi], 0
    jne .collision
    add esi, 2
    loop .cell
    popad
    clc
    ret
.collision:
    popad
    stc
    ret

lock_piece:
    mov eax, [shape]
    lea esi, [pieces+eax*8]
    shr eax, 2
    inc eax
    mov ecx, 4
.cell:
    movsx edx, byte [esi+1]
    add edx, [y]
    imul edx, WIDTH
    movsx ebx, byte [esi]
    add ebx, [x]
    add edx, ebx
    mov [board+edx], al
    add esi, 2
    loop .cell
    imul eax, [level], 3
    add eax, 25
    add [score], eax
    ret

; Copy incomplete rows downward in place, then erase the vacated top.
clear_rows:
    mov edx, HEIGHT-1
    mov ebx, edx
.scan:
    imul esi, edx, WIDTH
    lea esi, [board+esi]
    mov edi, esi
    mov ecx, WIDTH
    xor eax, eax
    repne scasb
    jne .full
    imul edi, ebx, WIDTH
    lea edi, [board+edi]
    mov ecx, WIDTH
    rep movsb
    dec ebx
    jmp .advance
.full:
    inc dword [lines]
.advance:
    dec edx
    jns .scan
    lea ecx, [ebx+1]
    imul ecx, WIDTH
    lea edi, [board]
    xor eax, eax
    rep stosb
    mov eax, [lines]
    xor edx, edx
    mov ecx, 10
    div ecx
    cmp eax, 9
    jbe .level
    mov eax, 9
.level:
    mov [level], eax
    ret

frame:
    mov ebx, 2
    mov ecx, 1
    call cursor
    mov ebx, 11
    call color
    mov esi, title_text
    call print
    mov edi, 2
.border:
    mov ebx, 2
    mov ecx, edi
    call cursor
    mov esi, border_text
    call print
    add edi, 21
    cmp edi, 23
    jbe .border
    mov edi, 3
.sides:
    mov ebx, 2
    mov ecx, edi
    call cursor
    mov ebx, '|'
    call glyph
    mov ebx, 23
    mov ecx, edi
    call cursor
    mov ebx, '|'
    call glyph
    inc edi
    cmp edi, 23
    jb .sides
    mov ebx, 28
    mov ecx, 14
    call cursor
    mov esi, move_text
    call print
    mov ebx, 28
    mov ecx, 15
    call cursor
    mov esi, drop_text
    call print
    mov ebx, 28
    mov ecx, 16
    call cursor
    mov esi, misc_text
    jmp print

render:
    xor edi, edi
.row:
    mov ebx, 3
    lea ecx, [edi+3]
    call cursor
    imul esi, edi, WIDTH
    lea esi, [board+esi]
    lea edx, [esi+WIDTH]
.cell:
    movzx eax, byte [esi]
    call tile
    inc esi
    cmp esi, edx
    jb .cell
    inc edi
    cmp edi, HEIGHT
    jb .row
    cmp dword [ended], 0
    jne .sidebar
    mov eax, [shape]
    mov edi, eax
    shr edi, 2
    inc edi
    lea esi, [pieces+eax*8]
    mov edx, 4
.active:
    movsx ebx, byte [esi]
    add ebx, [x]
    lea ebx, [ebx*2+3]
    movsx ecx, byte [esi+1]
    add ecx, [y]
    add ecx, 3
    call cursor
    mov eax, edi
    call tile
    add esi, 2
    dec edx
    jnz .active
.sidebar:
    mov ebx, 15
    call color
    mov ebx, 28
    mov ecx, 3
    call cursor
    mov esi, score_text
    call print
    mov eax, [score]
    call number
    mov ebx, 28
    mov ecx, 4
    call cursor
    mov esi, lines_text
    call print
    mov eax, [lines]
    call number
    mov ebx, 28
    mov ecx, 5
    call cursor
    mov esi, level_text
    call print
    mov eax, [level]
    call number
    mov ebx, 28
    mov ecx, 7
    call cursor
    mov esi, next_text
    call print
    mov ebx, 28
    mov ecx, 8
    call cursor
    mov esi, blank_text
    call print
    mov ebx, 28
    mov ecx, 9
    call cursor
    mov esi, blank_text
    call print
    mov eax, [next_piece]
    mov edi, eax
    shr edi, 2
    inc edi
    lea esi, [pieces+eax*8]
    mov edx, 4
.preview:
    movsx ebx, byte [esi]
    lea ebx, [ebx*2+28]
    movsx ecx, byte [esi+1]
    add ecx, 8
    call cursor
    mov eax, edi
    call tile
    add esi, 2
    dec edx
    jnz .preview
    mov ebx, 14
    call color
    mov ebx, 28
    mov ecx, 12
    call cursor
    mov esi, idle_text
    cmp dword [paused], 0
    cmovne esi, [pause_ptr]
    cmp dword [ended], 0
    cmovne esi, [end_ptr]
    jmp print

tile:
    test eax, eax
    jz .empty
    movzx ebx, byte [colors+eax]
    call color
    mov ebx, '['
    call glyph
    mov ebx, ']'
    jmp glyph
.empty:
    mov ebx, 8
    call color
    mov ebx, ' '
    call glyph
    mov ebx, '.'
    jmp glyph

number:
    mov ecx, 10
    push dword -1
.divide:
    xor edx, edx
    div ecx
    push edx
    test eax, eax
    jnz .divide
.write:
    pop ebx
    cmp ebx, -1
    je .done
    add ebx, '0'
    call glyph
    jmp .write
.done:
    mov esi, blank_text
    jmp print

cursor:
    mov eax, 5
    int 0x80
    ret
color:
    mov eax, 6
    int 0x80
    ret
glyph:
    mov eax, 3
    int 0x80
    ret
print:
    lodsb
    test al, al
    jz .done
    movzx ebx, al
    call glyph
    jmp print
.done:
    ret

title_text db 'S T A C K L I N E',0
border_text db '+--------------------+',0
move_text db 'LEFT/RIGHT Move   W Rotate',0
drop_text db 'SPACE Drop      P Pause',0
misc_text db 'R Restart       Q Quit',0
score_text db 'Score ',0
lines_text db 'Lines ',0
level_text db 'Level ',0
next_text db 'Next block',0
blank_text db '          ',0
idle_text db '                    ',0
pause_text db 'PAUSED  [P] Resume  ',0
end_text db 'STACK FULL [R] Retry',0
pause_ptr dd pause_text
end_ptr dd end_text
colors db 8,11,14,13,10,12,9,15
pieces:
    ; I
    db 0,0,1,0,2,0,3,0
    db 0,0,0,1,0,2,0,3
    db 3,0,2,0,1,0,0,0
    db 0,3,0,2,0,1,0,0
    ; O
    db 0,0,1,0,0,1,1,1
    db 0,0,1,0,0,1,1,1
    db 0,0,1,0,0,1,1,1
    db 0,0,1,0,0,1,1,1
    ; T
    db 0,0,1,0,2,0,1,1
    db 1,0,1,1,1,2,0,1
    db 2,1,1,1,0,1,1,0
    db 0,2,0,1,0,0,1,1
    ; S
    db 1,0,2,0,0,1,1,1
    db 1,1,1,2,0,0,0,1
    db 1,1,0,1,2,0,1,0
    db 0,1,0,0,1,2,1,1
    ; Z
    db 0,0,1,0,1,1,2,1
    db 1,0,1,1,0,1,0,2
    db 2,1,1,1,1,0,0,0
    db 0,2,0,1,1,1,1,0
    ; J
    db 0,0,0,1,1,1,2,1
    db 1,0,0,0,0,1,0,2
    db 2,1,2,0,1,0,0,0
    db 0,2,1,2,1,1,1,0
    ; L
    db 2,0,0,1,1,1,2,1
    db 1,2,0,0,0,1,0,2
    db 0,1,2,0,1,0,0,0
    db 0,0,1,2,1,1,1,0

; Keep the original game layout and checkpoint return addresses intact.
clear_rows_with_audio:
    push dword [lines]
    call clear_rows
    pop ecx
    cmp ecx, [lines]
    je .done
    pushad
    mov eax, 25
    int 0x80
    popad
.done:
    ret
