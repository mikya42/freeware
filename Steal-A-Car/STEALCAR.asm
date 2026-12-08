; Steal A Car for GlyphJet OS, NASM Workbench FEX1.
bits 32
org 0x40000000
db 'FEX1'
dd start - $$
dd 0x31534353 ; Steal A Car checkpoint format

%define X dword [ebp-4]
%define Y dword [ebp-8]
%define BANK dword [ebp-12]
%define MODE dword [ebp-16]  ; 0 walking, 1 driving, 2 disabled, 3 arrested, 4 defeated, 5 victory
%define TICK dword [ebp-20]
%define NEXT dword [ebp-24]
%define RNG dword [ebp-28]
%define POLICE_ALIVE dword [ebp-32]
%define HEALTH dword [ebp-36]
%define NEXT_KING dword [ebp-40]
%define NEXT_GANG dword [ebp-44]
%define FINAL_SPAWNED dword [ebp-48]
%define SOLD dword [ebp-128]
; Hostile records reuse the police position/projectile fields at a different offset.
%define GANG_HP dword [ebp+esi-196]
%define GANG_BYTES 28
%define KING -224
%define STREET_FIRST -196
%define ESCORT_FIRST -84
%define GODFATHER -28
%define GANG_END 0
%define SHOP_LEFT 35
%define SHOP_RIGHT 42
%define SHOP_Y 6
%define POLICE_BYTES 24
%define POLICE_SLOTS 4
; ESI is the byte offset of the police car being updated or drawn.
%define POL_X dword [ebp+esi-220]
%define POL_Y dword [ebp+esi-216]
%define BOLT_X dword [ebp+esi-212]
%define BOLT_Y dword [ebp+esi-208]
%define BOLT_DX dword [ebp+esi-204]
%define BOLT_DY dword [ebp+esi-200]
%define ESCAPE dword [ebp-56]
%define TAKEN dword [ebp-60]
%define CASH dword [ebp-64]
%define PEOPLE (ebp-88)      ; Six four-byte pedestrian records, x/y.
%define FACE_X dword [ebp-92]
%define FACE_Y dword [ebp-96]
%define SHOT_X dword [ebp-100]
%define SHOT_Y dword [ebp-104]
%define SHOT_DX dword [ebp-108]
%define SHOT_DY dword [ebp-112]
%define PARK_X dword [ebp-116]
%define PARK_Y dword [ebp-120]
%define JUST_PARKED dword [ebp-124]
%define PERSON_COUNT 6
%define MAX_X 43
%define MIN_Y 3
%define MAX_Y 15
%define FRAME_TICKS 8
%define STATE_BYTES 444
%define SAVE_FLAG dword [ebp-448]
%define SAVE_BUFFER [ebp-892]

start:
    mov ebp, esp
    cld
    sub esp, 892
    mov ecx, 112
    lea edi, [ebp-448]
    xor eax, eax
    rep stosd
    int 0x80
    xor eax, 0x51f83a25
    mov RNG, eax
restart:
    mov X, 21
    mov Y, 13
    mov BANK, 0
    mov MODE, 0
    mov TICK, 0
    mov ESCAPE, 0
    mov TAKEN, -1
    mov CASH, 0
    mov FACE_X, 1
    mov FACE_Y, 0
    mov SHOT_X, 0
    mov PARK_X, 0
    mov JUST_PARKED, 0
    mov POLICE_ALIVE, 0
    mov HEALTH, 100
    mov NEXT_KING, 1000
    call random
    and eax, 31
    add eax, 30
    mov NEXT_GANG, eax
    mov FINAL_SPAWNED, 0
    mov SOLD, 0
    mov esi, KING
.clear_enemies:
    mov POL_X, 0
    mov BOLT_X, 0
    mov GANG_HP, 0
    add esi, GANG_BYTES
    cmp esi, GANG_END
    jl .clear_enemies
    xor edi, edi
.people:
    call spawn_person
    inc edi
    cmp edi, PERSON_COUNT
    jb .people
    mov eax, 7
    int 0x80
    xor eax, eax
    int 0x80
    mov NEXT, eax

game:
    call key
    cmp al, 'q'
    je quit
    cmp al, 's'
    je save_state
    cmp al, 'l'
    je load_state
    cmp al, 'b'
    je state_menu
    cmp MODE, 3
    jb .live
    cmp al, 10
    je restart
    jmp .time
.live:
    cmp MODE, 2
    je .time
    cmp al, ' '
    je .fire
    cmp MODE, 1
    jne .movement
    cmp al, 'p'
    je .park
.movement:
    mov ebx, X
    mov ecx, Y
    cmp al, 'a'
    je .left
    cmp al, 'd'
    je .right
    cmp al, 'w'
    je .up
    cmp al, 'x'
    jne .time
    inc ecx
    jmp .vertical_move
.left:
    dec ebx
    jmp .horizontal_move
.right:
    inc ebx
.horizontal_move:
    mov edx, ebx
    sub edx, X
    mov FACE_X, edx
    mov FACE_Y, 0
    jmp .move
.up:
    dec ecx
.vertical_move:
    mov edx, ecx
    sub edx, Y
    mov FACE_Y, edx
    mov FACE_X, 0
.move:
    cmp ebx, 2
    jb .time
    cmp ebx, MAX_X
    ja .time
    cmp ecx, MIN_Y
    jb .time
    cmp ecx, MAX_Y
    ja .time
    mov X, ebx
    mov Y, ecx
    mov JUST_PARKED, 0
    cmp MODE, 0
    jne .drive_move
    cmp ebx, PARK_X
    jne .interact
    cmp ecx, PARK_Y
    jne .interact
    mov PARK_X, 0
    call start_chase
    jmp .time
.drive_move:
    call shop_collision
    jmp .time
.interact:
    call interactions
    jmp .time
.fire:
    cmp SHOT_X, 0
    jne .time
    mov eax, X
    mov SHOT_X, eax
    mov eax, Y
    mov SHOT_Y, eax
    mov eax, FACE_X
    mov SHOT_DX, eax
    mov eax, FACE_Y
    mov SHOT_DY, eax
    jmp .time
.park:
    mov eax, X
    mov PARK_X, eax
    mov eax, Y
    mov PARK_Y, eax
    call exit_car
.time:
    xor eax, eax
    int 0x80
    sub eax, NEXT
    js game
    add NEXT, FRAME_TICKS
    cmp MODE, 3
    jae .draw
    call update
.draw:
    call draw
    jmp game

state_menu:
    call clear_screen
    mov esi, menu_text
    call string
.wait:
    call key
    cmp al, 'q'
    je quit
    cmp al, 's'
    je save_state
    cmp al, 'l'
    je load_state
    cmp al, 'b'
    jne .wait
    call clear_screen
    xor eax, eax
    int 0x80
    mov NEXT, eax
    call draw
    jmp game

save_state:
    lea esi, [ebp-444]
    lea edi, SAVE_BUFFER
    call copy_state
    mov SAVE_FLAG, 1
    lea ebx, SAVE_BUFFER
    mov eax, 22
    int 0x80
    mov esi, saved_text
    test eax, eax
    jz state_result
    mov SAVE_FLAG, 2
    mov esi, memory_text
    jmp state_result

load_state:
    cmp SAVE_FLAG, 2
    je .restore
    lea ebx, SAVE_BUFFER
    mov eax, 23
    int 0x80
    test eax, eax
    jz .restore
    mov esi, missing_text
    cmp SAVE_FLAG, 0
    je state_result
.restore:
    cmp SAVE_FLAG, 2
    je .copy
    mov SAVE_FLAG, 1
.copy:
    lea esi, SAVE_BUFFER
    lea edi, [ebp-444]
    call copy_state
    mov ESCAPE, 0
    mov esi, loaded_text
    jmp state_result

state_result:
    call clear_screen
    call string
    mov esi, back_text
    call string
.wait:
    call key
    cmp al, 'q'
    je quit
    cmp al, 'b'
    jne .wait
    jmp state_menu

copy_state:
    mov ecx, 111
    rep movsd
    ret

clear_screen:
    mov eax, 7
    int 0x80
    mov ebx, 1
    mov ecx, 1
    call cursor
    mov ebx, 250
    jmp color

quit:
    mov eax, 1
    xor ebx, ebx
    int 0x80

key:
    mov eax, 4
    int 0x80
    test al, al
    jz .done
    cmp al, 27
    je .escape
    cmp ESCAPE, 1
    je .prefix
    cmp ESCAPE, 2
    je .direction
    cmp al, 0x80
    je .left
    cmp al, 0x81
    je .right
    cmp al, 0x82
    je .up
    cmp al, 0x83
    je .down
.plain:
    cmp al, 'A'
    jb .done
    cmp al, 'Z'
    ja .done
    or al, 32
.done:
    ret
.escape:
    mov ESCAPE, 1
    jmp .ignore
.prefix:
    mov ESCAPE, 0
    cmp al, '['
    je .sequence
    cmp al, 'O'
    jne .plain
.sequence:
    mov ESCAPE, 2
    jmp .ignore
.direction:
    cmp al, 64
    jb .ignore
    mov ESCAPE, 0
    cmp al, 'D'
    je .left
    cmp al, 'C'
    je .right
    cmp al, 'A'
    je .up
    cmp al, 'B'
    jne .ignore
.down:
    mov al, 'x'
    ret
.left:
    mov al, 'a'
    ret
.right:
    mov al, 'd'
    ret
.up:
    mov al, 'w'
    ret
.ignore:
    xor eax, eax
    ret

random:
    imul eax, RNG, 1664525
    add eax, 1013904223
    mov RNG, eax
    shr eax, 16
    ret

spawn_person:
    call random
    and eax, 31
    add eax, 5
    mov [PEOPLE+edi*4], al
    call random
    and eax, 3
    add eax, 3
    test edi, 1
    jz .store
    add eax, 9
.store:
    cmp eax, SHOP_Y
    jne .write
    cmp byte [PEOPLE+edi*4], SHOP_LEFT
    jb .write
    mov byte [PEOPLE+edi*4], SHOP_LEFT-1
.write:
    mov [PEOPLE+edi*4+1], al
    ret

; EDI is the traffic slot. Returns EBX=x and ECX=y.
car_position:
    mov eax, TICK
    shr eax, 2
    imul edx, edi, 14
    add eax, edx
    xor edx, edx
    mov ebx, 42
    div ebx
    mov ecx, 8
    cmp edi, 3
    jae .west
    lea ebx, [edx+2]
    ret
.west:
    mov ecx, 10
    mov ebx, MAX_X
    sub ebx, edx
    ret

interactions:
    cmp MODE, 0
    jne .done
    xor edi, edi
.person:
    movzx eax, byte [PEOPLE+edi*4]
    cmp eax, X
    jne .next_person
    movzx eax, byte [PEOPLE+edi*4+1]
    cmp eax, Y
    jne .next_person
    call random
    xor edx, edx
    mov ecx, 96
    div ecx
    add edx, 5
    add BANK, edx
    mov CASH, edx
    mov SOLD, 0
    call spawn_person
.next_person:
    inc edi
    cmp edi, PERSON_COUNT
    jb .person
    cmp JUST_PARKED, 0
    jne .done
    xor edi, edi
.car:
    call car_position
    cmp ebx, X
    jne .next_car
    cmp ecx, Y
    jne .next_car
    mov TAKEN, edi
    mov PARK_X, 0
    jmp start_chase
.next_car:
    inc edi
    cmp edi, 6
    jb .car
.done:
    ret

start_chase:
    mov MODE, 1
    call random
    and eax, POLICE_SLOTS-1
    inc eax
    mov POLICE_ALIVE, eax
    mov edi, eax
    xor esi, esi
    xor ecx, ecx
.spawn:
    mov POL_X, 0
    mov BOLT_X, 0
    test edi, edi
    jz .next
    mov eax, 41
    cmp X, 23
    jb .place
    mov eax, 4
.place:
    mov POL_X, eax
    lea eax, [ecx+ecx*2+4]
    mov POL_Y, eax
    dec edi
.next:
    inc ecx
    add esi, POLICE_BYTES
    cmp ecx, POLICE_SLOTS
    jb .spawn
    ret

update:
    inc TICK
    call check_gang_shots
    cmp MODE, 5
    je .end
    call advance_shot
    test TICK, 3
    jnz .chase
    call move_people
    call interactions
.chase:
    cmp POLICE_ALIVE, 0
    je .done
    xor esi, esi
.car:
    call check_shot_hit
    call update_police
    cmp MODE, 3
    je .end
    call check_shot_hit
    add esi, POLICE_BYTES
    cmp esi, POLICE_BYTES*POLICE_SLOTS
    jb .car
.done:
    call spawn_encounters
    call check_gang_shots
    cmp MODE, 5
    je .end
    call update_gangs
    cmp MODE, 4
    jae .end
    jmp check_gang_shots
.end:
    ret

; Entering the Chop Shop sells the car and returns the driver to foot.
shop_collision:
    cmp Y, SHOP_Y
    jne .done
    cmp X, SHOP_LEFT
    jb .done
    cmp X, SHOP_RIGHT
    ja .done
    add BANK, 100
    mov CASH, 100
    mov SOLD, 1
    mov PARK_X, 0
    jmp exit_car
.done:
    ret

exit_car:
    mov JUST_PARKED, 1
    mov MODE, 0
    mov SHOT_X, 0
    mov POLICE_ALIVE, 0
    ; Step onto the adjacent row on foot.
    mov eax, Y
    dec eax
    cmp eax, MIN_Y
    jae .store
    add eax, 2
.store:
    mov Y, eax
    ret

spawn_encounters:
    cmp FINAL_SPAWNED, 0
    jne .king
    cmp BANK, 1000000
    jb .king
    mov FINAL_SPAWNED, 1
    mov esi, GODFATHER
    mov edx, 1000
    call spawn_gang_member
.king:
    mov esi, KING
    cmp POL_X, 0
    jne .street
    mov eax, NEXT_KING
    cmp BANK, eax
    jb .street
    cmp eax, 1000000
    ja .street
    add NEXT_KING, 1000
    mov edx, 100
    call spawn_gang_member
    mov esi, ESCORT_FIRST
.escort:
    ; Refresh the escort for each new Kingpin.
    mov edx, 1
    call spawn_gang_member
    add esi, GANG_BYTES
    cmp esi, GODFATHER
    jl .escort
.street:
    cmp MODE, 0
    jne .done
    mov eax, TICK
    cmp eax, NEXT_GANG
    jb .done
    call random
    and eax, 63
    add eax, TICK
    add eax, 65
    mov NEXT_GANG, eax
    call random
    and eax, 3
    lea edi, [eax+1]
    mov esi, STREET_FIRST
.spawn:
    cmp POL_X, 0
    jne .next
    mov edx, 1
    call spawn_gang_member
    dec edi
    jz .done
.next:
    add esi, GANG_BYTES
    cmp esi, ESCORT_FIRST
    jl .spawn
.done:
    ret

; ESI selects a record and EDX gives its starting HP.
spawn_gang_member:
    mov GANG_HP, edx
    mov BOLT_X, 0
    mov POL_X, 3
    cmp X, 23
    jae .row
    mov POL_X, 42
.row:
    call random
    and eax, 7
    imul ecx, esi, 3
    shr ecx, 2
    add eax, ecx
    and eax, 7
    add eax, 7
    mov POL_Y, eax
    ret

check_gang_shots:
    mov esi, KING
.enemy:
    mov eax, SHOT_X
    test eax, eax
    jz .done
    cmp eax, POL_X
    jne .next
    mov eax, SHOT_Y
    cmp eax, POL_Y
    jne .next
    mov SHOT_X, 0
    sub GANG_HP, 10
    jg .done
    mov GANG_HP, 0
    mov POL_X, 0
    mov BOLT_X, 0
    cmp esi, GODFATHER
    jne .done
    mov MODE, 5
    ret
.next:
    add esi, GANG_BYTES
    cmp esi, GANG_END
    jl .enemy
.done:
    ret

update_gangs:
    mov esi, KING
.enemy:
    cmp POL_X, 0
    je .next
    cmp esi, KING
    je .active
    cmp esi, GODFATHER
    je .active
    cmp MODE, 0
    je .active
    mov BOLT_X, 0
    jmp .next
.active:
    call gang_attack
    cmp MODE, 4
    je .done
    call gang_pursuit
.next:
    add esi, GANG_BYTES
    cmp esi, GANG_END
    jl .enemy
.done:
    ret

gang_attack:
    cmp BOLT_X, 0
    jne .flying
    mov eax, esi
    add eax, TICK
    mov ecx, 15
    cmp esi, GODFATHER
    jne .cooldown
    mov ecx, 63
.cooldown:
    test eax, ecx
    jnz .done
    call launch
    cmp BOLT_X, 0
    je .done
    jmp .move
.flying:
    call gang_hit_player
    cmp BOLT_X, 0
    je .done
.move:
    mov eax, BOLT_DX
    add BOLT_X, eax
    mov eax, BOLT_DY
    add BOLT_Y, eax
    cmp BOLT_X, 2
    jb .remove
    cmp BOLT_X, MAX_X
    ja .remove
    cmp BOLT_Y, MIN_Y
    jb .remove
    cmp BOLT_Y, MAX_Y
    jbe gang_hit_player
.remove:
    mov BOLT_X, 0
.done:
    ret

gang_hit_player:
    mov eax, BOLT_X
    cmp eax, X
    jne .done
    mov eax, BOLT_Y
    cmp eax, Y
    jne .done
    mov BOLT_X, 0
    sub HEALTH, 10
    jne .done
    mov MODE, 4
.done:
    ret

gang_pursuit:
    test TICK, 7
    jnz .done
    mov eax, X
    sub eax, POL_X
    mov edx, Y
    sub edx, POL_Y
    mov ecx, eax
    test ecx, ecx
    jns .abs_y
    neg ecx
.abs_y:
    mov ebx, edx
    test ebx, ebx
    jns .spacing
    neg ebx
.spacing:
    add ecx, ebx
    cmp ecx, 3
    jbe .done
    cmp esi, GODFATHER
    jne .axis
    ; Closing slowly leaves room to dodge during the final fight.
    test TICK, 8
    jnz .done
.axis:
    test edx, edx
    jz .horizontal
    test eax, eax
    jz .vertical
    test TICK, 8
    jz .vertical
.horizontal:
    test eax, eax
    setg cl
    movzx ecx, cl
    lea ecx, [ecx*2-1]
    add POL_X, ecx
    ret
.vertical:
    test edx, edx
    setg cl
    movzx ecx, cl
    lea ecx, [ecx*2-1]
    add POL_Y, ecx
.done:
    ret

update_police:
    cmp POL_X, 0
    je .done
    cmp MODE, 2
    je .pursue
    cmp BOLT_X, 0
    jne .fly
    test TICK, 7
    jnz .pursue
    call launch
    cmp BOLT_X, 0
    je .pursue
.fly:
    mov eax, BOLT_DX
    add BOLT_X, eax
    mov eax, BOLT_DY
    add BOLT_Y, eax
    cmp BOLT_X, 2
    jb .remove
    cmp BOLT_X, MAX_X
    ja .remove
    cmp BOLT_Y, MIN_Y
    jb .remove
    cmp BOLT_Y, MAX_Y
    ja .remove
    mov eax, BOLT_X
    cmp eax, X
    jne .pursue
    mov eax, BOLT_Y
    cmp eax, Y
    jne .pursue
    mov MODE, 2
    mov SHOT_X, 0
    mov BOLT_X, 0
    ret
.remove:
    mov BOLT_X, 0
.pursue:
    test TICK, 3
    jnz .done
    mov eax, X
    sub eax, POL_X
    mov edx, Y
    sub edx, POL_Y
    cmp MODE, 2
    je .step
    ; Hold a two-tile gap while the target is still driving.
    mov ecx, eax
    test ecx, ecx
    jns .abs_y
    neg ecx
.abs_y:
    mov ebx, edx
    test ebx, ebx
    jns .range
    neg ebx
.range:
    add ecx, ebx
    cmp ecx, 2
    jbe .done
.step:
    test edx, edx
    jz .horizontal
    test TICK, 4
    jz .vertical
    test eax, eax
    jz .vertical
.horizontal:
    test eax, eax
    jz .check_arrest
    setg cl
    movzx ecx, cl
    lea ecx, [ecx*2-1]
    add POL_X, ecx
    jmp .check_arrest
.vertical:
    test edx, edx
    setg cl
    movzx ecx, cl
    lea ecx, [ecx*2-1]
    add POL_Y, ecx
.check_arrest:
    cmp MODE, 2
    jne .done
    mov eax, POL_X
    cmp eax, X
    jne .done
    mov eax, POL_Y
    cmp eax, Y
    jne .done
    mov MODE, 3
.done:
    ret

advance_shot:
    cmp SHOT_X, 0
    je .done
    mov eax, SHOT_DX
    add SHOT_X, eax
    mov eax, SHOT_DY
    add SHOT_Y, eax
    cmp SHOT_X, 2
    jb .remove
    cmp SHOT_X, MAX_X
    ja .remove
    cmp SHOT_Y, MIN_Y
    jb .remove
    cmp SHOT_Y, MAX_Y
    jbe .done
.remove:
    mov SHOT_X, 0
.done:
    ret

check_shot_hit:
    mov eax, SHOT_X
    test eax, eax
    jz .done
    cmp eax, POL_X
    jne .done
    mov eax, SHOT_Y
    cmp eax, POL_Y
    jne .done
    mov POL_X, 0
    mov BOLT_X, 0
    mov SHOT_X, 0
    dec POLICE_ALIVE
.done:
    ret

; Fire horizontally, vertically, or diagonally when aligned.
launch:
    mov eax, X
    sub eax, POL_X
    mov edx, Y
    sub edx, POL_Y
    test eax, eax
    jz .aligned
    test edx, edx
    jz .aligned
    mov ecx, eax
    cmp ecx, edx
    je .aligned
    neg ecx
    cmp ecx, edx
    jne .done
.aligned:
    xor ecx, ecx
    test eax, eax
    jz .dx
    setg cl
    lea ecx, [ecx*2-1]
.dx:
    mov BOLT_DX, ecx
    xor ecx, ecx
    test edx, edx
    jz .dy
    setg cl
    lea ecx, [ecx*2-1]
.dy:
    mov BOLT_DY, ecx
    or ecx, BOLT_DX
    jz .done
    mov eax, POL_X
    mov BOLT_X, eax
    mov eax, POL_Y
    mov BOLT_Y, eax
.done:
    ret

move_people:
    xor edi, edi
.loop:
    call random
    and eax, 7
    movzx ebx, byte [PEOPLE+edi*4]
    movzx ecx, byte [PEOPLE+edi*4+1]
    cmp eax, 0
    je .left
    cmp eax, 1
    je .right
    cmp eax, 2
    je .up
    cmp eax, 3
    jne .next
    inc ecx
    jmp .bounds
.left:
    dec ebx
    jmp .bounds
.right:
    inc ebx
    jmp .bounds
.up:
    dec ecx
.bounds:
    cmp ebx, 2
    jb .next
    cmp ebx, MAX_X
    ja .next
    cmp ecx, MIN_Y
    jb .next
    cmp ecx, MAX_Y
    ja .next
    cmp ecx, SHOP_Y
    jne .road
    cmp ebx, SHOP_LEFT
    jb .road
    cmp ebx, SHOP_RIGHT
    jbe .next
.road:
    cmp ecx, 7
    jb .store
    cmp ecx, 12
    jb .next
.store:
    mov [PEOPLE+edi*4], bl
    mov [PEOPLE+edi*4+1], cl
.next:
    inc edi
    cmp edi, PERSON_COUNT
    jb .loop
    ret

draw:
    mov ebx, 1
    mov ecx, 1
    call cursor
    mov ebx, 51
    call color
    mov esi, title
    call string
    mov eax, BANK
    call number
    mov esi, health_label
    call string
    mov eax, HEALTH
    call number
    mov esi, padding
    call string

    mov ebx, 244
    call color
    mov ebx, 1
    mov ecx, 2
    call cursor
    mov esi, map
    call string

    mov ebx, SHOP_LEFT
    mov ecx, SHOP_Y
    call cursor
    mov ebx, 220
    call color
    mov esi, shop_name
    call string

    xor edi, edi
.person:
    movzx ebx, byte [PEOPLE+edi*4]
    movzx ecx, byte [PEOPLE+edi*4+1]
    call cursor
    mov ebx, 220
    test edi, 1
    jz .person_color
    mov ebx, 213
.person_color:
    call color
    mov ebx, 'M'
    test edi, 1
    jz .person_glyph
    mov ebx, 'F'
.person_glyph:
    call put
    inc edi
    cmp edi, PERSON_COUNT
    jb .person

    mov ebx, 250
    call color
    xor edi, edi
.traffic:
    cmp edi, TAKEN
    je .next_car
    call car_position
    call cursor
    mov ebx, 'C'
    call put
.next_car:
    inc edi
    cmp edi, 6
    jb .traffic

    cmp PARK_X, 0
    je .police
    mov ebx, PARK_X
    mov ecx, PARK_Y
    call cursor
    mov ebx, 'C'
    call put
.police:
    cmp POLICE_ALIVE, 0
    je .gangs
    xor esi, esi
.police_car:
    cmp POL_X, 0
    je .next_police
    call police_color
    mov ebx, POL_X
    mov ecx, POL_Y
    call cursor
    mov ebx, 'P'
    call put
    cmp BOLT_X, 0
    je .next_police
    mov ebx, BOLT_X
    mov ecx, BOLT_Y
    call cursor
    mov ebx, '*'
    call put
.next_police:
    add esi, POLICE_BYTES
    cmp esi, POLICE_BYTES*POLICE_SLOTS
    jb .police_car
.gangs:
    mov esi, KING
.gang:
    cmp POL_X, 0
    je .next_gang
    mov ebx, 196
    call color
    mov ebx, POL_X
    mov ecx, POL_Y
    call cursor
    mov ebx, 'G'
    cmp esi, KING
    jne .godfather
    mov ebx, 'K'
.godfather:
    cmp esi, GODFATHER
    jne .enemy_glyph
    mov ebx, 'H'
.enemy_glyph:
    call put
    cmp BOLT_X, 0
    je .next_gang
    mov ebx, BOLT_X
    mov ecx, BOLT_Y
    call cursor
    mov ebx, '*'
    call put
.next_gang:
    add esi, GANG_BYTES
    cmp esi, GANG_END
    jl .gang
.player_shot:
    cmp SHOT_X, 0
    je .player
    mov ebx, 118
    call color
    mov ebx, SHOT_X
    mov ecx, SHOT_Y
    call cursor
    mov ebx, '+'
    call put
.player:
    mov ebx, 118
    cmp MODE, 2
    jb .player_color
    mov ebx, 208
.player_color:
    call color
    mov ebx, X
    mov ecx, Y
    call cursor
    mov ebx, '@'
    cmp MODE, 0
    je .player_glyph
    cmp MODE, 4
    jae .player_glyph
    mov ebx, 'C'
    cmp MODE, 3
    jne .player_glyph
    call police_color
    mov ebx, 'P'
.player_glyph:
    call put

    mov ebx, 1
    mov ecx, 18
    call cursor
    mov ebx, 250
    call color
    mov esi, controls
    call string
    call draw_bosses
    mov ebx, 1
    mov ecx, 22
    call cursor
    mov ebx, 250
    call color
    mov esi, save_controls
    call string
    mov ebx, 1
    mov ecx, 20
    call cursor
    mov esi, blank
    call string
    mov ebx, 1
    mov ecx, 20
    call cursor
    mov esi, walking
    cmp MODE, 0
    je .message
    cmp MODE, 1
    jne .check_disabled
    mov esi, driving
    cmp POLICE_ALIVE, 0
    jne .message
    mov esi, police_down
    jmp .message
.check_disabled:
    mov esi, disabled
    cmp MODE, 2
    je .message
    mov ebx, 203
    call color
    mov esi, arrested
    cmp MODE, 3
    je .message
    mov esi, defeated
    cmp MODE, 4
    je .message
    mov ebx, 118
    call color
    mov esi, victory
.message:
    call string
    mov ebx, 1
    mov ecx, 21
    call cursor
    mov esi, blank
    call string
    mov ebx, 1
    mov ecx, 21
    call cursor
    cmp MODE, 3
    jae .retry
    cmp CASH, 0
    je .done
    mov ebx, 220
    call color
    mov esi, cash_label
    cmp SOLD, 0
    je .cash
    mov esi, parts_label
.cash:
    call string
    mov eax, CASH
    jmp number
.retry:
    mov esi, replay
    jmp string
.done:
    ret

draw_bosses:
    mov ebx, 1
    mov ecx, 19
    call cursor
    mov esi, blank
    call string
    mov ebx, 1
    mov ecx, 19
    call cursor
    mov ebx, 196
    call color
    mov esi, KING
    mov eax, GANG_HP
    test eax, eax
    jz .final
    push eax
    mov esi, king_hp_label
    call string
    pop eax
    call number
.final:
    mov ebx, 22
    mov ecx, 19
    call cursor
    mov esi, GODFATHER
    mov eax, GANG_HP
    test eax, eax
    jz .done
    push eax
    mov esi, final_hp_label
    call string
    pop eax
    call number
.done:
    ret

police_color:
    mov ebx, 39
    test TICK, 4
    jz color
    mov ebx, 196
    jmp color

cursor:
    mov eax, 5
    int 0x80
    ret
color:
    mov eax, 6
    int 0x80
    ret
put:
    mov eax, 3
    int 0x80
    ret
string:
    lodsb
    test al, al
    jz .done
    movzx ebx, al
    call put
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
    jmp put

%macro road_row 1
    db '|'
    times 42 db %1
    db '|',10
%endmacro

title db 'STEAL A CAR | Bank $',0
health_label db ' | Health ',0
padding db '%        ',0
shop_name db 'CHOPSHOP',0
map db '+------------------------------------------+',10
    %rep 4
        road_row ' '
    %endrep
    road_row '='
    road_row ' '
    %rep 21
        db '- '
    %endrep
    db '--',10
    road_row ' '
    road_row '='
    %rep 4
        road_row ' '
    %endrep
    db '+------------------------------------------+',0
blank times 46 db ' '
      db 0
controls db 'Arrows/WAXD Space fire P park Q quit',0
save_controls db 'S Save State  L Load State  B Menu',0
menu_text db 'STEAL A CAR 0.4.1',10,10,'S Save State  L Load State  B Back',10,0
saved_text db 'State saved to disk.',0
memory_text db 'State saved for this session only.',0
loaded_text db 'State loaded.',0
missing_text db 'No saved state available.',0
back_text db 10,10,'B Back',0
walking db '@ ON FOOT: Walk into M/F or a C car.',0
driving db 'DRIVING: Fire in your last direction.',0
police_down db 'Pursuit cleared. P to park.',0
parts_label db 'Chop Shop sold parts: $',0
king_hp_label db 'K Kingpin HP ',0
final_hp_label db 'H Godfather HP ',0
defeated db 'Game Over. Health 0%.',0
victory db "You Have Won You're Now A Millionaire",0
disabled db 'CAR DISABLED. Police are closing in.',0
arrested db 'You Are Under Arrest',0
replay db 'Enter starts over. Q quits.',0
cash_label db 'Last pickup: $',0
