bits 32
section .text.entry
global _start
extern kernel_main
extern __bss_start, __bss_end
_start:
    xor eax, eax
    mov edi, __bss_start
    mov ecx, __bss_end
    sub ecx, edi
    rep stosb
    call kernel_main
.halt:
    cli
    hlt
    jmp .halt

section .text
extern interrupt_dispatch
global vector_table, irq_timer, irq_keyboard, syscall_entry, launch_entry, load_tables
load_tables:
    mov eax, [esp+4]
    lgdt [eax]
    mov ax, 0x28
    ltr ax
    ret

%macro VECTOR 1
vector_%1:
%if %1 != 8 && %1 != 10 && %1 != 11 && %1 != 12 && %1 != 13 && %1 != 14 && %1 != 17 && %1 != 21 && %1 != 29 && %1 != 30
    push dword 0
%endif
    push dword %1
    jmp interrupt_common
%endmacro

%assign v 0
%rep 32
    VECTOR v
    %assign v v+1
%endrep
irq_timer:
    push dword 0
    push dword 32
    jmp interrupt_common
irq_keyboard:
    push dword 0
    push dword 33
    jmp interrupt_common
syscall_entry:
    push dword 0
    push dword 128
    jmp interrupt_common
launch_entry:
    push dword 0
    push dword 129
interrupt_common:
    pusha
    cld
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    push esp
    call interrupt_dispatch
    mov esp, eax
    mov ax, 0x10
    test byte [esp+44], 3
    jz .segments
    mov ax, 0x23
.segments:
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    popa
    add esp, 8
    iretd

section .rodata
vector_table:
%assign v 0
%rep 32
    dd vector_%+v
    %assign v v+1
%endrep

global user_start, user_end
user_start:
    test ecx, ecx
    jz .normal
    mov eax, [0x10000]  ; The guard demo expects a user-mode page fault.
    ud2
.normal:
    mov eax, 0
    int 0x80
    mov esi, eax
    mov eax, 2
    int 0x80
    mov ebx, eax
    push ebx
.spin:
    xor eax, eax
    int 0x80
    sub eax, esi
    cmp eax, 30
    jb .spin
    pop ebx
    mov eax, 1
    int 0x80
    ud2
user_end:

section .note.GNU-stack noalloc noexec nowrite progbits
