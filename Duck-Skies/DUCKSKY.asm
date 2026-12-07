; Duck Skies for GlyphJet OS 0.6.8
; NASM Workbench target: GlyphJet OS FEX1
bits 32
org 0x40000000
db 'FEX1'
dd start - $$

%define LEFT_COLUMN 2
%define RIGHT_COLUMN 39
%define SKY_TOP 4
%define SKY_BOTTOM 13
%define PLAYER_ROW 16
%define DUCK_COUNT 3
%define LAST_LEVEL 5
%define TICK_INTERVAL 5
%define X 0
%define Y 4
%define DX 8
%define DUCK_SIZE 12

; FEX1 code pages are read-only. Keep all mutable state on the user stack.
%define seed ebp-96
%define level ebp-92
%define hits ebp-88
%define quota ebp-84
%define player_x ebp-80
%define target_x ebp-76
%define shot_x ebp-72
%define shot_y ebp-68
%define next_tick ebp-64
%define move_wait ebp-60
%define key_prefix ebp-56
%define fire_requested ebp-55
%define sprite ebp-54
%define ducks ebp-52
%define ducks_end ebp-52 + DUCK_COUNT * DUCK_SIZE

start:
    mov ebp, esp
    sub esp, 96
    cld
    xor eax, eax
    int 0x80
    mov [seed], eax
restart:
    mov dword [level], 1
    mov dword [player_x], 20
    mov dword [target_x], 20
    mov byte [key_prefix], 0
    call begin_level
    mov eax, 7
    int 0x80
    call draw_field
    call draw_frame
    xor eax, eax
    int 0x80
    mov [next_tick], eax

game_loop:
    mov eax, 4
    int 0x80
    call read_key
    xor eax, eax
    int 0x80
    mov edx, eax
    sub edx, [next_tick]
    js game_loop
    add eax, TICK_INTERVAL
    mov [next_tick], eax

    mov ebx, 244
    call color
    mov byte [sprite], ' '
    call draw_sprites
    mov eax, [target_x]
    mov [player_x], eax
    call update_shot
    mov eax, [hits]
    cmp eax, [quota]
    je level_complete
    call update_ducks
    mov eax, [hits]
    cmp eax, [quota]
    je level_complete
    call draw_frame
    jmp game_loop

level_complete:
    cmp dword [level], LAST_LEVEL
    je victory
    inc dword [level]
    call begin_level
    call draw_frame
    jmp game_loop

victory:
    call draw_frame
    mov ebx, 1
    mov ecx, 19
    call cursor
    mov ebx, 118
    call color
    mov esi, won_text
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

begin_level:
    mov eax, [level]
    add eax, 2
    mov [quota], eax
    mov dword [hits], 0
    mov dword [shot_y], 0
    mov byte [fire_requested], 0
    mov dword [move_wait], 1
    lea edi, [ducks]
.spawn:
    call spawn_duck
    add edi, DUCK_SIZE
    lea eax, [ducks_end]
    cmp edi, eax
    jb .spawn
    ret

; Pick a random column, height, and horizontal direction.
spawn_duck:
    mov ecx, RIGHT_COLUMN - LEFT_COLUMN + 1
    call random_below
    add edx, LEFT_COLUMN
    mov [edi+X], edx
    mov ecx, SKY_BOTTOM - SKY_TOP + 1
    call random_below
    add edx, SKY_TOP
    mov [edi+Y], edx
    mov ecx, 2
    call random_below
    lea edx, [edx*2-1]
    mov [edi+DX], edx
    ret

; ECX is a positive bound. EDX returns a value from 0 to ECX-1.
random_below:
    imul eax, [seed], 1664525
    add eax, 1013904223
    mov [seed], eax
    shr eax, 16
    xor edx, edx
    div ecx
    ret

update_ducks:
    dec dword [move_wait]
    jnz .done
    mov eax, 7
    sub eax, [level]
    mov [move_wait], eax
    lea edi, [ducks]
.fly:
    mov ecx, 8
    call random_below
    test edx, edx
    jnz .step_x
    neg dword [edi+DX]
.step_x:
    mov eax, [edi+X]
    add eax, [edi+DX]
    cmp eax, LEFT_COLUMN
    jb .bounce
    cmp eax, RIGHT_COLUMN
    jbe .save_x
.bounce:
    neg dword [edi+DX]
    mov eax, [edi+X]
    add eax, [edi+DX]
.save_x:
    mov [edi+X], eax
    mov ecx, 3
    call random_below
    add edx, [edi+Y]
    dec edx
    cmp edx, SKY_TOP
    jb .check
    cmp edx, SKY_BOTTOM
    ja .check
    mov [edi+Y], edx
.check:
    call hit_test
    cmp eax, [quota]
    je .done
    add edi, DUCK_SIZE
    lea eax, [ducks_end]
    cmp edi, eax
    jb .fly
.done:
    ret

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
    cmp dword [shot_y], SKY_TOP
    jb .clear
    lea edi, [ducks]
.scan:
    call hit_test
    cmp dword [shot_y], 0
    je .done
    add edi, DUCK_SIZE
    lea eax, [ducks_end]
    cmp edi, eax
    jb .scan
.done:
    ret
.clear:
    mov dword [shot_y], 0
    ret

; Compare the active shot with the duck at EDI. Return the current hit count.
hit_test:
    mov eax, [shot_y]
    cmp eax, [edi+Y]
    jne .count
    mov eax, [shot_x]
    cmp eax, [edi+X]
    jne .count
    mov dword [shot_y], 0
    inc dword [hits]
    call spawn_duck
.count:
    mov eax, [hits]
    ret

draw_field:
    mov ebx, 244
    call color
    mov ebx, 1
    mov ecx, 3
    call cursor
    mov esi, border
    call print
    mov edi, SKY_TOP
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

draw_frame:
    mov ebx, 1
    mov ecx, 1
    call cursor
    mov ebx, 51
    call color
    mov esi, title
    call print
    mov eax, [level]
    call digit
    mov esi, status_text
    call print
    mov eax, [hits]
    call digit
    mov ebx, '/'
    call glyph
    mov eax, [quota]
    call digit
    mov byte [sprite], 'D'
draw_sprites:
    lea edi, [ducks]
.duck:
    mov ebx, 228
    call color
    mov ebx, [edi+X]
    mov ecx, [edi+Y]
    call cursor
    movzx ebx, byte [sprite]
    call glyph
    add edi, DUCK_SIZE
    lea eax, [ducks_end]
    cmp edi, eax
    jb .duck
    mov ebx, 118
    call color
    mov ebx, [player_x]
    mov ecx, PLAYER_ROW
    call cursor
    mov ebx, 'O'
    cmp byte [sprite], ' '
    cmove ebx, [blank]
    call glyph
    cmp dword [shot_y], 0
    je .done
    mov ebx, 51
    call color
    mov ebx, [shot_x]
    mov ecx, [shot_y]
    call cursor
    mov ebx, '|'
    cmp byte [sprite], ' '
    cmove ebx, [blank]
    jmp glyph
.done:
    ret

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

title db 'DUCK SKIES   Level ',0
status_text db '/5   Ducks ',0
border db '+--------------------------------------+',0
sides db '|                                      |',0
controls db 'A/D or arrows move  SPACE fire  Q quit',0
won_text db 'All levels cleared!  R replay  Q quit',0
blank dd ' '
