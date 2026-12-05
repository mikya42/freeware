# GlyphJet OS 0.2

A from-scratch 32-bit x86 teaching OS for a legacy BIOS virtual machine.
The boot sector, protected-mode entry, and kernel are written in NASM assembly
and freestanding C. The guest uses no C library or host runtime.

## Boot the rebuilt image

Build the image from this directory using the instructions below, then run:

```sh
qemu-system-i386 -boot a -drive file=glyphjet-os.img,format=raw,if=floppy,readonly=on
```

On an Apple Silicon Mac with Homebrew, `brew install qemu` installs the emulator.
The image uses an emulated x86 CPU and legacy BIOS. In a VM manager, attach it as
a 1.44 MB floppy and choose legacy BIOS with floppy boot.

Click the VM window and type `help`. The shell supports lowercase US keyboard
letters, digits, spaces, Enter, and Backspace. Commands are `help`, `about`,
`clear`, `fault` (deliberately triggers a CPU exception), and `halt`.
After `fault` or `halt`, restart the VM to get a new prompt.

To use the serial console in your terminal, add `-display none -serial stdio -monitor none`
to the QEMU command. The `clear` command clears both consoles. Run `pong` to play Paddle Rally.

## Rebuild from source

Install NASM, GNU Make, Python 3, QEMU, and a GNU bare-metal cross-toolchain
providing `i686-elf-gcc`, `i686-elf-ld`, and `i686-elf-objcopy`. Put the
tools on PATH. Run `make` to build and `make run` to boot. On x86 Linux,
`make CROSS=` also works with a GCC and GNU binutils that support 32-bit x86 ELF.
The build does not require 32-bit userspace libraries.

## Inspect the startup with GDB

In one terminal run `make debug` (add `CROSS=` as needed). In another run
`i686-elf-gdb build/kernel.elf` or use a GDB that supports i386, such as
`gdb-multiarch` on Debian. Then enter:

```gdb
target remote 127.0.0.1:1234
hbreak *0x7c00
continue
x/8xb 0x7c00
hbreak kernel_main
continue
info registers
```

QEMU starts paused. The first hardware breakpoint stops at the BIOS-loaded
boot sector. The second stops at the C kernel, with symbols from the ELF file.

## How it boots

1. The BIOS loads the signed boot sector at physical address `0x7c00`.
2. The boot sector sets VGA text mode and loads 16 floppy sectors at
   `0x10000`. The linker uses that address so the kernel fits in conventional
   memory and the BIOS read fits within one floppy track.
3. The boot sector loads a flat GDT, sets the protected-mode bit, and transfers
   control to the 32-bit kernel entry. The entry clears BSS and calls C.
4. The kernel writes characters at `0xb8000`, mirrors output to COM1, and
   polls PS/2 and COM1 for input. Its exception table routes CPU exceptions
   to a fatal handler. Maskable hardware interrupts remain disabled.

## Next milestones

1. Remap the PIC and add interrupt-driven keyboard input and a timer.
2. Collect the BIOS E820 memory map before switching modes, reserve kernel
   pages, and implement a physical page allocator and heap.
3. Add a scheduler, ring-3 tasks, and a system-call entry point.
4. Add a block device driver and a read-only FAT filesystem.

References: [OSDev roadmap](https://wiki.osdev.org/Creating_an_Operating_System),
[OSDev cross-compiler guide](https://wiki.osdev.org/GCC_Cross-Compiler), and
[QEMU GDB documentation](https://www.qemu.org/docs/master/system/gdb.html).
