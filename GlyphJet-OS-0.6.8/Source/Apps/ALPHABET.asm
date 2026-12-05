; Alphabet Box for GlyphJet OS 0.6.6 and NASM Workbench (GlyphJet OS FEX1).
bits 32
org 0x40000000
db 'FEX1'
dd start - $$

%define RNG        dword [ebp-4]
%define NEXT       dword [ebp-8]
%define PLAYER     dword [ebp-12]
%define WORD_PTR   dword [ebp-16]
%define LENGTH     dword [ebp-20]
%define MASK       dword [ebp-24]
%define LEFT_COUNT dword [ebp-28]
%define SPAWN      dword [ebp-32]
%define ESCAPE     dword [ebp-36]
%define RESULT     dword [ebp-40]
%define OBJECTS    144
%define SLOTS      6
%define ROW        0
%define COLUMN     4
%define TARGET     8
%define SYMBOL     12
%define ITEM_SIZE  16
%define CATCH_ROW  18
%define FIRST_X    3
%define LAST_X     41
%define BOX_X      22
%define BOX_Y      5
%define BOMB       'O'

start:
    mov ebp, esp
    sub esp, 144
    xor eax, eax
    int 0x80
    xor eax, 0x7f4a7c15
    mov RNG, eax
    mov ESCAPE, 0
    mov eax, 7
    int 0x80
    mov esi, intro
    call print
.wait:
    call input
    cmp al, 'q'
    je quit
    cmp al, 10
    jne .wait

new_round:
    xor eax, eax
    int 0x80
    add RNG, eax
    or RNG, 1
    call random
    xor edx, edx
    mov ecx, (words_end - words) / 9
    div ecx
    imul edx, 9
    add edx, words
    mov WORD_PTR, edx
    xor ecx, ecx
.length:
    inc ecx
    cmp byte [edx+ecx], 0
    jne .length
    mov LENGTH, ecx
    mov LEFT_COUNT, ecx
    mov MASK, 0
    mov PLAYER, BOX_X
    mov RESULT, 0
    mov SPAWN, 1
    lea edi, [ebp-OBJECTS]
    xor eax, eax
    mov ecx, SLOTS * ITEM_SIZE / 4
    rep stosd

    mov eax, 7
    int 0x80
    mov esi, board
    call print
    call draw_word
    call draw_player
    xor eax, eax
    int 0x80
    add eax, 11
    mov NEXT, eax

game:
    call input
    cmp al, 'q'
    je quit
    cmp al, 0x80
    je .left
    cmp al, 'a'
    je .left
    cmp al, 0x81
    je .right
    cmp al, 'd'
    jne .timer
.right:
    cmp PLAYER, LAST_X
    jae .timer
    call erase_player
    inc PLAYER
    call draw_player
    jmp .timer
.left:
    cmp PLAYER, FIRST_X
    jbe .timer
    call erase_player
    dec PLAYER
    call draw_player
.timer:
    xor eax, eax
    int 0x80
    sub eax, NEXT
    js game
    add NEXT, 11
    call update
    cmp RESULT, 0
    je game

    call draw_word
    mov ebx, 1
    mov ecx, 22
    call cursor
    cmp RESULT, 2
    je .bomb_result
    mov esi, won
    call print
    mov esi, result_word
    call print
    mov esi, WORD_PTR
    call print
    jmp .replay
.bomb_result:
    call erase_player
    mov ebx, 196
    call color
    mov ebx, PLAYER
    dec ebx
    mov ecx, CATCH_ROW+1
    call cursor
    mov esi, fallen_sprite
    call print
    mov ebx, 1
    mov ecx, 22
    call cursor
    mov esi, lost
    call print
.replay:
    mov ebx, 250
    call color
    mov esi, replay
    call print
.result_key:
    call input
    cmp al, 'q'
    je quit
    cmp al, 10
    jne .result_key
    jmp new_round

quit:
    xor ebx, ebx
    mov eax, 1
    int 0x80

; Poll a key and recognize both terminal arrow encodings and PS/2 arrows.
input:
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
    xor eax, eax
    ret
.prefix:
    mov ESCAPE, 0
    cmp al, '['
    je .sequence
    cmp al, 'O'
    jne .plain
.sequence:
    mov ESCAPE, 2
    xor eax, eax
    ret
.direction:
    cmp al, 0x40
    jb .ignore
    mov ESCAPE, 0
    cmp al, 'D'
    je .left
    cmp al, 'C'
    jne .ignore
    mov al, 0x81
    ret
.left:
    mov al, 0x80
    ret
.ignore:
    xor eax, eax
    ret

random:
    mov eax, RNG
    mov edx, eax
    shl edx, 13
    xor eax, edx
    mov edx, eax
    shr edx, 17
    xor eax, edx
    mov edx, eax
    shl edx, 5
    xor eax, edx
    mov RNG, eax
    ret

update:
    ; A fatal landing freezes the current frame before any objects move.
    lea edi, [ebp-OBJECTS]
    mov esi, SLOTS
.check_bomb:
    cmp dword [edi+ROW], CATCH_ROW-1
    jne .check_next
    cmp dword [edi+SYMBOL], -1
    jne .check_next
    mov eax, [edi+TARGET]
    sub eax, PLAYER
    inc eax
    cmp eax, 2
    ja .check_next
    mov RESULT, 2
    ret
.check_next:
    add edi, ITEM_SIZE
    dec esi
    jnz .check_bomb
    ; Clear all old positions before painting the new frame.
    lea edi, [ebp-OBJECTS]
    mov esi, SLOTS
.erase:
    mov ecx, [edi+ROW]
    test ecx, ecx
    jz .erase_next
    mov ebx, [edi+COLUMN]
    call cursor
    mov al, ' '
    call put
.erase_next:
    add edi, ITEM_SIZE
    dec esi
    jnz .erase

    lea edi, [ebp-OBJECTS]
    mov esi, SLOTS
.move:
    mov ecx, [edi+ROW]
    test ecx, ecx
    jz .move_next
    inc ecx
    cmp ecx, CATCH_ROW
    je .land
    mov [edi+ROW], ecx
    ; Interpolate the horizontal position from the box to a random column.
    mov eax, [edi+TARGET]
    sub eax, BOX_X
    lea edx, [ecx-BOX_Y]
    imul eax, edx
    cdq
    mov ebx, CATCH_ROW - BOX_Y
    idiv ebx
    add eax, BOX_X
    mov [edi+COLUMN], eax
    jmp .move_next
.land:
    mov dword [edi+ROW], 0
    mov eax, [edi+TARGET]
    sub eax, PLAYER
    inc eax
    cmp eax, 2
    ja .move_next
    mov eax, [edi+SYMBOL]
    cmp eax, -1
    je .move_next
    call catch_letter
.move_next:
    add edi, ITEM_SIZE
    dec esi
    jnz .move
    cmp LEFT_COUNT, 0
    jne .spawn
    mov RESULT, 1
    jmp .done
.spawn:
    dec SPAWN
    jnz .paint
    mov SPAWN, 4
    call spawn
.paint:
    lea edi, [ebp-OBJECTS]
    mov esi, SLOTS
.object:
    mov ecx, [edi+ROW]
    test ecx, ecx
    jz .object_next
    mov ebx, [edi+COLUMN]
    call cursor
    mov ebx, 226
    cmp dword [edi+SYMBOL], -1
    jne .color
    mov ebx, 196
.color:
    call color
    mov eax, [edi+SYMBOL]
    cmp eax, -1
    jne .symbol
    mov al, BOMB
.symbol:
    call put
.object_next:
    add edi, ITEM_SIZE
    dec esi
    jnz .object
    call draw_word
.done:
    ret

spawn:
    lea edi, [ebp-OBJECTS]
    mov ecx, SLOTS
.slot:
    cmp dword [edi+ROW], 0
    je .free
    add edi, ITEM_SIZE
    loop .slot
    ret
.free:
    call random
    xor edx, edx
    mov ecx, 37
    div ecx
    add edx, FIRST_X + 1
    mov [edi+TARGET], edx
    mov dword [edi+ROW], BOX_Y
    mov dword [edi+COLUMN], BOX_X
    call random
    and eax, 7
    cmp eax, 1
    jbe .bomb
    cmp eax, 3
    jbe .decoy
    ; Bias useful drops toward slots the player still needs.
    call random
    xor edx, edx
    div LEFT_COUNT
    xor ecx, ecx
.required:
    bt MASK, ecx
    jc .next
    test edx, edx
    jz .chosen
    dec edx
.next:
    inc ecx
    jmp .required
.chosen:
    mov eax, WORD_PTR
    movzx eax, byte [eax+ecx]
    jmp .store
.decoy:
    call random
    xor edx, edx
    mov ecx, 26
    div ecx
    lea eax, [edx+'A']
    jmp .store
.bomb:
    mov eax, -1
.store:
    mov [edi+SYMBOL], eax
    ret

catch_letter:
    push esi
    mov esi, WORD_PTR
    xor ecx, ecx
.find:
    cmp ecx, LENGTH
    jae .done
    cmp al, [esi+ecx]
    jne .advance
    bt MASK, ecx
    jnc .catch
.advance:
    inc ecx
    jmp .find
.catch:
    bts MASK, ecx
    dec LEFT_COUNT
.done:
    pop esi
    ret

draw_word:
    mov ebx, 7
    mov ecx, 2
    call cursor
    mov ebx, 51
    call color
    mov esi, WORD_PTR
    xor ecx, ecx
.next:
    mov al, '_'
    bt MASK, ecx
    jnc .write
    mov al, [esi+ecx]
.write:
    call put
    mov al, ' '
    call put
    inc ecx
    cmp ecx, LENGTH
    jb .next
    ret

erase_player:
    mov ebx, PLAYER
    dec ebx
    mov ecx, CATCH_ROW
    call cursor
    mov esi, blank_player
    call print
    mov ebx, PLAYER
    mov ecx, CATCH_ROW+1
    call cursor
    mov al, ' '
    jmp put

draw_player:
    mov ebx, 46
    call color
    mov ebx, PLAYER
    dec ebx
    mov ecx, CATCH_ROW
    call cursor
    mov esi, player_sprite
    call print
    mov ebx, PLAYER
    mov ecx, CATCH_ROW+1
    call cursor
    mov al, 'A'
    jmp put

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
    call put
    jmp print
.done:
    ret
put:
    movzx ebx, al
    mov eax, 3
    int 0x80
    ret

intro db 'ALPHABET BOX 0.2',10,10,'Catch the letters to complete a mystery word.',10
      db 'A red O is a bomb. One hit ends the round.',10
      db 'Use Left/Right or A/D. Q quits.',10,10,'Press Enter to play.',10,0
board db 'ALPHABET BOX 0.2',10,'Word: ',10
      db '              +---------------+',10
      db '              | ALPHABET BOX  |',10
      db '              +------   ------+',10
      db 10,10,10,10,10,10,10,10,10,10,10,10,10,10
      db '-------------------------------------------',10
      db 'Left/Right or A/D   Red O = bomb   Q quits',0
player_sprite db '-o-',0
blank_player db '   ',0
won db 'You caught every letter!',0
fallen_sprite db 'o--',0
lost db 'You Were Killed By A Red O Bomb',0
result_word db '  Word: ',0
replay db 10,'Enter plays again. Q quits.',0
words:
%macro word_row 1
%%begin:
    db %1
    times 9-($-%%begin) db 0
%endmacro
    word_row "ROCKET"
    word_row "PLANET"
    word_row "GARDEN"
    word_row "COMET"
    word_row "PUZZLE"
    word_row "ORANGE"
    word_row "FOREST"
    word_row "BUTTON"
    word_row "CASTLE"
    word_row "LETTER"
    word_row "PAPER"
    word_row "RABBIT"
    word_row "MONKEY"
    word_row "WINTER"
    word_row "SUMMER"
    word_row "BRIDGE"
    word_row "PICKLE"
    word_row "BOTTLE"
    word_row "CAMERA"
    word_row "FLOWER"
    word_row "WINDOW"
    word_row "PUFFIN"
    word_row "BALLOON"
    word_row "BUBBLE"
    word_row "SUNSHINE"
    word_row "CUPCAKE"
    word_row "POPCORN"
    word_row "RAINBOW"
words_end:
