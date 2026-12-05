; Z Warp Dungeon, a GlyphJet OS 0.5+ FEX1 program
bits 32
org 0x40000000
db 'FEX1'
dd start - $$

%define WIDTH 28
%define HEIGHT 14
%define ENEMIES 4
%define BOLTS 24
%define PX dword [ebp-4]
%define PY dword [ebp-8]
%define DX dword [ebp-12]
%define DY dword [ebp-16]
%define BANK dword [ebp-20]
%define ROOM dword [ebp-24]
%define HP dword [ebp-28]
%define LEFT dword [ebp-32]
%define BOSS dword [ebp-36]
%define PORTAL dword [ebp-40]
%define RNG dword [ebp-44]
%define STEP dword [ebp-48]
%define NEXT dword [ebp-52]
%define KEY dword [ebp-56]
%define AUTO dword [ebp-60]
%define COOL dword [ebp-64]
%define FLASH dword [ebp-68]
%define ALERT dword [ebp-72]
%define WALL dword [ebp-76]
%define EX (ebp-112)
%define EY (ebp-128)
%define EH (ebp-144)
%define ACID (ebp-256) ; 24 four-byte records: x, y, dx, dy. x=0 is empty.

start:
    mov ebp, esp
    sub esp, 256
    mov BANK, 0
    mov ROOM, 0
    mov AUTO, 0
    mov KEY, 0
    mov eax, 0
    int 0x80
    mov RNG, eax
    mov NEXT, eax
    call new_room
    mov eax, 7
    int 0x80
    call draw

.loop:
    mov eax, 4
    int 0x80
    test al, al
    jz .time
    cmp al, 27
    je .escape
    cmp KEY, 1
    je .prefix
    cmp KEY, 2
    je .arrow
    cmp al, 0x80
    je .left
    cmp al, 0x81
    je .right
    or al, 32
    cmp al, 'q'
    je .quit
    cmp al, 'f'
    je .auto
    cmp al, ' '
    je .shoot
    cmp al, 'a'
    je .left
    cmp al, 'd'
    je .right
    cmp al, 'w'
    je .up
    cmp al, 's'
    je .down
    jmp .time
.escape:
    mov KEY, 1
    jmp .time
.prefix:
    mov KEY, 0
    cmp al, '['
    je .set_arrow
    cmp al, 'O'
    jne .time
.set_arrow:
    mov KEY, 2
    jmp .time
.arrow:
    cmp al, 64
    jb .time
    mov KEY, 0
    cmp al, 'A'
    je .up
    cmp al, 'B'
    je .down
    cmp al, 'C'
    je .right
    cmp al, 'D'
    jne .time
.left:
    mov ebx, -1
    xor ecx, ecx
    jmp .move
.right:
    mov ebx, 1
    xor ecx, ecx
    jmp .move
.up:
    xor ebx, ebx
    mov ecx, -1
    jmp .move
.down:
    xor ebx, ebx
    mov ecx, 1
.move:
    mov DX, ebx
    mov DY, ecx
    add ebx, PX
    add ecx, PY
    call blocked
    jc .time
    mov PX, ebx
    mov PY, ecx
    call contact
    jmp .time
.shoot:
    call shoot
    jmp .time
.auto:
    xor AUTO, 1
.time:
    cmp BOSS, -1
    je .win
    xor eax, eax
    int 0x80
    sub eax, NEXT
    js .loop
    add NEXT, 8
    call update
    call draw
    jmp .loop
.win:
    mov eax, 7
    int 0x80
    mov ebx, 118
    call color
    mov esi, victory
    call string
.wait:
    mov eax, 4
    int 0x80
    or al, 32
    cmp al, 'q'
    jne .wait
.quit:
    xor ebx, ebx
    mov eax, 1
    int 0x80

random:
    imul eax, RNG, 1664525
    add eax, 1013904223
    mov RNG, eax
    shr eax, 16
    ret

new_room:
    inc ROOM
    call random
    and eax, 7
    add eax, 9
    mov WALL, eax
    call random
    and eax, 7
    add eax, 28
    mov LEFT, eax
    mov BOSS, 0
    mov PORTAL, 0
    mov STEP, 0
    mov COOL, 0
    mov FLASH, 0
    mov ALERT, 0
    mov DX, 0
    mov DY, -1
    call respawn
    xor edi, edi
.spawn:
    call spawn
    inc edi
    cmp edi, ENEMIES
    jb .spawn
    ret

respawn:
    mov PX, 14
    mov PY, 12
    mov HP, 5
clear_acid:
    lea edi, [ACID]
    xor eax, eax
    mov ecx, BOLTS
    rep stosd
    ret

spawn:
    call random
    and eax, 3
    lea edx, [edi*4+4]
    add eax, edx
    mov [EX+edi*4], eax
    call random
    and eax, 3
    add eax, 2
    mov [EY+edi*4], eax
    mov dword [EH+edi*4], 1
    dec LEFT
    ret

; EBX=x ECX=y. Carry is set on walls and outside the arena.
blocked:
    cmp ebx, 2
    jb .yes
    cmp ebx, WIDTH-1
    ja .yes
    cmp ecx, 2
    jb .yes
    cmp ecx, HEIGHT-1
    ja .yes
    cmp ecx, 7
    jne .no
    mov eax, ebx
    sub eax, WALL
    cmp eax, 5
    jb .yes
.no:
    clc
    ret
.yes:
    stc
    ret

damage:
    pushad
    cmp ALERT, 0
    jne .safe
    mov ALERT, 10
    dec HP
    jnz .safe
    call respawn
.safe:
    popad
    ret

contact:
    xor edi, edi
.scan:
    cmp dword [EH+edi*4], 0
    je .next
    cmp ebx, [EX+edi*4]
    jne .next
    cmp ecx, [EY+edi*4]
    je damage
.next:
    inc edi
    cmp edi, ENEMIES
    jb .scan
    ret

shoot:
    cmp COOL, 0
    jne .done
    mov COOL, 1
    mov ebx, PX
    mov ecx, PY
    mov esi, 1
.ray:
    add ebx, DX
    add ecx, DY
    call blocked
    jc .done
    cmp esi, 1
    jne .portal
    mov FLASH, 1
.portal:
    cmp PORTAL, 0
    je .scan_start
    cmp ebx, PORTAL
    jne .ray_next
    cmp ecx, 2
    je new_room
    jmp .ray_next
.scan_start:
    xor edi, edi
.scan:
    cmp dword [EH+edi*4], 0
    je .next_enemy
    cmp ebx, [EX+edi*4]
    jne .next_enemy
    cmp ecx, [EY+edi*4]
    je .hit
.next_enemy:
    inc edi
    cmp edi, ENEMIES
    jb .scan
.ray_next:
    inc esi
    jmp .ray
.hit:
    dec dword [EH+edi*4]
    jnz .done
    cmp BOSS, 1000
    jne .super
    mov BOSS, -1
    ret
.super:
    cmp BOSS, 0
    jne portal_open
    inc BANK
    cmp BANK, 1000
    je master
    mov eax, BANK
    xor edx, edx
    mov ecx, 100
    div ecx
    test edx, edx
    jz super
    cmp LEFT, 0
    jne spawn
    mov eax, [EH]
    or eax, [EH+4]
    or eax, [EH+8]
    or eax, [EH+12]
    jz portal_open
.done:
    ret

master:
    mov eax, 1000
    jmp start_boss
super:
    mov eax, 100
start_boss:
    mov BOSS, eax
    mov dword [EH], eax
    mov dword [EH+4], 0
    mov dword [EH+8], 0
    mov dword [EH+12], 0
    mov LEFT, 0
    mov dword [EX], 14
    mov dword [EY], 4
    mov STEP, 0
    jmp clear_acid
portal_open:
    mov BOSS, 0
    call random
    and eax, 15
    add eax, 6
    mov PORTAL, eax
    jmp clear_acid

update:
    inc STEP
    mov COOL, 0
    mov FLASH, 0
    cmp ALERT, 0
    je .invulnerable
    dec ALERT
.invulnerable:
    cmp AUTO, 0
    je .acid
    call shoot
.acid:
    cmp BOSS, -1
    je .done
    cmp PORTAL, 0
    jne .done
    call move_acid
    cmp BOSS, 0
    jne boss_moves
    mov eax, STEP
    test al, 7
    jnz .done
    shr eax, 3
    and eax, 3
    mov edi, eax
    cmp dword [EH+edi*4], 0
    je .done
    mov ebx, [EX+edi*4]
    mov ecx, [EY+edi*4]
    call aim_acid
    test STEP, 32
    jz .done
    cmp ecx, PY
    je .horizontal
    setl al
    movzx eax, al
    lea ecx, [ecx+eax*2-1]
    jmp .step_zombie
.horizontal:
    cmp ebx, PX
    je .done
    setl al
    movzx eax, al
    lea ebx, [ebx+eax*2-1]
.step_zombie:
    call blocked
    jc .done
    mov [EX+edi*4], ebx
    mov [EY+edi*4], ecx
    cmp ebx, PX
    jne .done
    cmp ecx, PY
    je damage
.done:
    ret

; Super Z fires an acid cross. Master Z charges, warps, and fires an eight-way burst.
boss_moves:
    mov eax, STEP
    cmp BOSS, 1000
    je .master
    and eax, 31
    cmp eax, 26
    jne .done
    xor esi, esi
    mov edi, 4
    jmp .burst
.master:
    and eax, 63
    cmp eax, 48
    je .warp
    cmp eax, 32
    jne .done
    xor esi, esi
    mov edi, 8
.burst:
    mov ebx, [EX]
    mov ecx, [EY]
    movsx eax, byte [directions+esi*2]
    movsx edx, byte [directions+esi*2+1]
    call launch_acid
    inc esi
    cmp esi, edi
    jb .burst
    ret
.warp:
    call random
    and eax, 15
    add eax, 6
    mov [EX], eax
.done:
    ret

aim_acid:
    xor eax, eax
    cmp ebx, PX
    je .vertical
    setl al
    lea eax, [eax*2-1]
.vertical:
    xor edx, edx
    cmp ecx, PY
    je .fire
    setl dl
    lea edx, [edx*2-1]
.fire:
    mov esi, eax
    or esi, edx
    jz .done
    call launch_acid
.done:
    ret

; EBX=x ECX=y EAX=dx EDX=dy. Preserve caller registers.
launch_acid:
    pushad
    lea edi, [ACID]
    mov esi, BOLTS
.scan:
    cmp byte [edi], 0
    je .store
    add edi, 4
    dec esi
    jnz .scan
    jmp .done
.store:
    mov [edi], bl
    mov [edi+1], cl
    mov [edi+2], al
    mov [edi+3], dl
.done:
    popad
    ret

move_acid:
    lea esi, [ACID]
    mov edi, BOLTS
.loop:
    movzx ebx, byte [esi]
    test ebx, ebx
    jz .next
    movzx ecx, byte [esi+1]
    movsx eax, byte [esi+2]
    add ebx, eax
    movsx eax, byte [esi+3]
    add ecx, eax
    call blocked
    jc .remove
    cmp ebx, PX
    jne .keep
    cmp ecx, PY
    jne .keep
    call damage
    jmp .remove
.keep:
    mov [esi], bl
    mov [esi+1], cl
    jmp .next
.remove:
    mov byte [esi], 0
.next:
    add esi, 4
    dec edi
    jnz .loop
    ret

draw:
    mov ebx, 1
    mov ecx, 1
    call cursor
    mov ebx, 51
    call color
    mov esi, title
    call string
    mov eax, ROOM
    call number
    mov esi, bank_label
    call string
    mov eax, BANK
    call number
    mov esi, hp_label
    call string
    mov eax, HP
    call number
    mov esi, erase_line
    call string
    mov ebx, 109
    call color
    mov edi, 1
.row:
    mov edx, 1
.cell:
    mov ebx, edx
    mov ecx, edi
    call blocked
    mov ebx, ' '
    jnc .floor
    mov ebx, '#'
.floor:
    call glyph
    inc edx
    cmp edx, WIDTH
    jbe .cell
    mov ebx, 10
    call glyph
    inc edi
    cmp edi, HEIGHT
    jbe .row

    mov ebx, 51
    call color
    cmp PORTAL, 0
    je .zombies
    mov ebx, PORTAL
    mov ecx, 2
    call map_cursor
    mov ebx, 'W'
    call glyph
.zombies:
    mov ebx, 220
    cmp BOSS, 0
    je .enemy_color
    mov ebx, 205
.enemy_color:
    call color
    xor edi, edi
.enemy:
    cmp dword [EH+edi*4], 0
    je .next_enemy
    mov ebx, [EX+edi*4]
    mov ecx, [EY+edi*4]
    call map_cursor
    mov ebx, 'Z'
    cmp BOSS, 100
    jne .master
    mov ebx, 'S'
.master:
    cmp BOSS, 1000
    jne .enemy_glyph
    mov ebx, 'M'
.enemy_glyph:
    call glyph
.next_enemy:
    inc edi
    cmp edi, ENEMIES
    jb .enemy

    mov ebx, 118
    call color
    lea esi, [ACID]
    mov edi, BOLTS
.bolt:
    movzx ebx, byte [esi]
    test ebx, ebx
    jz .next_bolt
    movzx ecx, byte [esi+1]
    call blocked
    jc .next_bolt
    call map_cursor
    mov ebx, '*'
    call glyph
.next_bolt:
    add esi, 4
    dec edi
    jnz .bolt

    cmp FLASH, 0
    je .player
    mov ebx, PX
    add ebx, DX
    mov ecx, PY
    add ecx, DY
    call blocked
    jc .player
    call map_cursor
    mov ebx, 228
    call color
    mov ebx, '+'
    call glyph
.player:
    mov ebx, 159
    cmp ALERT, 0
    je .player_color
    mov ebx, 196
.player_color:
    call color
    mov ebx, PX
    mov ecx, PY
    call map_cursor
    mov ebx, '@'
    call glyph
    mov ebx, 1
    mov ecx, 16
    call cursor
    mov ebx, 250
    call color
    mov esi, controls
    call string
    mov esi, hunt
    cmp PORTAL, 0
    je .boss_status
    mov esi, warp
    jmp .message
.boss_status:
    cmp BOSS, 0
    je .message
    mov esi, super_status
    cmp BOSS, 100
    je .boss_hp
    mov esi, master_status
.boss_hp:
    call string
    mov eax, [EH]
    call number
    mov esi, status_padding
.message:
    call string
    mov esi, status_padding
    jmp string

map_cursor:
    inc ecx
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
string:
    lodsb
    test al, al
    jz .done
    movzx ebx, al
    call glyph
    jmp string
.done:
    ret
number:
    xor edx, edx
    mov ecx, 10
    div ecx
    push edx
    test eax, eax
    jz .digit
    call number
.digit:
    pop ebx
    add ebx, '0'
    jmp glyph

directions db 0,1,1,0,0,-1,-1,0,1,1,-1,1,1,-1,-1,-1
title db 'Z WARP | Room ',0
bank_label db ' | Bank $',0
hp_label db ' | HP ',0
erase_line db '            ',10,0
status_padding db '            ',0
controls db 'WASD/arrows move + aim  Space fire',10,'F autofire  Q quit',10,0
hunt db 'Z zombies spit green acid (*)',0
warp db 'Room clear! Shoot W to warp.',0
super_status db 'SUPER Z | Acid cross | HP ',0
master_status db 'MASTER Z | Warp + acid burst | HP ',0
victory db 'MASTER Z DEFEATED. BANK $1000.',10,'Press Q to exit.',0
