; Ion Sortie for GlyphJet OS 0.6.8
; NASM Workbench output target: GlyphJet OS FEX1.
bits 32
org 0x40000000
db 'FEX1'
dd start - $$

%define LEFT_COLUMN 2
%define RIGHT_COLUMN 39
%define PLAYER_ROW 16
%define TICK_INTERVAL 5
%define LAST_WAVE 5
%define RESPAWN_TICKS 65

; FEX1 image pages are read-only. The whole session lives on the stack.
%define next_tick ebp-4
%define wave ebp-8
%define score ebp-12
%define lives ebp-16
%define player_x ebp-20
%define target_x ebp-24
%define shot_x ebp-28
%define shot_y ebp-32
%define bomb_x ebp-36
%define bomb_y ebp-40
%define shift_x ebp-44
%define shift_dir ebp-48
%define frame ebp-52
%define diver ebp-56
%define dive_x ebp-60
%define dive_y ebp-64
%define next_attacker ebp-68
%define remaining ebp-72
%define fire_requested ebp-73
%define key_prefix ebp-74
%define erase ebp-75
%define fleet ebp-96

start:
    cld
    mov ebp, esp
    sub esp, 96
restart:
    mov dword [wave], 1
    mov dword [score], 0
    mov dword [lives], 3
    mov byte [key_prefix], 0
    mov eax, 7
    int 0x80
    call draw_field
    xor eax, eax
    int 0x80
    mov [next_tick], eax
begin_wave:
    mov dword [player_x], 20
    mov dword [target_x], 20
    mov dword [shot_y], 0
    mov dword [bomb_y], 0
    mov dword [frame], 0
    mov dword [shift_x], 0
    mov dword [shift_dir], 1
    mov dword [diver], -1
    mov dword [next_attacker], 0
    mov dword [remaining], 12
    mov byte [fire_requested], 0
    lea edi, [fleet]
    mov ecx, 12
    mov al, 1
    rep stosb
    call draw_frame
loop_game:
    mov eax, 4
    int 0x80
    call read_key
    xor eax, eax
    int 0x80
    mov edx, eax
    sub edx, [next_tick]
    js loop_game
    add eax, TICK_INTERVAL
    mov [next_tick], eax

    mov byte [erase], 1
    call draw_sprites
    mov eax, [target_x]
    mov [player_x], eax
    call update_shot
    cmp dword [remaining], 0
    je advance_wave
    call update_fleet
    jc ship_destroyed
    call draw_frame
    jmp loop_game

ship_destroyed:
    dec dword [lives]
    mov dword [diver], -1
    mov dword [shot_y], 0
    mov byte [fire_requested], 0
    mov byte [erase], 0
    call draw_enemies
    call draw_status

    mov ebx, 196
    call color
    mov ebx, 'X'
    call draw_impact
    xor eax, eax
    int 0x80
    add eax, RESPAWN_TICKS
    mov [next_tick], eax
.wait:
    mov eax, 4
    int 0x80
    or al, 32
    cmp al, 'q'
    je quit
    xor eax, eax
    int 0x80
    sub eax, [next_tick]
    js .wait
    mov ebx, ' '
    call draw_impact
    cmp dword [lives], 0
    je defeat
    mov dword [player_x], 20
    mov dword [target_x], 20
    mov byte [key_prefix], 0
    call draw_frame
    jmp loop_game

draw_impact:
    push ebx
    mov ebx, [player_x]
    mov ecx, PLAYER_ROW
    call cursor
    pop ebx
    jmp glyph

advance_wave:
    cmp dword [wave], LAST_WAVE
    je victory
    inc dword [wave]
    jmp begin_wave
victory:
    mov esi, won_text
    jmp finish
defeat:
    mov esi, lost_text
finish:
    push esi
    call draw_status
    mov ebx, 1
    mov ecx, 19
    call cursor
    mov ebx, 118
    call color
    pop esi
    call print
.wait:
    mov eax, 4
    int 0x80
    or al, 32
    cmp al, 'r'
    je restart
    cmp al, 'q'
    jne .wait
quit:
    xor ebx, ebx
    mov eax, 1
    int 0x80

; The original game's movement scheduler and collective sway are the reference
; for alternating a fleet movement tick with a single detached attacker here.
update_fleet:
    inc dword [frame]
    mov eax, [frame]
    test al, 7
    jnz .bomb
    mov eax, [shift_x]
    add eax, [shift_dir]
    mov [shift_x], eax
    cmp eax, 3
    je .reverse
    cmp eax, -3
    jne .bomb
.reverse:
    neg dword [shift_dir]
.bomb:
    cmp dword [bomb_y], 0
    je .dive
    inc dword [bomb_y]
    cmp dword [bomb_y], PLAYER_ROW
    jb .dive
    mov dword [bomb_y], 0
    mov eax, [bomb_x]
    cmp eax, [player_x]
    jne .dive
    stc
    ret
.dive:
    mov eax, [frame]
    xor edx, edx
    mov ecx, 7
    sub ecx, [wave]
    div ecx
    test edx, edx
    jnz .done
    cmp dword [diver], -1
    je .launch
    inc dword [dive_y]
    mov eax, [dive_y]
    cmp eax, 11
    je .drop
    cmp eax, 14
    jae .recall
    mov eax, [dive_x]
    cmp eax, [player_x]
    je .done
    jb .steer_right
    dec dword [dive_x]
    jmp .done
.steer_right:
    inc dword [dive_x]
.done:
    clc
    ret
.drop:
    cmp dword [bomb_y], 0
    jne .done
    mov eax, [dive_x]
    mov [bomb_x], eax
    mov dword [bomb_y], 12
    jmp .done
.recall:
    mov dword [diver], -1
    jmp .done
.launch:
    mov edi, [next_attacker]
.scan:
    inc edi
    cmp edi, 12
    jb .check
    xor edi, edi
.check:
    cmp byte [fleet+edi], 0
    je .scan
    call enemy_position
    mov [dive_x], ebx
    mov [dive_y], ecx
    mov [diver], edi
    mov [next_attacker], edi
    jmp .done

update_shot:
    xor eax, eax
    xchg al, [fire_requested]
    cmp dword [shot_y], 0
    jne .travel
    test al, al
    jz .done
    mov eax, [player_x]
    mov [shot_x], eax
    mov dword [shot_y], PLAYER_ROW
.travel:
    dec dword [shot_y]
    cmp dword [shot_y], 4
    jb .clear
    xor edi, edi
.scan:
    cmp byte [fleet+edi], 0
    je .next
    call enemy_position
    cmp ecx, [shot_y]
    jne .next
    cmp ebx, [shot_x]
    jne .next
    mov byte [fleet+edi], 0
    dec dword [remaining]
    add dword [score], 10
    cmp edi, [diver]
    jne .clear
    add dword [score], 15
    mov dword [diver], -1
    jmp .clear
.next:
    inc edi
    cmp edi, 12
    jb .scan
.done:
    ret
.clear:
    mov dword [shot_y], 0
    ret

; EDI is the fleet slot. Return column in EBX and row in ECX.
enemy_position:
    cmp edi, [diver]
    je .diving
    movzx ebx, byte [columns+edi]
    add ebx, [shift_x]
    mov ecx, 5
    cmp edi, 6
    jb .done
    mov ecx, 7
.done:
    ret
.diving:
    mov ebx, [dive_x]
    mov ecx, [dive_y]
    ret

draw_frame:
    call draw_status
    mov byte [erase], 0
draw_sprites:
    call draw_enemies
    mov ebx, 118
    call color
    mov ebx, [player_x]
    mov ecx, PLAYER_ROW
    call cursor
    mov ebx, 'A'
    call draw_glyph
    cmp dword [shot_y], 0
    je .bomb
    mov ebx, 51
    call color
    mov ebx, [shot_x]
    mov ecx, [shot_y]
    call cursor
    mov ebx, '|'
    call draw_glyph
.bomb:
    cmp dword [bomb_y], 0
    je .done
    mov ebx, 196
    call color
    mov ebx, [bomb_x]
    mov ecx, [bomb_y]
    call cursor
    mov ebx, '*'
    jmp draw_glyph
.done:
    ret

draw_enemies:
    mov ebx, 228
    call color
    xor edi, edi
.enemy:
    cmp byte [fleet+edi], 0
    je .next
    call enemy_position
    call cursor
    mov ebx, 'x'
    cmp edi, [diver]
    jne .put
    mov ebx, 'V'
.put:
    call draw_glyph
.next:
    inc edi
    cmp edi, 12
    jb .enemy
    ret

draw_glyph:
    cmp byte [erase], 0
    je glyph
    mov ebx, ' '
    jmp glyph

draw_status:
    mov ebx, 1
    mov ecx, 1
    call cursor
    mov ebx, 51
    call color
    mov esi, title
    call print
    mov eax, [wave]
    call digit
    mov esi, lives_text
    call print
    mov eax, [lives]
    call digit
    mov esi, score_text
    call print
    mov eax, [score]
    xor edx, edx
    mov ecx, 1000
    div ecx
    push edx
    call digit
    pop eax
    xor edx, edx
    mov ecx, 100
    div ecx
    push edx
    call digit
    pop eax
    xor edx, edx
    mov ecx, 10
    div ecx
    push edx
    call digit
    pop eax
    jmp digit

read_key:
    test al, al
    jz .done
    cmp al, 27
    je .escape
    cmp byte [key_prefix], 1
    je .prefix
    cmp byte [key_prefix], 2
    je .arrow
.normal:
    cmp al, 0x80
    je .left
    cmp al, 0x81
    je .right
    cmp al, ' '
    je .fire
    or al, 32
    cmp al, 'q'
    jne .move_key
    jmp quit
.move_key:
    cmp al, 'a'
    je .left
    cmp al, 'd'
    je .right
.done:
    ret
.escape:
    mov byte [key_prefix], 1
    ret
.prefix:
    mov byte [key_prefix], 0
    cmp al, '['
    je .set_arrow
    cmp al, 'O'
    jne .normal
.set_arrow:
    mov byte [key_prefix], 2
    ret
.arrow:
    cmp al, 0x40
    jb .done
    mov byte [key_prefix], 0
    cmp al, 'D'
    je .left
    cmp al, 'C'
    jne .done
.right:
    cmp dword [target_x], RIGHT_COLUMN
    jae .done
    inc dword [target_x]
    ret
.left:
    cmp dword [target_x], LEFT_COLUMN
    jbe .done
    dec dword [target_x]
    ret
.fire:
    mov byte [fire_requested], 1
    ret

draw_field:
    mov ebx, 244
    call color
    mov ebx, 1
    mov ecx, 3
    call cursor
    mov esi, border
    call print
    mov edi, 4
.row:
    mov ebx, 1
    mov ecx, edi
    call cursor
    mov esi, sides
    call print
    inc edi
    cmp edi, PLAYER_ROW
    jbe .row
    mov ebx, 1
    mov ecx, 17
    call cursor
    mov esi, border
    call print
    mov ebx, 1
    mov ecx, 18
    call cursor
    mov esi, controls
    jmp print

digit:
    lea ebx, [eax+'0']
glyph:
    mov eax, 3
    int 0x80
    ret
cursor:
    mov eax, 5
    int 0x80
    ret
color:
    mov eax, 6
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

columns db 8, 13, 18, 23, 28, 33, 6, 11, 16, 25, 30, 35
title db 'ION SORTIE   WAVE ', 0
lives_text db '/5  LIVES ', 0
score_text db '  SCORE ', 0
border db '+--------------------------------------+', 0
sides db '|                                      |', 0
controls db 'A/D or arrows move  SPACE fire  Q quit', 0
won_text db 'Fleet cleared!  R replay  Q quit', 0
lost_text db 'Game over.  R replay  Q quit', 0
