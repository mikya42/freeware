; Steal A Car 0.4.1. Readable full NASM source is included separately.
; Workbench instructions without an opcode-table entry use db with an instruction comment.
; Steal A Car for GlyphJet OS, NASM Workbench FEX1.
bits 32
org 0x40000000
  db "FEX1"
  dd start - $$

; Hostile records reuse the police position/projectile fields at a different offset.
; ESI is the byte offset of the police car being updated or drawn.

start:
  mov ebp,esp
  cld
  sub esp,520
  xor eax,eax
  int 0x80
  xor eax,0x51f83a25
  mov [ebp+-28],eax
restart:
  db 199,69,252,21,0,0,0 ; mov dword [ebp-4], 21
  db 199,69,248,13,0,0,0 ; mov dword [ebp-8], 13
  db 199,69,244,0,0,0,0 ; mov dword [ebp-12], 0
  db 199,69,240,0,0,0,0 ; mov dword [ebp-16], 0
  db 199,69,236,0,0,0,0 ; mov dword [ebp-20], 0
  db 199,69,200,0,0,0,0 ; mov dword [ebp-56], 0
  db 199,69,196,255,255,255,255 ; mov dword [ebp-60], -1
  db 199,69,192,0,0,0,0 ; mov dword [ebp-64], 0
  db 199,69,164,1,0,0,0 ; mov dword [ebp-92], 1
  db 199,69,160,0,0,0,0 ; mov dword [ebp-96], 0
  db 199,69,156,0,0,0,0 ; mov dword [ebp-100], 0
  db 199,69,140,0,0,0,0 ; mov dword [ebp-116], 0
  db 199,69,132,0,0,0,0 ; mov dword [ebp-124], 0
  db 199,69,224,0,0,0,0 ; mov dword [ebp-32], 0
  db 199,69,220,100,0,0,0 ; mov dword [ebp-36], 100
  db 199,69,216,232,3,0,0 ; mov dword [ebp-40], 1000
  call random
  and eax,31
  add eax,30
  mov [ebp+-44],eax
  db 199,69,208,0,0,0,0 ; mov dword [ebp-48], 0
  db 199,69,128,0,0,0,0 ; mov dword [ebp-128], 0
  mov esi,-300
restart_clear_enemies:
  db 199,132,53,36,255,255,255,0,0,0,0 ; mov dword [ebp+esi-220], 0
  db 199,132,53,44,255,255,255,0,0,0,0 ; mov dword [ebp+esi-212], 0
  db 199,132,53,60,255,255,255,0,0,0,0 ; mov dword [ebp+esi-196], 0
  add esi,28
  cmp esi,-76
  jl restart_clear_enemies
  db 49,255 ; xor edi, edi
restart_people:
  call spawn_person
  inc edi
  cmp edi,6
  jb restart_people
  mov eax,7
  int 0x80
  xor eax,eax
  int 0x80
  mov [ebp+-24],eax

game:
  call key
  cmp al,'q'
  je quit
  db 131,125,240,3 ; cmp dword [ebp-16], 3
  jb game_live
  cmp al,10
  je restart
  jmp game_time
game_live:
  db 131,125,240,2 ; cmp dword [ebp-16], 2
  je game_time
  cmp al,' '
  je game_fire
  db 131,125,240,1 ; cmp dword [ebp-16], 1
  jne game_movement
  cmp al,'p'
  je game_park
game_movement:
  mov ebx,[ebp+-4]
  mov ecx,[ebp+-8]
  cmp al,'a'
  je game_left
  cmp al,'d'
  je game_right
  cmp al,'w'
  je game_up
  cmp al,'s'
  jne game_time
  inc ecx
  jmp game_vertical_move
game_left:
  dec ebx
  jmp game_horizontal_move
game_right:
  inc ebx
game_horizontal_move:
  mov edx,ebx
  db 43,85,252 ; sub edx, dword [ebp-4]
  db 137,85,164 ; mov dword [ebp-92], edx
  db 199,69,160,0,0,0,0 ; mov dword [ebp-96], 0
  jmp game_move
game_up:
  dec ecx
game_vertical_move:
  mov edx,ecx
  db 43,85,248 ; sub edx, dword [ebp-8]
  db 137,85,160 ; mov dword [ebp-96], edx
  db 199,69,164,0,0,0,0 ; mov dword [ebp-92], 0
game_move:
  cmp ebx,2
  jb game_time
  cmp ebx,43
  ja game_time
  cmp ecx,3
  jb game_time
  cmp ecx,15
  ja game_time
  mov [ebp+-4],ebx
  db 137,77,248 ; mov dword [ebp-8], ecx
  db 199,69,132,0,0,0,0 ; mov dword [ebp-124], 0
  db 131,125,240,0 ; cmp dword [ebp-16], 0
  jne game_drive_move
  db 59,93,140 ; cmp ebx, dword [ebp-116]
  jne game_interact
  db 59,77,136 ; cmp ecx, dword [ebp-120]
  jne game_interact
  db 199,69,140,0,0,0,0 ; mov dword [ebp-116], 0
  call start_chase
  jmp game_time
game_drive_move:
  call shop_collision
  jmp game_time
game_interact:
  call interactions
  jmp game_time
game_fire:
  db 131,125,156,0 ; cmp dword [ebp-100], 0
  jne game_time
  mov eax,[ebp+-4]
  mov [ebp+-100],eax
  mov eax,[ebp+-8]
  mov [ebp+-104],eax
  mov eax,[ebp+-92]
  mov [ebp+-108],eax
  mov eax,[ebp+-96]
  mov [ebp+-112],eax
  jmp game_time
game_park:
  mov eax,[ebp+-4]
  mov [ebp+-116],eax
  mov eax,[ebp+-8]
  mov [ebp+-120],eax
  call exit_car
game_time:
  xor eax,eax
  int 0x80
  sub eax,[ebp+-24]
  js game
  db 131,69,232,8 ; add dword [ebp-24], 8
  db 131,125,240,3 ; cmp dword [ebp-16], 3
  jae game_draw
  call update
game_draw:
  call draw
  jmp game

quit:
  mov eax,1
  xor ebx,ebx
  int 0x80

key:
  mov eax,4
  int 0x80
  test al,al
  jz key_done
  cmp al,27
  je key_escape
  db 131,125,200,1 ; cmp dword [ebp-56], 1
  je key_prefix
  db 131,125,200,2 ; cmp dword [ebp-56], 2
  je key_direction
  cmp al,0x80
  je key_left
  cmp al,0x81
  je key_right
  cmp al,0x82
  je key_up
  cmp al,0x83
  je key_down
key_plain:
  cmp al,'A'
  jb key_done
  cmp al,'Z'
  ja key_done
  or al,32
key_done:
  ret
key_escape:
  db 199,69,200,1,0,0,0 ; mov dword [ebp-56], 1
  jmp key_ignore
key_prefix:
  db 199,69,200,0,0,0,0 ; mov dword [ebp-56], 0
  cmp al,'['
  je key_sequence
  cmp al,'O'
  jne key_plain
key_sequence:
  db 199,69,200,2,0,0,0 ; mov dword [ebp-56], 2
  jmp key_ignore
key_direction:
  cmp al,64
  jb key_ignore
  db 199,69,200,0,0,0,0 ; mov dword [ebp-56], 0
  cmp al,'D'
  je key_left
  cmp al,'C'
  je key_right
  cmp al,'A'
  je key_up
  cmp al,'B'
  jne key_ignore
key_down:
  mov al,'s'
  ret
key_left:
  mov al,'a'
  ret
key_right:
  mov al,'d'
  ret
key_up:
  mov al,'w'
  ret
key_ignore:
  xor eax,eax
  ret

random:
  db 105,69,228,13,102,25,0 ; imul eax, dword [ebp-28], 1664525
  add eax,1013904223
  mov [ebp+-28],eax
  shr eax,16
  ret

spawn_person:
  call random
  and eax,31
  add eax,5
  db 136,68,189,168 ; mov [(ebp-88)+edi*4], al
  call random
  and eax,3
  add eax,3
  db 247,199,1,0,0,0 ; test edi, 1
  jz spawn_person_store
  add eax,9
spawn_person_store:
  cmp eax,6
  jne spawn_person_write
  db 128,124,189,168,35 ; cmp byte [(ebp-88)+edi*4], 35
  jb spawn_person_write
  db 198,68,189,168,34 ; mov byte [(ebp-88)+edi*4], 35-1
spawn_person_write:
  db 136,68,189,169 ; mov [(ebp-88)+edi*4+1], al
  ret

; EDI is the traffic slot. Returns EBX=x and ECX=y.
car_position:
  mov eax,[ebp+-20]
  shr eax,2
  db 107,215,14 ; imul edx, edi, 14
  add eax,edx
  xor edx,edx
  mov ebx,42
  db 247,243 ; div ebx
  mov ecx,8
  cmp edi,3
  jae car_position_west
  db 141,90,2 ; lea ebx, [edx+2]
  ret
car_position_west:
  mov ecx,10
  mov ebx,43
  db 41,211 ; sub ebx, edx
  ret

interactions:
  db 131,125,240,0 ; cmp dword [ebp-16], 0
  jne interactions_done
  db 49,255 ; xor edi, edi
interactions_person:
  db 15,182,68,189,168 ; movzx eax, byte [(ebp-88)+edi*4]
  db 59,69,252 ; cmp eax, dword [ebp-4]
  jne interactions_next_person
  db 15,182,68,189,169 ; movzx eax, byte [(ebp-88)+edi*4+1]
  db 59,69,248 ; cmp eax, dword [ebp-8]
  jne interactions_next_person
  call random
  xor edx,edx
  mov ecx,96
  div ecx
  add edx,5
  db 1,85,244 ; add dword [ebp-12], edx
  db 137,85,192 ; mov dword [ebp-64], edx
  db 199,69,128,0,0,0,0 ; mov dword [ebp-128], 0
  call spawn_person
interactions_next_person:
  inc edi
  cmp edi,6
  jb interactions_person
  db 131,125,132,0 ; cmp dword [ebp-124], 0
  jne interactions_done
  db 49,255 ; xor edi, edi
interactions_car:
  call car_position
  db 59,93,252 ; cmp ebx, dword [ebp-4]
  jne interactions_next_car
  db 59,77,248 ; cmp ecx, dword [ebp-8]
  jne interactions_next_car
  mov [ebp+-60],edi
  db 199,69,140,0,0,0,0 ; mov dword [ebp-116], 0
  jmp start_chase
interactions_next_car:
  inc edi
  cmp edi,6
  jb interactions_car
interactions_done:
  ret

start_chase:
  db 199,69,240,1,0,0,0 ; mov dword [ebp-16], 1
  call random
  and eax,4-1
  inc eax
  mov [ebp+-32],eax
  mov edi,eax
  db 49,246 ; xor esi, esi
  xor ecx,ecx
start_chase_spawn:
  db 199,132,53,36,255,255,255,0,0,0,0 ; mov dword [ebp+esi-220], 0
  db 199,132,53,44,255,255,255,0,0,0,0 ; mov dword [ebp+esi-212], 0
  db 133,255 ; test edi, edi
  jz start_chase_next
  mov eax,41
  db 131,125,252,23 ; cmp dword [ebp-4], 23
  jb start_chase_place
  mov eax,4
start_chase_place:
  db 137,132,53,36,255,255,255 ; mov dword [ebp+esi-220], eax
  db 141,68,73,4 ; lea eax, [ecx+ecx*2+4]
  db 137,132,53,40,255,255,255 ; mov dword [ebp+esi-216], eax
  dec edi
start_chase_next:
  inc ecx
  add esi,24
  cmp ecx,4
  jb start_chase_spawn
  ret

update:
  db 255,69,236 ; inc dword [ebp-20]
  call check_gang_shots
  db 131,125,240,5 ; cmp dword [ebp-16], 5
  je update_end
  call advance_shot
  db 247,69,236,3,0,0,0 ; test dword [ebp-20], 3
  jnz update_chase
  call move_people
  call interactions
update_chase:
  db 131,125,224,0 ; cmp dword [ebp-32], 0
  je update_done
  db 49,246 ; xor esi, esi
update_car:
  call check_shot_hit
  call update_police
  db 131,125,240,3 ; cmp dword [ebp-16], 3
  je update_end
  call check_shot_hit
  add esi,24
  db 131,254,96 ; cmp esi, 24*4
  jb update_car
update_done:
  call spawn_encounters
  call check_gang_shots
  db 131,125,240,5 ; cmp dword [ebp-16], 5
  je update_end
  call update_gangs
  db 131,125,240,4 ; cmp dword [ebp-16], 4
  jae update_end
  jmp check_gang_shots
update_end:
  ret

; Entering the Chop Shop sells the car and returns the driver to foot.
shop_collision:
  db 131,125,248,6 ; cmp dword [ebp-8], 6
  jne shop_collision_done
  db 131,125,252,35 ; cmp dword [ebp-4], 35
  jb shop_collision_done
  db 131,125,252,42 ; cmp dword [ebp-4], 42
  ja shop_collision_done
  db 131,69,244,100 ; add dword [ebp-12], 100
  db 199,69,192,100,0,0,0 ; mov dword [ebp-64], 100
  db 199,69,128,1,0,0,0 ; mov dword [ebp-128], 1
  db 199,69,140,0,0,0,0 ; mov dword [ebp-116], 0
  jmp exit_car
shop_collision_done:
  ret

exit_car:
  db 199,69,132,1,0,0,0 ; mov dword [ebp-124], 1
  db 199,69,240,0,0,0,0 ; mov dword [ebp-16], 0
  db 199,69,156,0,0,0,0 ; mov dword [ebp-100], 0
  db 199,69,224,0,0,0,0 ; mov dword [ebp-32], 0
  ; Step onto the adjacent row on foot.
  mov eax,[ebp+-8]
  dec eax
  cmp eax,3
  jae exit_car_store
  add eax,2
exit_car_store:
  mov [ebp+-8],eax
  ret

spawn_encounters:
  db 131,125,208,0 ; cmp dword [ebp-48], 0
  jne spawn_encounters_king
  db 129,125,244,64,66,15,0 ; cmp dword [ebp-12], 1000000
  jb spawn_encounters_king
  db 199,69,208,1,0,0,0 ; mov dword [ebp-48], 1
  mov esi,-104
  mov edx,1000
  call spawn_gang_member
spawn_encounters_king:
  mov esi,-300
  db 131,188,53,36,255,255,255,0 ; cmp dword [ebp+esi-220], 0
  jne spawn_encounters_street
  mov eax,[ebp+-40]
  db 57,69,244 ; cmp dword [ebp-12], eax
  jb spawn_encounters_street
  cmp eax,1000000
  ja spawn_encounters_street
  db 129,69,216,232,3,0,0 ; add dword [ebp-40], 1000
  mov edx,100
  call spawn_gang_member
  mov esi,-160
spawn_encounters_escort:
  ; Refresh the escort for each new Kingpin.
  mov edx,1
  call spawn_gang_member
  add esi,28
  cmp esi,-104
  jl spawn_encounters_escort
spawn_encounters_street:
  db 131,125,240,0 ; cmp dword [ebp-16], 0
  jne spawn_encounters_done
  mov eax,[ebp+-20]
  db 59,69,212 ; cmp eax, dword [ebp-44]
  jb spawn_encounters_done
  call random
  and eax,63
  add eax,[ebp+-20]
  add eax,65
  mov [ebp+-44],eax
  call random
  and eax,3
  db 141,120,1 ; lea edi, [eax+1]
  mov esi,-272
spawn_encounters_spawn:
  db 131,188,53,36,255,255,255,0 ; cmp dword [ebp+esi-220], 0
  jne spawn_encounters_next
  mov edx,1
  call spawn_gang_member
  dec edi
  jz spawn_encounters_done
spawn_encounters_next:
  add esi,28
  cmp esi,-160
  jl spawn_encounters_spawn
spawn_encounters_done:
  ret

; ESI selects a record and EDX gives its starting HP.
spawn_gang_member:
  db 137,148,53,60,255,255,255 ; mov dword [ebp+esi-196], edx
  db 199,132,53,44,255,255,255,0,0,0,0 ; mov dword [ebp+esi-212], 0
  db 199,132,53,36,255,255,255,3,0,0,0 ; mov dword [ebp+esi-220], 3
  db 131,125,252,23 ; cmp dword [ebp-4], 23
  jae spawn_gang_member_row
  db 199,132,53,36,255,255,255,42,0,0,0 ; mov dword [ebp+esi-220], 42
spawn_gang_member_row:
  call random
  and eax,7
  db 107,206,3 ; imul ecx, esi, 3
  db 193,233,2 ; shr ecx, 2
  db 1,200 ; add eax, ecx
  and eax,7
  add eax,7
  db 137,132,53,40,255,255,255 ; mov dword [ebp+esi-216], eax
  ret

check_gang_shots:
  mov esi,-300
check_gang_shots_enemy:
  mov eax,[ebp+-100]
  test eax,eax
  jz check_gang_shots_done
  db 59,132,53,36,255,255,255 ; cmp eax, dword [ebp+esi-220]
  jne check_gang_shots_next
  mov eax,[ebp+-104]
  db 59,132,53,40,255,255,255 ; cmp eax, dword [ebp+esi-216]
  jne check_gang_shots_next
  db 199,69,156,0,0,0,0 ; mov dword [ebp-100], 0
  db 131,172,53,60,255,255,255,10 ; sub dword [ebp+esi-196], 10
  jg check_gang_shots_done
  db 199,132,53,60,255,255,255,0,0,0,0 ; mov dword [ebp+esi-196], 0
  db 199,132,53,36,255,255,255,0,0,0,0 ; mov dword [ebp+esi-220], 0
  db 199,132,53,44,255,255,255,0,0,0,0 ; mov dword [ebp+esi-212], 0
  cmp esi,-104
  jne check_gang_shots_done
  db 199,69,240,5,0,0,0 ; mov dword [ebp-16], 5
  ret
check_gang_shots_next:
  add esi,28
  cmp esi,-76
  jl check_gang_shots_enemy
check_gang_shots_done:
  ret

update_gangs:
  mov esi,-300
update_gangs_enemy:
  db 131,188,53,36,255,255,255,0 ; cmp dword [ebp+esi-220], 0
  je update_gangs_next
  cmp esi,-300
  je update_gangs_active
  cmp esi,-104
  je update_gangs_active
  db 131,125,240,0 ; cmp dword [ebp-16], 0
  je update_gangs_active
  db 199,132,53,44,255,255,255,0,0,0,0 ; mov dword [ebp+esi-212], 0
  jmp update_gangs_next
update_gangs_active:
  call gang_attack
  db 131,125,240,4 ; cmp dword [ebp-16], 4
  je update_gangs_done
  call gang_pursuit
update_gangs_next:
  add esi,28
  cmp esi,-76
  jl update_gangs_enemy
update_gangs_done:
  ret

gang_attack:
  db 131,188,53,44,255,255,255,0 ; cmp dword [ebp+esi-212], 0
  jne gang_attack_flying
  mov eax,esi
  add eax,[ebp+-20]
  mov ecx,15
  cmp esi,-104
  jne gang_attack_cooldown
  mov ecx,63
gang_attack_cooldown:
  db 133,200 ; test eax, ecx
  jnz gang_attack_done
  call launch
  db 131,188,53,44,255,255,255,0 ; cmp dword [ebp+esi-212], 0
  je gang_attack_done
  jmp gang_attack_move
gang_attack_flying:
  call gang_hit_player
  db 131,188,53,44,255,255,255,0 ; cmp dword [ebp+esi-212], 0
  je gang_attack_done
gang_attack_move:
  db 139,132,53,52,255,255,255 ; mov eax, dword [ebp+esi-204]
  db 1,132,53,44,255,255,255 ; add dword [ebp+esi-212], eax
  db 139,132,53,56,255,255,255 ; mov eax, dword [ebp+esi-200]
  db 1,132,53,48,255,255,255 ; add dword [ebp+esi-208], eax
  db 131,188,53,44,255,255,255,2 ; cmp dword [ebp+esi-212], 2
  jb gang_attack_remove
  db 131,188,53,44,255,255,255,43 ; cmp dword [ebp+esi-212], 43
  ja gang_attack_remove
  db 131,188,53,48,255,255,255,3 ; cmp dword [ebp+esi-208], 3
  jb gang_attack_remove
  db 131,188,53,48,255,255,255,15 ; cmp dword [ebp+esi-208], 15
  jbe gang_hit_player
gang_attack_remove:
  db 199,132,53,44,255,255,255,0,0,0,0 ; mov dword [ebp+esi-212], 0
gang_attack_done:
  ret

gang_hit_player:
  db 139,132,53,44,255,255,255 ; mov eax, dword [ebp+esi-212]
  db 59,69,252 ; cmp eax, dword [ebp-4]
  jne gang_hit_player_done
  db 139,132,53,48,255,255,255 ; mov eax, dword [ebp+esi-208]
  db 59,69,248 ; cmp eax, dword [ebp-8]
  jne gang_hit_player_done
  db 199,132,53,44,255,255,255,0,0,0,0 ; mov dword [ebp+esi-212], 0
  db 131,109,220,10 ; sub dword [ebp-36], 10
  jne gang_hit_player_done
  db 199,69,240,4,0,0,0 ; mov dword [ebp-16], 4
gang_hit_player_done:
  ret

gang_pursuit:
  db 247,69,236,7,0,0,0 ; test dword [ebp-20], 7
  jnz gang_pursuit_done
  mov eax,[ebp+-4]
  db 43,132,53,36,255,255,255 ; sub eax, dword [ebp+esi-220]
  mov edx,[ebp+-8]
  db 43,148,53,40,255,255,255 ; sub edx, dword [ebp+esi-216]
  mov ecx,eax
  test ecx,ecx
  jns gang_pursuit_abs_y
  neg ecx
gang_pursuit_abs_y:
  mov ebx,edx
  test ebx,ebx
  jns gang_pursuit_spacing
  neg ebx
gang_pursuit_spacing:
  db 1,217 ; add ecx, ebx
  cmp ecx,3
  jbe gang_pursuit_done
  cmp esi,-104
  jne gang_pursuit_axis
  ; Closing slowly leaves room to dodge during the final fight.
  db 247,69,236,8,0,0,0 ; test dword [ebp-20], 8
  jnz gang_pursuit_done
gang_pursuit_axis:
  test edx,edx
  jz gang_pursuit_horizontal
  test eax,eax
  jz gang_pursuit_vertical
  db 247,69,236,8,0,0,0 ; test dword [ebp-20], 8
  jz gang_pursuit_vertical
gang_pursuit_horizontal:
  test eax,eax
  db 15,159,193 ; setg cl
  db 15,182,201 ; movzx ecx, cl
  db 141,12,77,255,255,255,255 ; lea ecx, [ecx*2-1]
  db 1,140,53,36,255,255,255 ; add dword [ebp+esi-220], ecx
  ret
gang_pursuit_vertical:
  test edx,edx
  db 15,159,193 ; setg cl
  db 15,182,201 ; movzx ecx, cl
  db 141,12,77,255,255,255,255 ; lea ecx, [ecx*2-1]
  db 1,140,53,40,255,255,255 ; add dword [ebp+esi-216], ecx
gang_pursuit_done:
  ret

update_police:
  db 131,188,53,36,255,255,255,0 ; cmp dword [ebp+esi-220], 0
  je update_police_done
  db 131,125,240,2 ; cmp dword [ebp-16], 2
  je update_police_pursue
  db 131,188,53,44,255,255,255,0 ; cmp dword [ebp+esi-212], 0
  jne update_police_fly
  db 247,69,236,7,0,0,0 ; test dword [ebp-20], 7
  jnz update_police_pursue
  call launch
  db 131,188,53,44,255,255,255,0 ; cmp dword [ebp+esi-212], 0
  je update_police_pursue
update_police_fly:
  db 139,132,53,52,255,255,255 ; mov eax, dword [ebp+esi-204]
  db 1,132,53,44,255,255,255 ; add dword [ebp+esi-212], eax
  db 139,132,53,56,255,255,255 ; mov eax, dword [ebp+esi-200]
  db 1,132,53,48,255,255,255 ; add dword [ebp+esi-208], eax
  db 131,188,53,44,255,255,255,2 ; cmp dword [ebp+esi-212], 2
  jb update_police_remove
  db 131,188,53,44,255,255,255,43 ; cmp dword [ebp+esi-212], 43
  ja update_police_remove
  db 131,188,53,48,255,255,255,3 ; cmp dword [ebp+esi-208], 3
  jb update_police_remove
  db 131,188,53,48,255,255,255,15 ; cmp dword [ebp+esi-208], 15
  ja update_police_remove
  db 139,132,53,44,255,255,255 ; mov eax, dword [ebp+esi-212]
  db 59,69,252 ; cmp eax, dword [ebp-4]
  jne update_police_pursue
  db 139,132,53,48,255,255,255 ; mov eax, dword [ebp+esi-208]
  db 59,69,248 ; cmp eax, dword [ebp-8]
  jne update_police_pursue
  db 199,69,240,2,0,0,0 ; mov dword [ebp-16], 2
  db 199,69,156,0,0,0,0 ; mov dword [ebp-100], 0
  db 199,132,53,44,255,255,255,0,0,0,0 ; mov dword [ebp+esi-212], 0
  ret
update_police_remove:
  db 199,132,53,44,255,255,255,0,0,0,0 ; mov dword [ebp+esi-212], 0
update_police_pursue:
  db 247,69,236,3,0,0,0 ; test dword [ebp-20], 3
  jnz update_police_done
  mov eax,[ebp+-4]
  db 43,132,53,36,255,255,255 ; sub eax, dword [ebp+esi-220]
  mov edx,[ebp+-8]
  db 43,148,53,40,255,255,255 ; sub edx, dword [ebp+esi-216]
  db 131,125,240,2 ; cmp dword [ebp-16], 2
  je update_police_step
  ; Hold a two-tile gap while the target is still driving.
  mov ecx,eax
  test ecx,ecx
  jns update_police_abs_y
  neg ecx
update_police_abs_y:
  mov ebx,edx
  test ebx,ebx
  jns update_police_range
  neg ebx
update_police_range:
  db 1,217 ; add ecx, ebx
  cmp ecx,2
  jbe update_police_done
update_police_step:
  test edx,edx
  jz update_police_horizontal
  db 247,69,236,4,0,0,0 ; test dword [ebp-20], 4
  jz update_police_vertical
  test eax,eax
  jz update_police_vertical
update_police_horizontal:
  test eax,eax
  jz update_police_check_arrest
  db 15,159,193 ; setg cl
  db 15,182,201 ; movzx ecx, cl
  db 141,12,77,255,255,255,255 ; lea ecx, [ecx*2-1]
  db 1,140,53,36,255,255,255 ; add dword [ebp+esi-220], ecx
  jmp update_police_check_arrest
update_police_vertical:
  test edx,edx
  db 15,159,193 ; setg cl
  db 15,182,201 ; movzx ecx, cl
  db 141,12,77,255,255,255,255 ; lea ecx, [ecx*2-1]
  db 1,140,53,40,255,255,255 ; add dword [ebp+esi-216], ecx
update_police_check_arrest:
  db 131,125,240,2 ; cmp dword [ebp-16], 2
  jne update_police_done
  db 139,132,53,36,255,255,255 ; mov eax, dword [ebp+esi-220]
  db 59,69,252 ; cmp eax, dword [ebp-4]
  jne update_police_done
  db 139,132,53,40,255,255,255 ; mov eax, dword [ebp+esi-216]
  db 59,69,248 ; cmp eax, dword [ebp-8]
  jne update_police_done
  db 199,69,240,3,0,0,0 ; mov dword [ebp-16], 3
update_police_done:
  ret

advance_shot:
  db 131,125,156,0 ; cmp dword [ebp-100], 0
  je advance_shot_done
  mov eax,[ebp+-108]
  db 1,69,156 ; add dword [ebp-100], eax
  mov eax,[ebp+-112]
  db 1,69,152 ; add dword [ebp-104], eax
  db 131,125,156,2 ; cmp dword [ebp-100], 2
  jb advance_shot_remove
  db 131,125,156,43 ; cmp dword [ebp-100], 43
  ja advance_shot_remove
  db 131,125,152,3 ; cmp dword [ebp-104], 3
  jb advance_shot_remove
  db 131,125,152,15 ; cmp dword [ebp-104], 15
  jbe advance_shot_done
advance_shot_remove:
  db 199,69,156,0,0,0,0 ; mov dword [ebp-100], 0
advance_shot_done:
  ret

check_shot_hit:
  mov eax,[ebp+-100]
  test eax,eax
  jz check_shot_hit_done
  db 59,132,53,36,255,255,255 ; cmp eax, dword [ebp+esi-220]
  jne check_shot_hit_done
  mov eax,[ebp+-104]
  db 59,132,53,40,255,255,255 ; cmp eax, dword [ebp+esi-216]
  jne check_shot_hit_done
  db 199,132,53,36,255,255,255,0,0,0,0 ; mov dword [ebp+esi-220], 0
  db 199,132,53,44,255,255,255,0,0,0,0 ; mov dword [ebp+esi-212], 0
  db 199,69,156,0,0,0,0 ; mov dword [ebp-100], 0
  db 255,77,224 ; dec dword [ebp-32]
check_shot_hit_done:
  ret

; Fire horizontally, vertically, or diagonally when aligned.
launch:
  mov eax,[ebp+-4]
  db 43,132,53,36,255,255,255 ; sub eax, dword [ebp+esi-220]
  mov edx,[ebp+-8]
  db 43,148,53,40,255,255,255 ; sub edx, dword [ebp+esi-216]
  test eax,eax
  jz launch_aligned
  test edx,edx
  jz launch_aligned
  mov ecx,eax
  db 57,209 ; cmp ecx, edx
  je launch_aligned
  neg ecx
  db 57,209 ; cmp ecx, edx
  jne launch_done
launch_aligned:
  xor ecx,ecx
  test eax,eax
  jz launch_dx
  db 15,159,193 ; setg cl
  db 141,12,77,255,255,255,255 ; lea ecx, [ecx*2-1]
launch_dx:
  db 137,140,53,52,255,255,255 ; mov dword [ebp+esi-204], ecx
  xor ecx,ecx
  test edx,edx
  jz launch_dy
  db 15,159,193 ; setg cl
  db 141,12,77,255,255,255,255 ; lea ecx, [ecx*2-1]
launch_dy:
  db 137,140,53,56,255,255,255 ; mov dword [ebp+esi-200], ecx
  db 11,140,53,52,255,255,255 ; or ecx, dword [ebp+esi-204]
  jz launch_done
  db 139,132,53,36,255,255,255 ; mov eax, dword [ebp+esi-220]
  db 137,132,53,44,255,255,255 ; mov dword [ebp+esi-212], eax
  db 139,132,53,40,255,255,255 ; mov eax, dword [ebp+esi-216]
  db 137,132,53,48,255,255,255 ; mov dword [ebp+esi-208], eax
launch_done:
  ret

move_people:
  db 49,255 ; xor edi, edi
move_people_loop:
  call random
  and eax,7
  db 15,182,92,189,168 ; movzx ebx, byte [(ebp-88)+edi*4]
  db 15,182,76,189,169 ; movzx ecx, byte [(ebp-88)+edi*4+1]
  cmp eax,0
  je move_people_left
  cmp eax,1
  je move_people_right
  cmp eax,2
  je move_people_up
  cmp eax,3
  jne move_people_next
  inc ecx
  jmp move_people_bounds
move_people_left:
  dec ebx
  jmp move_people_bounds
move_people_right:
  inc ebx
  jmp move_people_bounds
move_people_up:
  dec ecx
move_people_bounds:
  cmp ebx,2
  jb move_people_next
  cmp ebx,43
  ja move_people_next
  cmp ecx,3
  jb move_people_next
  cmp ecx,15
  ja move_people_next
  cmp ecx,6
  jne move_people_road
  cmp ebx,35
  jb move_people_road
  cmp ebx,42
  jbe move_people_next
move_people_road:
  cmp ecx,7
  jb move_people_store
  cmp ecx,12
  jb move_people_next
move_people_store:
  db 136,92,189,168 ; mov [(ebp-88)+edi*4], bl
  db 136,76,189,169 ; mov [(ebp-88)+edi*4+1], cl
move_people_next:
  inc edi
  cmp edi,6
  jb move_people_loop
  ret

draw:
  mov ebx,1
  mov ecx,1
  call cursor
  mov ebx,51
  call color
  mov esi,title
  call string
  mov eax,[ebp+-12]
  call number
  mov esi,health_label
  call string
  mov eax,[ebp+-36]
  call number
  mov esi,padding
  call string

  mov ebx,244
  call color
  mov ebx,1
  mov ecx,2
  call cursor
  mov esi,map
  call string

  mov ebx,35
  mov ecx,6
  call cursor
  mov ebx,220
  call color
  mov esi,shop_name
  call string

  db 49,255 ; xor edi, edi
draw_person:
  db 15,182,92,189,168 ; movzx ebx, byte [(ebp-88)+edi*4]
  db 15,182,76,189,169 ; movzx ecx, byte [(ebp-88)+edi*4+1]
  call cursor
  mov ebx,220
  db 247,199,1,0,0,0 ; test edi, 1
  jz draw_person_color
  mov ebx,213
draw_person_color:
  call color
  mov ebx,'M'
  db 247,199,1,0,0,0 ; test edi, 1
  jz draw_person_glyph
  mov ebx,'F'
draw_person_glyph:
  call put
  inc edi
  cmp edi,6
  jb draw_person

  mov ebx,250
  call color
  db 49,255 ; xor edi, edi
draw_traffic:
  db 59,125,196 ; cmp edi, dword [ebp-60]
  je draw_next_car
  call car_position
  call cursor
  mov ebx,'C'
  call put
draw_next_car:
  inc edi
  cmp edi,6
  jb draw_traffic

  db 131,125,140,0 ; cmp dword [ebp-116], 0
  je draw_police
  mov ebx,[ebp+-116]
  mov ecx,[ebp+-120]
  call cursor
  mov ebx,'C'
  call put
draw_police:
  db 131,125,224,0 ; cmp dword [ebp-32], 0
  je draw_gangs
  db 49,246 ; xor esi, esi
draw_police_car:
  db 131,188,53,36,255,255,255,0 ; cmp dword [ebp+esi-220], 0
  je draw_next_police
  call police_color
  db 139,156,53,36,255,255,255 ; mov ebx, dword [ebp+esi-220]
  db 139,140,53,40,255,255,255 ; mov ecx, dword [ebp+esi-216]
  call cursor
  mov ebx,'P'
  call put
  db 131,188,53,44,255,255,255,0 ; cmp dword [ebp+esi-212], 0
  je draw_next_police
  db 139,156,53,44,255,255,255 ; mov ebx, dword [ebp+esi-212]
  db 139,140,53,48,255,255,255 ; mov ecx, dword [ebp+esi-208]
  call cursor
  mov ebx,'*'
  call put
draw_next_police:
  add esi,24
  db 131,254,96 ; cmp esi, 24*4
  jb draw_police_car
draw_gangs:
  mov esi,-300
draw_gang:
  db 131,188,53,36,255,255,255,0 ; cmp dword [ebp+esi-220], 0
  je draw_next_gang
  mov ebx,196
  call color
  db 139,156,53,36,255,255,255 ; mov ebx, dword [ebp+esi-220]
  db 139,140,53,40,255,255,255 ; mov ecx, dword [ebp+esi-216]
  call cursor
  mov ebx,'G'
  cmp esi,-300
  jne draw_godfather
  mov ebx,'K'
draw_godfather:
  cmp esi,-104
  jne draw_enemy_glyph
  mov ebx,'H'
draw_enemy_glyph:
  call put
  db 131,188,53,44,255,255,255,0 ; cmp dword [ebp+esi-212], 0
  je draw_next_gang
  db 139,156,53,44,255,255,255 ; mov ebx, dword [ebp+esi-212]
  db 139,140,53,48,255,255,255 ; mov ecx, dword [ebp+esi-208]
  call cursor
  mov ebx,'*'
  call put
draw_next_gang:
  add esi,28
  cmp esi,-76
  jl draw_gang
draw_player_shot:
  db 131,125,156,0 ; cmp dword [ebp-100], 0
  je draw_player
  mov ebx,118
  call color
  mov ebx,[ebp+-100]
  mov ecx,[ebp+-104]
  call cursor
  mov ebx,'+'
  call put
draw_player:
  mov ebx,118
  db 131,125,240,2 ; cmp dword [ebp-16], 2
  jb draw_player_color
  mov ebx,208
draw_player_color:
  call color
  mov ebx,[ebp+-4]
  mov ecx,[ebp+-8]
  call cursor
  mov ebx,'@'
  db 131,125,240,0 ; cmp dword [ebp-16], 0
  je draw_player_glyph
  db 131,125,240,4 ; cmp dword [ebp-16], 4
  jae draw_player_glyph
  mov ebx,'C'
  db 131,125,240,3 ; cmp dword [ebp-16], 3
  jne draw_player_glyph
  call police_color
  mov ebx,'P'
draw_player_glyph:
  call put

  mov ebx,1
  mov ecx,18
  call cursor
  mov ebx,250
  call color
  mov esi,controls
  call string
  call draw_bosses
  mov ebx,1
  mov ecx,20
  call cursor
  mov esi,blank
  call string
  mov ebx,1
  mov ecx,20
  call cursor
  mov esi,walking
  db 131,125,240,0 ; cmp dword [ebp-16], 0
  je draw_message
  db 131,125,240,1 ; cmp dword [ebp-16], 1
  jne draw_check_disabled
  mov esi,driving
  db 131,125,224,0 ; cmp dword [ebp-32], 0
  jne draw_message
  mov esi,police_down
  jmp draw_message
draw_check_disabled:
  mov esi,disabled
  db 131,125,240,2 ; cmp dword [ebp-16], 2
  je draw_message
  mov ebx,203
  call color
  mov esi,arrested
  db 131,125,240,3 ; cmp dword [ebp-16], 3
  je draw_message
  mov esi,defeated
  db 131,125,240,4 ; cmp dword [ebp-16], 4
  je draw_message
  mov ebx,118
  call color
  mov esi,victory
draw_message:
  call string
  mov ebx,1
  mov ecx,21
  call cursor
  mov esi,blank
  call string
  mov ebx,1
  mov ecx,21
  call cursor
  db 131,125,240,3 ; cmp dword [ebp-16], 3
  jae draw_retry
  db 131,125,192,0 ; cmp dword [ebp-64], 0
  je draw_done
  mov ebx,220
  call color
  mov esi,cash_label
  db 131,125,128,0 ; cmp dword [ebp-128], 0
  je draw_cash
  mov esi,parts_label
draw_cash:
  call string
  mov eax,[ebp+-64]
  jmp number
draw_retry:
  mov esi,replay
  jmp string
draw_done:
  ret

draw_bosses:
  mov ebx,1
  mov ecx,19
  call cursor
  mov esi,blank
  call string
  mov ebx,1
  mov ecx,19
  call cursor
  mov ebx,196
  call color
  mov esi,-300
  db 139,132,53,60,255,255,255 ; mov eax, dword [ebp+esi-196]
  test eax,eax
  jz draw_bosses_final
  push eax
  mov esi,king_hp_label
  call string
  pop eax
  call number
draw_bosses_final:
  mov ebx,22
  mov ecx,19
  call cursor
  mov esi,-104
  db 139,132,53,60,255,255,255 ; mov eax, dword [ebp+esi-196]
  test eax,eax
  jz draw_bosses_done
  push eax
  mov esi,final_hp_label
  call string
  pop eax
  call number
draw_bosses_done:
  ret

police_color:
  mov ebx,39
  db 247,69,236,4,0,0,0 ; test dword [ebp-20], 4
  jz color
  mov ebx,196
  jmp color

cursor:
  mov eax,5
  int 0x80
  ret
color:
  mov eax,6
  int 0x80
  ret
put:
  mov eax,3
  int 0x80
  ret
string:
  lodsb
  test al,al
  jz string_done
  movzx ebx,al
  call put
  jmp string
string_done:
  ret
number:
  xor edx,edx
  mov ecx,10
  div ecx
  push edx
  test eax,eax
  jz number_digit
  call number
number_digit:
  pop ebx
  add ebx,'0'
  jmp put

title:
  db "STEAL A CAR | Bank $",0
health_label:
  db " | Health ",0
padding:
  db "%        ",0
shop_name:
  db "CHOPSHOP",0
map:
  db "+------------------------------------------+",10
  db "|                                          |",10
  db "|                                          |",10
  db "|                                          |",10
  db "|                                          |",10
  db "|==========================================|",10
  db "|                                          |",10
  db "- - - - - - - - - - - - - - - - - - - - - --",10
  db "|                                          |",10
  db "|==========================================|",10
  db "|                                          |",10
  db "|                                          |",10
  db "|                                          |",10
  db "|                                          |",10
  db "+------------------------------------------+",0
blank:
  db "                                              ",0
controls:
  db "WASD/arrows  Space fire  P park  Q quit",0
walking:
  db "@ ON FOOT: Walk into M/F or a C car.",0
driving:
  db "DRIVING: Fire in your last direction.",0
police_down:
  db "Pursuit cleared. P to park.",0
parts_label:
  db "Chop Shop sold parts: $",0
king_hp_label:
  db "K Kingpin HP ",0
final_hp_label:
  db "H Godfather HP ",0
defeated:
  db "Game Over. Health 0%.",0
victory:
  db "You Have Won You're Now A Millionaire",0
disabled:
  db "CAR DISABLED. Police are closing in.",0
arrested:
  db "You Are Under Arrest",0
replay:
  db "Enter starts over. Q quits.",0
cash_label:
  db "Last pickup: $",0
