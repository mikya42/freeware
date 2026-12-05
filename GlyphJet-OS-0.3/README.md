# GlyphJet OS 0.3

A 32-bit x86 development build for UTM on macOS, with the Paddle Rally game from 0.2.

## Start the VM

[Download the UTM bundle](./GlyphJet-OS-0.3-UTM.zip?raw=true), unzip it, open `GlyphJet-OS-0.3.utm`, and click **Play** in UTM. The VM
opens a serial terminal. If the terminal starts blank, press **Return**.
Type `help` at the `glyph>` prompt.

| Command | What it does |
|---|---|
| `ticks` | Shows 100 Hz timer ticks and the number of PS/2 IRQs. UTM terminal keystrokes arrive over serial. |
| `mem` | Shows the E820 record count and free pages, then exercises a 6,000-byte heap allocation. |
| `tasks` | Runs two preemptible ring-3 tasks and reports their timeslices and exit codes. |
| `guard` | Triggers a user-mode page fault on a kernel address, then lets the other task finish. |
| `ls` | Lists files on the attached FAT16 disk. |
| `cat README.TXT` | Reads and displays a sample text file spanning two FAT clusters. |
| `pong` | Starts Paddle Rally. Press **W** or **S** to move and **Q** to quit. |

## Rebuild

In the `Source` directory, run `make` with NASM, Python 3, GNU Make,
and an `i686-elf-` GCC/binutils toolchain. On x86 Linux with GNU GCC and
binutils that support 32-bit ELF, run `make CROSS=`. The build creates
`glyphjet-os.img` and `fat16.img`. Run `make run` to boot the images with
`qemu-system-i386`. This uses VGA and PS/2 input. The UTM VM packages the
same boot image as an IDE master disk.

## Implementation

- The bootloader collects the BIOS E820 memory map in real mode and enables
  A20 before entering protected mode. The physical allocator manages RAM
  between 1 MiB and 64 MiB, excluding firmware-reserved ranges. Reserving
  the first MiB protects the kernel, stack, and firmware data. The heap
  allocates and frees whole contiguous page runs.
- The PIC is remapped to vectors 0x20 and 0x28. IRQ0 increments the PIT tick
  count, and IRQ1 fills a PS/2 input queue. COM1 is polled so the same shell
  works in the UTM terminal.
- A TSS supplies the kernel stack for ring-3 entry. Each task gets its own
  address space and stack. The timer rotates tasks every five ticks.
  The `int 0x80` ABI takes the syscall number in EAX. Call 0 returns ticks,
  call 1 exits with the code in EBX, and call 2 returns the task ID.
  The shell runs demonstrations built into the kernel.
- The ATA driver reads 512-byte sectors from the primary IDE slave. The
  filesystem supports FAT16 volumes starting at sector zero, with root-level
  8.3 filenames. The driver issues read commands only. The demo volume is
  supplied as the VM's second IDE disk.

[OSDev PIC reference](https://wiki.osdev.org/8259_PIC)  
[OSDev task state segment reference](https://wiki.osdev.org/Task_State_Segment)
