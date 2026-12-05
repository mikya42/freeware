; Nebula Guard for GlyphJet OS 0.5.3.
bits 32
org 0x40000000
db 'FEX1'
dd start - $$

%define PLAYER  dword [ebp-4]
%define LOW_X   dword [ebp-8]
%define LOW_Y   dword [ebp-12]
%define DIR     dword [ebp-16]
%define ALIVE   dword [ebp-20]
%define SHOT_X  dword [ebp-24]
%define SHOT_Y  dword [ebp-28]
%define ENEMY_X dword [ebp-32]
%define ENEMY_Y dword [ebp-36]
%define LIVES   dword [ebp-40]
%define WAVE    dword [ebp-44]
%define FRAME   dword [ebp-48]
%define NEXT    dword [ebp-52]
%define SCORE   dword [ebp-56]
%define KEYSEQ  dword [ebp-60]
%define BARRIERS dword [ebp-64]
%define UFO_X   dword [ebp-68]
%define UFO_DIR dword [ebp-72]
%define UFO_WAIT dword [ebp-76]
%define UFO_BOLT_X dword [ebp-80]
%define UFO_BOLT_Y dword [ebp-84]
%define RNG     dword [ebp-88]
%define SHIP_ROW 16
%define BARRIER_ROW 14
%define BARRIER_MASK 0xF803E03E

start:
    mov ebp, esp
    sub esp, 88
    mov PLAYER, 20
    mov LIVES, 3
    mov WAVE, 1
    mov FRAME, 0
    mov SCORE, 0
    mov KEYSEQ, 0
    mov eax, 7
    int 0x80
    xor eax, eax
    int 0x80
    mov NEXT, eax
    mov RNG, eax
    call reset_wave
.loop:
    mov eax, 4
    int 0x80
    test al, al
    jz .timer
    cmp al, 27
    je .escape
    cmp KEYSEQ, 1
    je .prefix
    cmp KEYSEQ, 2
    je .direction
.key:
    cmp al, 0x80
    je .left
    cmp al, 0x81
    je .right
    cmp al, ' '
    je .fire
    or al, 32
    cmp al, 'q'
    je .quit
    jmp .timer
.escape:
    mov KEYSEQ, 1
    jmp .timer
.prefix:
    mov KEYSEQ, 0
    cmp al, '['
    je .arrow_prefix
    cmp al, 'O'
    jne .key
.arrow_prefix:
    mov KEYSEQ, 2
    jmp .timer
.direction:
    ; CSI and SS3 send their final byte separately from ESC and the prefix.
    cmp al, 0x40
    jb .timer
    mov KEYSEQ, 0
    cmp al, 'D'
    je .left
    cmp al, 'C'
    jne .timer
.right:
    cmp PLAYER, 39
    jae .timer
    inc PLAYER
    jmp .timer
.left:
    cmp PLAYER, 2
    jbe .timer
    dec PLAYER
    jmp .timer
.fire:
    cmp SHOT_Y, 0
    jne .timer
    mov eax, PLAYER
    mov SHOT_X, eax
    mov SHOT_Y, SHIP_ROW
.timer:
    xor eax, eax
    int 0x80
    sub eax, NEXT
    js .loop
    add NEXT, 10
    call update
    cmp LIVES, 0
    jle .lost
    cmp ALIVE, 0
    jne .render
    cmp WAVE, 3
    je .won
    inc WAVE
    call reset_wave
.render:
    call draw
    jmp .loop
.quit:
    xor ebx, ebx
    jmp .exit
.lost:
    mov ebx, 1
    jmp .exit
.won:
    mov ebx, 2
.exit:
    mov eax, 1
    int 0x80

reset_wave:
    mov LOW_X, 7
    mov LOW_Y, 4
    mov DIR, 1
    mov ALIVE, 0x3ffff
    mov SHOT_Y, 0
    mov ENEMY_Y, 0
    mov UFO_X, 0
    mov UFO_BOLT_Y, 0
    mov BARRIERS, BARRIER_MASK
    jmp delay_ufo

; Roughly 3 to 9 seconds between UFO visits at ten frames per second.
delay_ufo:
    call random
    and eax, 63
    add eax, 30
    mov UFO_WAIT, eax
    ret

random:
    imul eax, RNG, 1664525
    add eax, 1013904223
    mov RNG, eax
    shr eax, 16
    ret

update:
    inc FRAME
    mov eax, FRAME
    xor edx, edx
    mov ecx, 5
    div ecx
    test edx, edx
    jnz .player_shot
    mov eax, LOW_X
    add eax, DIR
    cmp eax, 2
    jb .bounce
    cmp eax, 24
    jbe .move
.bounce:
    neg DIR
    inc LOW_Y
    jmp .line
.move:
    mov LOW_X, eax
.line:
    cmp LOW_Y, BARRIER_ROW-2
    jb .player_shot
    mov LIVES, 0
    ret
.player_shot:
    cmp SHOT_Y, 0
    je .enemy
    dec SHOT_Y
    cmp SHOT_Y, BARRIER_ROW
    jne .check_ufo
    mov ebx, SHOT_X
    call hit_barrier
    jc .stop_shot
.check_ufo:
    cmp SHOT_Y, 3
    ja .collision
    mov eax, UFO_X
    cmp eax, SHOT_X
    jne .stop_shot
    mov UFO_X, 0
    add SCORE, 5
    call delay_ufo
.stop_shot:
    mov SHOT_Y, 0
    jmp .enemy
.collision:
    xor edi, edi
.scan:
    bt ALIVE, edi
    jnc .next
    call enemy_position
    cmp ebx, SHOT_X
    jne .next
    cmp ecx, SHOT_Y
    jne .next
    btr ALIVE, edi
    inc SCORE
    mov SHOT_Y, 0
    jmp .enemy
.next:
    inc edi
    cmp edi, 18
    jb .scan
.enemy:
    cmp ENEMY_Y, 0
    je .spawn
    lea esi, [ebp-36]
    mov ebx, ENEMY_X
    call advance_bolt
    jmp update_ufo
.spawn:
    test FRAME, 7
    jnz update_ufo
    mov edi, 17
.choose:
    bt ALIVE, edi
    jc .shoot
    dec edi
    jns .choose
    jmp update_ufo
.shoot:
    call enemy_position
    mov ENEMY_X, ebx
    mov ENEMY_Y, ecx
    lea esi, [ebp-36]
    call advance_bolt

update_ufo:
    cmp UFO_BOLT_Y, 0
    je .ship
    lea esi, [ebp-84]
    mov ebx, UFO_BOLT_X
    call advance_bolt
.ship:
    cmp UFO_X, 0
    jne .fly
    dec UFO_WAIT
    jnz .done
    call random
    test eax, 1
    jz .from_right
    mov UFO_X, 2
    mov UFO_DIR, 1
    jmp .done
.from_right:
    mov UFO_X, 39
    mov UFO_DIR, -1
    ret
.fly:
    cmp UFO_BOLT_Y, 0
    jne .move
    mov eax, UFO_X
    sub eax, PLAYER
    add eax, 2
    cmp eax, 4
    ja .move
    mov eax, UFO_X
    mov UFO_BOLT_X, eax
    mov UFO_BOLT_Y, 4
.move:
    test FRAME, 1
    jnz .done
    mov eax, UFO_DIR
    add UFO_X, eax
    cmp UFO_X, 2
    jb .leave
    cmp UFO_X, 39
    jbe .done
.leave:
    mov UFO_X, 0
    jmp delay_ufo
.done:
    ret

; EBX holds the bolt column, ESI points to the bolt row.
advance_bolt:
    inc dword [esi]
    cmp dword [esi], BARRIER_ROW
    jne .ship
    call hit_barrier
    jc .remove
.ship:
    cmp dword [esi], SHIP_ROW
    jb .done
    cmp ebx, PLAYER
    jne .remove
    cmp LIVES, 0
    je .remove
    dec LIVES
.remove:
    mov dword [esi], 0
.done:
    ret

; EBX = column. Carry indicates a barrier segment absorbed the shot.
hit_barrier:
    lea eax, [ebx-4]
    cmp eax, 31
    ja .miss
    btr BARRIERS, eax
    ret
.miss:
    clc
    ret

; EDI is the enemy index. Return its position in EBX / ECX.
enemy_position:
    mov eax, edi
    xor edx, edx
    mov ecx, 6
    div ecx
    lea ebx, [edx+edx*2]
    add ebx, LOW_X
    mov ecx, eax
    add ecx, LOW_Y
    ret

draw:
    mov ebx, 1
    mov ecx, 1
    call cursor
    mov ebx, 51
    call color
    mov esi, title
    call string
    mov eax, WAVE
    call digit
    mov esi, health
    call string
    mov eax, LIVES
    call digit
    mov esi, points
    call string
    mov eax, SCORE
    cmp eax, 99
    jbe .score_digits
    mov eax, 99
.score_digits:
    xor edx, edx
    mov ecx, 10
    div ecx
    push edx
    call digit
    pop eax
    call digit
    mov ebx, 244
    call color
    mov esi, trim
    call string
    mov edi, 3
.row:
    mov ebx, '|'
    call glyph
    mov esi, 38
.blank:
    mov ebx, ' '
    call glyph
    dec esi
    jnz .blank
    mov esi, edge
    call string
    inc edi
    cmp edi, SHIP_ROW+1
    jb .row
    mov esi, footer
    call string
    mov ebx, 77
    call color
    xor edi, edi
.blocks:
    bt BARRIERS, edi
    jnc .next_block
    lea ebx, [edi+4]
    mov ecx, BARRIER_ROW
    call cursor
    mov ebx, '#'
    call glyph
.next_block:
    inc edi
    cmp edi, 32
    jb .blocks
    cmp UFO_X, 0
    je .draw_aliens
    mov ebx, 207
    call color
    mov ebx, UFO_X
    mov ecx, 3
    call cursor
    mov ebx, 'U'
    call glyph
.draw_aliens:
    xor edi, edi
.aliens:
    bt ALIVE, edi
    jnc .next
    call enemy_position
    push eax
    call cursor
    pop ebx
    imul ebx, ebx, 42
    add ebx, 45
    mov eax, WAVE
    lea ebx, [ebx+eax*8]
    call color
    mov ebx, 'M'
    call glyph
.next:
    inc edi
    cmp edi, 18
    jb .aliens
    mov ebx, 118
    call color
    mov ebx, PLAYER
    mov ecx, SHIP_ROW
    call cursor
    mov ebx, '^'
    call glyph
    cmp SHOT_Y, 0
    je .enemy_bolt
    mov ebx, 228
    call color
    mov ebx, SHOT_X
    mov ecx, SHOT_Y
    call cursor
    mov ebx, '|'
    call glyph
.enemy_bolt:
    cmp ENEMY_Y, 0
    je .ufo_bolt
    mov ebx, 203
    call color
    mov ebx, ENEMY_X
    mov ecx, ENEMY_Y
    call cursor
    mov ebx, 'v'
    call glyph
.ufo_bolt:
    cmp UFO_BOLT_Y, 0
    je .done
    mov ebx, 207
    call color
    mov ebx, UFO_BOLT_X
    mov ecx, UFO_BOLT_Y
    call cursor
    mov ebx, '!'
    call glyph
.done:
    ret

digit:
    lea ebx, [eax+'0']
glyph:
    mov eax, 3
    int 0x80
    ret
color:
    mov eax, 6
    int 0x80
    ret
cursor:
    mov eax, 5
    int 0x80
    ret
string:
    lodsb
    test al, al
    jz .done
    movzx ebx, al
    call glyph
    jmp string
.done:
    ret

title db 'NEBULA GUARD    Wave ',0
health db '   Hull ',0
points db '   Score ',0
trim db 10,'+--------------------------------------+',10,0
edge db '|',10,0
footer db '+--------------------------------------+',10,'LEFT/RIGHT move  SPACE fire  Q quit',0
