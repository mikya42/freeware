; War Bets for GlyphJet OS. NASM Workbench target: FEX1.
bits 32
org 0x40000000
db 'FEX1'
dd start - $$

%define BANK dword [ebp-4]
%define CHOICE dword [ebp-8]
%define RED dword [ebp-12]
%define PINK dword [ebp-16]
%define RANDOM dword [ebp-20]
%define LEFT_POS dword [ebp-24]
%define RIGHT_POS dword [ebp-28]
%define STAKE 100
%define TROOPS 8
%define START_LEFT 12
%define START_RIGHT 35

start:
    mov ebp, esp
    sub esp, 28
    mov BANK, 1000
    xor eax, eax
    int 0x80
    xor eax, 0x7b51a273
    or eax, 1
    mov RANDOM, eax

round:
    mov eax, 7
    int 0x80
    mov CHOICE, 0
    mov RED, TROOPS
    mov PINK, TROOPS
    mov LEFT_POS, 0
    mov RIGHT_POS, 0
    call draw
    mov esi, select_prompt
    call message
.select:
    call key
    cmp al, 'q'
    je quit
    cmp al, 'r'
    je .red
    cmp al, 'p'
    jne .confirm
    mov CHOICE, 'P'
    mov esi, pick_p
    jmp .picked
.red:
    mov CHOICE, 'R'
    mov esi, pick_r
.picked:
    call message
    jmp .select
.confirm:
    cmp al, 10
    jne .select
    cmp CHOICE, 0
    je .select
    sub BANK, STAKE
    xor eax, eax
    int 0x80
    xor RANDOM, eax
    or RANDOM, 1

battle:
    mov LEFT_POS, START_LEFT
    mov RIGHT_POS, START_RIGHT
.approach:
    call draw
    mov esi, fighting
    call message
    mov ecx, 3
    call delay
    mov eax, RIGHT_POS
    sub eax, LEFT_POS
    cmp eax, 1
    jbe .collision
    inc LEFT_POS
    dec RIGHT_POS
    jmp .approach
.collision:
    call random
    test eax, 1
    jnz .red_wins
    dec RED
    mov LEFT_POS, 0
    mov esi, pink_hit
    jmp .result
.red_wins:
    dec PINK
    mov RIGHT_POS, 0
    mov esi, red_hit
.result:
    push esi
    call draw
    pop esi
    call message
    mov ecx, 12
    call delay
    cmp RED, 0
    je .pink_victory
    cmp PINK, 0
    jne battle
    mov eax, 'R'
    mov esi, red_victory
    jmp .payout
.pink_victory:
    mov eax, 'P'
    mov esi, pink_victory
.payout:
    push esi
    cmp eax, CHOICE
    jne .lost
    add BANK, STAKE*2
    mov edi, won_bet
    jmp .settled
.lost:
    mov edi, lost_bet
.settled:
    push edi
    mov LEFT_POS, 0
    mov RIGHT_POS, 0
    call draw
    pop edi
    pop esi
    call message
    mov ebx, 1
    mov ecx, 14
    call cursor
    mov esi, edi
    call string
    mov esi, repeat_prompt
    cmp BANK, STAKE
    jae .prompt
    mov esi, empty_bank
.prompt:
    mov ebx, 1
    mov ecx, 16
    call cursor
    call string
.wait:
    call key
    cmp al, 'q'
    je quit
    cmp al, 10
    jne .wait
    cmp BANK, STAKE
    jae round
    jmp .wait

quit:
    xor ebx, ebx
    mov eax, 1
    int 0x80

key:
    mov eax, 4
    int 0x80
    cmp al, 'A'
    jb .done
    cmp al, 'Z'
    ja .done
    or al, 32
.done:
    ret

delay:
    xor eax, eax
    int 0x80
    mov edx, eax
.wait:
    call key
    cmp al, 'q'
    je quit
    xor eax, eax
    int 0x80
    sub eax, edx
    cmp eax, ecx
    jb .wait
    ret

random:
    mov eax, RANDOM
    mov edx, eax
    shl edx, 13
    xor eax, edx
    mov edx, eax
    shr edx, 17
    xor eax, edx
    mov edx, eax
    shl edx, 5
    xor eax, edx
    mov RANDOM, eax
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
    mov ebx, 1
    mov ecx, 4
    call cursor
    mov ebx, 196
    call color
    mov esi, left_count
    call string
    mov eax, RED
    call number
    mov ebx, 35
    mov ecx, 4
    call cursor
    mov ebx, 213
    call color
    mov esi, right_count
    call string
    mov eax, PINK
    call number
    mov ebx, 1
    mov ecx, 7
    call cursor
    mov ebx, 244
    call color
    mov esi, arena
    call string

    mov ebx, 196
    call color
    mov ecx, 9
    mov ebx, 3
    call cursor
    mov edi, RED
    cmp LEFT_POS, 0
    je .red_base
    dec edi
.red_base:
    mov eax, 'R'
    call base
    cmp LEFT_POS, 0
    je .pink
    mov ebx, LEFT_POS
    mov ecx, 9
    call cursor
    mov ebx, 'R'
    call put
.pink:
    mov ebx, 213
    call color
    mov ecx, 9
    mov ebx, 37
    call cursor
    mov edi, PINK
    cmp RIGHT_POS, 0
    je .pink_base
    dec edi
.pink_base:
    mov eax, 'P'
    call base
    cmp RIGHT_POS, 0
    je .done
    mov ebx, RIGHT_POS
    mov ecx, 9
    call cursor
    mov ebx, 'P'
    call put
.done:
    mov ebx, 250
    jmp color

; EAX is the faction glyph. EDI is the unit count.
base:
    mov edx, eax
.loop:
    test edi, edi
    jz .done
    mov ebx, edx
    call put
    dec edi
    jmp .loop
.done:
    ret

message:
    mov ebx, 1
    mov ecx, 12
    call cursor
    push esi
    mov esi, blank_line
    call string
    mov ebx, 1
    mov ecx, 12
    call cursor
    pop esi
    jmp string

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

title db 'WAR BETS   |   Bank $',0
padding db '         ',0
left_count db 'Red base R: ',0
right_count db 'Pink base P: ',0
arena db '+---------+                        +---------+',10
      db '| RED     |                        |    PINK |',10
      db '|         |                        |         |',10
      db '+---------+                        +---------+',0
blank_line db '                                              ',0
select_prompt db 'Bet R or P. Stake $100. Q quits.',0
pick_r db 'Red selected. Enter to place your $100 bet.',0
pick_p db 'Pink selected. Enter to place your $100 bet.',0
fighting db 'Battle in progress. Q quits.',0
red_hit db 'Contact! Red wins the clash. One P is out.',0
pink_hit db 'Contact! Pink wins the clash. One R is out.',0
red_victory db 'Red wins the war!',0
pink_victory db 'Pink wins the war!',0
won_bet db 'Bet won. Net gain: $100.',0
lost_bet db 'Bet lost. Net loss: $100.',0
repeat_prompt db 'Enter for another war. Q quits.',0
empty_bank db 'Bank is empty. Q returns to GlyphJet OS.',0
