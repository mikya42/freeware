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
extern kernel_fault
global fault_entry
fault_entry:
    cli
    cld
    and esp, -16
    call kernel_fault
    ud2

section .note.GNU-stack noalloc noexec nowrite progbits
