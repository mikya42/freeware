; Perihelion Rescue: Solar Duel | GlyphJet 0.6.8 / FEX1
; Fixed point: 16 units per cell. Ship records at stack offsets 40 and 84:
; x, y, vx, vy, shot x/y, shot vx/vy, shot lifetime, aim vx/vy.
; Shared slots: deadline +4, player score +8, CPU score +12, frame +16,
; serial escape state +20, erase flag +24, glyph +28, CPU fire delay +32.
bits 32
org 0x40000000
db "FEX1"
dd start - $$

start:
    cld
    sub esp, 144
    mov ebp, esp
restart:
    xor eax, eax
    mov [ebp+8], eax
    mov [ebp+12], eax
    mov [ebp+20], eax
round_start:
    xor eax, eax
    mov [ebp+16], eax
    mov [ebp+48], eax
    mov [ebp+52], eax
    mov [ebp+72], eax
    mov [ebp+80], eax
    mov [ebp+92], eax
    mov [ebp+96], eax
    mov [ebp+116], eax
    mov [ebp+124], eax
    mov eax, 12
    mov [ebp+32], eax
    mov eax, 96
    mov [ebp+40], eax
    mov eax, 544
    mov [ebp+84], eax
    mov eax, 112
    mov [ebp+44], eax
    mov [ebp+88], eax
    mov eax, 16
    mov [ebp+76], eax
    mov eax, -16
    mov [ebp+120], eax
    mov eax, 7
    int 0x80
    mov ebx, 2
    mov ecx, 1
    call cursor
    mov esi, title
    call print
    mov ebx, 2
    mov ecx, 19
    call cursor
    mov esi, controls
    call print
    mov ebx, 2
    mov ecx, 20
    call cursor
    mov esi, legend
    call print
    call status
    call draw_frame
    xor eax, eax
    int 0x80
    add eax, 9
    mov [ebp+4], eax

loop_game:
    mov eax, 4
    int 0x80
    test eax, eax
    jz check_tick
    call input
    cmp eax, 1
    je quit
    cmp eax, 2
    je restart
check_tick:
    xor eax, eax
    int 0x80
    mov edx, [ebp+4]
    sub edx, eax
    jg loop_game
    add eax, 9
    mov [ebp+4], eax
    mov eax, 1
    mov [ebp+24], eax
    call sprites
    inc dword [ebp+16]
    call computer_ai
    call move_player
    call move_cpu
    call contacts
    cmp eax, 1
    je player_point
    cmp eax, 2
    je computer_point
    cmp eax, 3
    je round_start
    call draw_frame
    jmp loop_game

; UTM serial terminal sends ESC [ or ESC O, then A/B/C/D.
; GlyphJet PS/2 input delivers 0x80 through 0x83 instead.
input:
    mov edx, [ebp+20]
    cmp edx, 2
    je escape_arrow
    cmp edx, 1
    je escape_intro
key_normal:
    cmp al, 27
    je got_escape
    cmp al, 0x80
    je left
    cmp al, 0x81
    je right
    cmp al, 0x82
    je up
    cmp al, 0x83
    je down
    cmp al, ' '
    je fire_player
    or al, 32
    cmp al, 'q'
    je request_quit
    cmp al, 'r'
    je request_restart
key_done:
    xor eax, eax
    ret
got_escape:
    mov eax, 1
    mov [ebp+20], eax
    jmp key_done
escape_intro:
    push eax
    xor eax, eax
    mov [ebp+20], eax
    pop eax
    cmp al, '['
    je got_intro
    cmp al, 'O'
    jne key_normal
got_intro:
    mov eax, 2
    mov [ebp+20], eax
    jmp key_done
escape_arrow:
    push eax
    xor eax, eax
    mov [ebp+20], eax
    pop eax
    cmp al, 'A'
    je up
    cmp al, 'B'
    je down
    cmp al, 'C'
    je right
    cmp al, 'D'
    je left
    jmp key_normal
request_quit:
    mov eax, 1
    ret
request_restart:
    mov eax, 2
    ret

left:
    mov eax, [ebp+48]
    add eax, -4
    call clamp
    mov [ebp+48], eax
    mov eax, -16
    mov [ebp+76], eax
    xor eax, eax
    mov [ebp+80], eax
    ret
right:
    mov eax, [ebp+48]
    add eax, 4
    call clamp
    mov [ebp+48], eax
    mov eax, 16
    mov [ebp+76], eax
    xor eax, eax
    mov [ebp+80], eax
    ret
up:
    mov eax, [ebp+52]
    add eax, -4
    call clamp
    mov [ebp+52], eax
    mov eax, -16
    mov [ebp+80], eax
    xor eax, eax
    mov [ebp+76], eax
    ret
down:
    mov eax, [ebp+52]
    add eax, 4
    call clamp
    mov [ebp+52], eax
    mov eax, 16
    mov [ebp+80], eax
    xor eax, eax
    mov [ebp+76], eax
    ret
fire_player:
    mov eax, [ebp+72]
    test eax, eax
    jnz key_done
    mov eax, [ebp+40]
    mov [ebp+56], eax
    mov eax, [ebp+44]
    mov [ebp+60], eax
    mov eax, [ebp+76]
    mov [ebp+64], eax
    mov eax, [ebp+80]
    mov [ebp+68], eax
    mov eax, 32
    mov [ebp+72], eax
    jmp key_done
fire_cpu:
    mov eax, [ebp+116]
    test eax, eax
    jnz key_done
    mov eax, [ebp+84]
    mov [ebp+100], eax
    mov eax, [ebp+88]
    mov [ebp+104], eax
    mov eax, [ebp+120]
    mov [ebp+108], eax
    mov eax, [ebp+124]
    mov [ebp+112], eax
    mov eax, 32
    mov [ebp+116], eax
    jmp key_done

; The CPU steers toward the pilot every fourth frame, reduces thrust
; near its target, and aims in up to eight directions before firing.
computer_ai:
    mov eax, [ebp+16]
    and eax, 3
    jne ai_shoot
    mov eax, [ebp+40]
    sub eax, [ebp+84]
    cmp eax, -52
    jl ai_left
    cmp eax, 52
    jg ai_right
    jmp ai_vertical
ai_left:
    mov eax, [ebp+92]
    sub eax, 1
    jmp ai_store_x
ai_right:
    mov eax, [ebp+92]
    add eax, 1
ai_store_x:
    call clamp
    mov [ebp+92], eax
ai_vertical:
    mov eax, [ebp+44]
    sub eax, [ebp+88]
    cmp eax, -52
    jl ai_up
    cmp eax, 52
    jg ai_down
    jmp ai_shoot
ai_up:
    mov eax, [ebp+96]
    sub eax, 1
    jmp ai_store_y
ai_down:
    mov eax, [ebp+96]
    add eax, 1
ai_store_y:
    call clamp
    mov [ebp+96], eax
ai_shoot:
    mov eax, [ebp+32]
    dec eax
    mov [ebp+32], eax
    jnz ai_done
    mov eax, 24
    mov [ebp+32], eax
    mov eax, [ebp+40]
    sub eax, [ebp+84]
    mov edx, eax
    mov eax, [ebp+44]
    sub eax, [ebp+88]
    mov ecx, eax
    mov eax, edx
    mov [ebp+128], eax
    mov eax, ecx
    mov [ebp+132], eax
    mov eax, edx
    call abs_eax
    mov [ebp+136], eax
    mov eax, ecx
    call abs_eax
    mov [ebp+140], eax
    shr eax, 1
    mov ecx, [ebp+136]
    cmp eax, ecx
    jle ai_aim_x
    xor eax, eax
    jmp ai_store_aim_x
ai_aim_x:
    mov eax, [ebp+128]
    call aim_axis
ai_store_aim_x:
    mov [ebp+120], eax
    mov eax, [ebp+136]
    shr eax, 1
    mov ecx, [ebp+140]
    cmp eax, ecx
    jle ai_aim_y
    xor eax, eax
    jmp ai_store_aim_y
ai_aim_y:
    mov eax, [ebp+132]
    call aim_axis
ai_store_aim_y:
    mov [ebp+124], eax
    jmp fire_cpu
ai_done:
    ret
aim_axis:
    cmp eax, -28
    jl aim_neg
    cmp eax, 28
    jg aim_pos
    xor eax, eax
    ret
aim_neg:
    mov eax, -16
    ret
aim_pos:
    mov eax, 16
    ret
abs_eax:
    test eax, eax
    jns abs_done
    neg eax
abs_done:
    ret
clamp:
    cmp eax, -9
    jge clamp_upper
    mov eax, -9
clamp_upper:
    cmp eax, 9
    jle clamp_done
    mov eax, 9
clamp_done:
    ret

; Spacewar 2b's ship update (bsg) combines stellar pull and thrust
; with velocity before integrating position. Our bounded well applies
; a stronger pull in its inner region and a weaker pull farther out.
gravity:
    ; EAX = x, ECX = y, returns EAX = pull x, EDX = pull y.
    mov ebx, eax
    xor edx, edx
    mov eax, [ebp+16]
    and eax, 3
    jne no_pull
    cmp ebx, 160
    jl no_pull
    cmp ebx, 496
    jg no_pull
    cmp ecx, 80
    jl no_pull
    cmp ecx, 256
    jg no_pull
    mov eax, 1
    cmp ebx, 256
    jl pull_y
    cmp ebx, 400
    jg pull_y
    cmp ecx, 112
    jl pull_y
    cmp ecx, 224
    jg pull_y
    mov eax, 2
pull_y:
    mov edx, eax
    cmp ecx, 168
    jl pull_x
    je zero_y
    neg edx
    jmp pull_x
zero_y:
    xor edx, edx
pull_x:
    cmp ebx, 328
    jl pull_done
    je no_pull
    neg eax
    ret
no_pull:
    xor eax, eax
pull_done:
    ret

move_player:
    mov eax, [ebp+40]
    mov ecx, [ebp+44]
    call gravity
    add eax, [ebp+48]
    call clamp
    mov [ebp+48], eax
    mov eax, edx
    add eax, [ebp+52]
    call clamp
    mov [ebp+52], eax
    mov eax, [ebp+40]
    add eax, [ebp+48]
    cmp eax, 16
    jge player_x_high
    add eax, 608
player_x_high:
    cmp eax, 624
    jl player_x_save
    sub eax, 608
player_x_save:
    mov [ebp+40], eax
    mov eax, [ebp+44]
    add eax, [ebp+52]
    cmp eax, 64
    jge player_y_high
    add eax, 224
player_y_high:
    cmp eax, 288
    jl player_y_save
    sub eax, 224
player_y_save:
    mov [ebp+44], eax
    mov eax, [ebp+72]
    test eax, eax
    jz move_player_done
    dec eax
    mov [ebp+72], eax
    mov eax, [ebp+56]
    add eax, [ebp+64]
    mov [ebp+56], eax
    cmp eax, 16
    jl stop_player_shot
    cmp eax, 624
    jge stop_player_shot
    mov eax, [ebp+60]
    add eax, [ebp+68]
    mov [ebp+60], eax
    cmp eax, 64
    jl stop_player_shot
    cmp eax, 288
    jge stop_player_shot
    mov ecx, eax
    mov eax, [ebp+56]
    call sun_contact
    test eax, eax
    jz move_player_done
stop_player_shot:
    xor eax, eax
    mov [ebp+72], eax
move_player_done:
    ret

move_cpu:
    mov eax, [ebp+84]
    mov ecx, [ebp+88]
    call gravity
    add eax, [ebp+92]
    call clamp
    mov [ebp+92], eax
    mov eax, edx
    add eax, [ebp+96]
    call clamp
    mov [ebp+96], eax
    mov eax, [ebp+84]
    add eax, [ebp+92]
    cmp eax, 16
    jge cpu_x_high
    add eax, 608
cpu_x_high:
    cmp eax, 624
    jl cpu_x_save
    sub eax, 608
cpu_x_save:
    mov [ebp+84], eax
    mov eax, [ebp+88]
    add eax, [ebp+96]
    cmp eax, 64
    jge cpu_y_high
    add eax, 224
cpu_y_high:
    cmp eax, 288
    jl cpu_y_save
    sub eax, 224
cpu_y_save:
    mov [ebp+88], eax
    mov eax, [ebp+116]
    test eax, eax
    jz move_cpu_done
    dec eax
    mov [ebp+116], eax
    mov eax, [ebp+100]
    add eax, [ebp+108]
    mov [ebp+100], eax
    cmp eax, 16
    jl stop_cpu_shot
    cmp eax, 624
    jge stop_cpu_shot
    mov eax, [ebp+104]
    add eax, [ebp+112]
    mov [ebp+104], eax
    cmp eax, 64
    jl stop_cpu_shot
    cmp eax, 288
    jge stop_cpu_shot
    mov ecx, eax
    mov eax, [ebp+100]
    call sun_contact
    test eax, eax
    jz move_cpu_done
stop_cpu_shot:
    xor eax, eax
    mov [ebp+116], eax
move_cpu_done:
    ret

contacts:
    mov eax, [ebp+72]
    test eax, eax
    jz contact_next_1
    mov eax, [ebp+56]
    sub eax, [ebp+84]
    call abs_eax
    cmp eax, 13
    jg contact_next_1
    mov eax, [ebp+60]
    sub eax, [ebp+88]
    call abs_eax
    cmp eax, 13
    jg contact_next_1
    mov eax, 1
    ret
contact_next_1:
    mov eax, [ebp+116]
    test eax, eax
    jz contact_next_2
    mov eax, [ebp+100]
    sub eax, [ebp+40]
    call abs_eax
    cmp eax, 13
    jg contact_next_2
    mov eax, [ebp+104]
    sub eax, [ebp+44]
    call abs_eax
    cmp eax, 13
    jg contact_next_2
    mov eax, 2
    ret
contact_next_2:
    mov eax, [ebp+40]
    mov ecx, [ebp+44]
    call sun_contact
    test eax, eax
    jnz sun_crash
    mov eax, [ebp+84]
    mov ecx, [ebp+88]
    call sun_contact
    test eax, eax
    jnz sun_crash
    xor eax, eax
    ret
sun_crash:
    mov eax, 3
    ret
sun_contact:
    cmp eax, 304
    jl outside_sun
    cmp eax, 352
    jge outside_sun
    cmp ecx, 144
    jl outside_sun
    cmp ecx, 192
    jge outside_sun
    mov eax, 1
    ret
outside_sun:
    xor eax, eax
    ret

player_point:
    inc dword [ebp+8]
    mov eax, [ebp+8]
    cmp eax, 10
    jl round_start
    mov esi, won
    jmp finish
computer_point:
    inc dword [ebp+12]
    mov eax, [ebp+12]
    cmp eax, 10
    jl round_start
    mov esi, lost
finish:
    push esi
    call status
    mov ebx, 2
    mov ecx, 22
    call cursor
    pop esi
    call print
wait_finish:
    mov eax, 4
    int 0x80
    or al, 32
    cmp al, 'r'
    je restart
    cmp al, 'q'
    jne wait_finish
quit:
    xor ebx, ebx
    mov eax, 1
    int 0x80

status:
    mov ebx, 2
    mov ecx, 2
    call cursor
    mov esi, player_label
    call print
    mov eax, [ebp+8]
    call score_digit
    mov esi, cpu_label
    call print
    mov eax, [ebp+12]
    jmp score_digit
score_digit:
    cmp eax, 10
    jne single_digit
    mov esi, ten_text
    jmp print
single_digit:
    mov ebx, eax
    add ebx, '0'
    call glyph
    mov ebx, ' '
    jmp glyph

draw_frame:
    xor eax, eax
    mov [ebp+24], eax
    mov ebx, 19
    mov ecx, 9
    call cursor
    mov esi, star_rim
    call print
    mov ebx, 19
    mov ecx, 10
    call cursor
    mov esi, star_core
    call print
    mov ebx, 19
    mov ecx, 11
    call cursor
    mov esi, star_rim
    call print
sprites:
    mov ebx, 'P'
    mov eax, [ebp+40]
    mov ecx, [ebp+44]
    call plot
    mov eax, [ebp+72]
    test eax, eax
    jz sprite_player_done
    mov ebx, '.'
    mov eax, [ebp+56]
    mov ecx, [ebp+60]
    call plot
sprite_player_done:
    mov ebx, 'C'
    mov eax, [ebp+84]
    mov ecx, [ebp+88]
    call plot
    mov eax, [ebp+116]
    test eax, eax
    jz sprite_cpu_done
    mov ebx, '+'
    mov eax, [ebp+100]
    mov ecx, [ebp+104]
    call plot
sprite_cpu_done:
    ret
plot:
    mov [ebp+28], ebx
    shr eax, 4
    mov ebx, eax
    mov eax, ecx
    shr eax, 4
    mov ecx, eax
    call cursor
    mov eax, [ebp+24]
    mov ebx, ' '
    test eax, eax
    jnz glyph
    mov ebx, [ebp+28]
    jmp glyph
cursor:
    mov eax, 5
    int 0x80
    ret
print:
    lodsb
    test al, al
    jz print_done
    movzx ebx, al
    call glyph
    jmp print
print_done:
    ret
glyph:
    mov eax, 3
    int 0x80
    ret

title: db "PERIHELION RESCUE - SOLAR DUEL", 0
player_label: db "Pilot ", 0
cpu_label: db "   Computer ", 0
ten_text: db "10", 0
controls: db "Arrows thrust  Space fire  R reset  Q quit", 0
legend: db "P Pilot   C Computer   * Sun   First to 10", 0
star_rim: db ".-.", 0
star_core: db "(*)", 0
won: db "You win. R replay / Q quit", 0
lost: db "Computer wins. R retry / Q quit", 0
