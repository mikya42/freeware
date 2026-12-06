; Steal A Car for GlyphJet OS, NASM Workbench FEX1.
bits 32
org 0x40000000
db 'FEX1'
dd start - $$

%define X dword [ebp-4]
%define Y dword [ebp-8]
%define BANK dword [ebp-12]
%define MODE dword [ebp-16]  ; 0 walking, 1 driving, 2 disabled, 3 arrested
%define TICK dword [ebp-20]
%define NEXT dword [ebp-24]
%define RNG dword [ebp-28]
%define POLICE_ALIVE dword [ebp-32]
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

start:
    mov ebp, esp
    sub esp, 220
    xor eax, eax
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
    cmp MODE, 3
    jne .live
    cmp al, 10
    je restart
    jmp .time
.live:
    cmp MODE, 2
    je .time
    cmp MODE, 1
    jne .movement
    cmp al, 'p'
    je .park
    cmp al, ' '
    je .fire
.movement:
    mov ebx, X
    mov ecx, Y
    cmp al, 'a'
    je .left
    cmp al, 'd'
    je .right
    cmp al, 'w'
    je .up
    cmp al, 's'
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
    jne .time
    cmp ebx, PARK_X
    jne .interact
    cmp ecx, PARK_Y
    jne .interact
    mov PARK_X, 0
    call start_chase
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
    mov JUST_PARKED, 1
    mov eax, Y
    mov PARK_Y, eax
    mov MODE, 0
    mov SHOT_X, 0
    mov POLICE_ALIVE, 0
    ; Step away from the car so it can be entered again by walking onto it.
    dec eax
    cmp eax, MIN_Y
    jae .exit_car
    add eax, 2
.exit_car:
    mov Y, eax
.time:
    xor eax, eax
    int 0x80
    sub eax, NEXT
    js game
    add NEXT, FRAME_TICKS
    cmp MODE, 3
    je .draw
    call update
.draw:
    call draw
    jmp game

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
    mov al, 's'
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
    je .done
    call check_shot_hit
    add esi, POLICE_BYTES
    cmp esi, POLICE_BYTES*POLICE_SLOTS
    jb .car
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
    mov esi, padding
    call string

    mov ebx, 244
    call color
    mov esi, map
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
    je .player_shot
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
    je .retry
    cmp CASH, 0
    je .done
    mov ebx, 220
    call color
    mov esi, cash_label
    call string
    mov eax, CASH
    jmp number
.retry:
    mov esi, replay
    jmp string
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
padding times 12 db ' '
        db 10,0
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
controls db 'WASD/arrows  Space fire  P park  Q quit',10,10,0
walking db '@ ON FOOT: Walk into M/F or a C car.',0
driving db 'DRIVING: Fire in your last direction.',0
police_down db 'Pursuit cleared. P to park.',0
disabled db 'CAR DISABLED. Police are closing in.',0
arrested db 'You Are Under Arrest',0
replay db 'Enter starts over. Q quits.',0
cash_label db 'Last pickup: $',0
