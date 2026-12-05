# GlyphJet OS 0.6.1

## Assemble the assembler inside GlyphJet OS

1. [Download the UTM bundle](./GlyphJet-OS-0.6.1-Self-Hosting-UTM.zip?raw=true), unzip it, and open `GlyphJet-OS-0.6.1.utm` in UTM.
2. Start the VM. At the `glyph>` prompt, type `run asm.fex`. Press Return again at the source-file prompt to select `ASM.ASM`.
3. Type `run @output` to launch the copy just assembled inside GlyphJet OS. Press Return again to assemble the same source.
4. Look for `Output matches the previous image byte for byte.` Both native generations produce 8,426 bytes.

To try a smaller example, type `run @output` again, enter `INPUT.ASM` at the source prompt, and then type `run @output` once more. This time the example runs and exits with code 42.

The output slot lives in RAM. Each successful assembly replaces its contents. A failed assembly leaves the previous contents available. The slot is cleared on reboot.

## Supported assembly

The two-pass assembler accepts a subset of 32-bit NASM flat-binary syntax.

| Feature | Supported forms |
| --- | --- |
| Labels | Global labels and scoped `.local` labels. Forward and backward references. Labels end in a colon. |
| Expressions | Decimal and `0x` literals, one-byte single-quoted characters, symbols, `$` for the current output address, and `$$` for the origin. Unary sign and additive `+` and `-` expressions use 32-bit arithmetic. |
| Directives | `bits 32`, optional `org` before labels and output, `db` for bytes or quoted strings, and `dd` for little-endian dwords. |
| Instructions | Near branches and calls, register moves, immediate arithmetic and comparisons, stack operations, interrupts, and selected memory and string instruction forms. The opcode table at the end of `Source/ASM.ASM` lists exact operand forms. A `#` marks an expression field. |

Use lowercase mnemonics and register names, keep bracketed operands compact, and use semicolons for comments. The assembler accepts LF or CRLF text, up to 32,767 source bytes, 512 labels, and 32,768 output bytes. A runnable FEX1 image begins with `db "FEX1"` and a dword entry offset, typically `dd start - $$`. Set `org 0x40000000` when using absolute load addresses.

The native encoder uses fixed-width relative branches and selected fixed-width immediates so forward references take the same space in both passes. Desktop NASM may choose shorter encodings for the same source. Compare the first and second **native** outputs to check for a byte-identical rebuild.

## Sources and host rebuild

`Source/ASM.ASM` is the exact source on the bundled FAT16 disk, including its opcode table. `Source/Apps/Assembler.asm` contains the assembler implementation before table generation. `Source/make_asm_source.py` uses desktop NASM to generate operand templates when rebuilding from the split sources. Once the seed VM is built, both native bootstrap passes run entirely inside GlyphJet OS.

On an x86 Linux build host with 32-bit GCC/binutils, NASM, Make and Python 3, run `make CROSS=` in `Source`. Use `make` if you have the configured `i686-elf-` tools. To add source to a custom FAT16 disk, pass its path and the bundled app files to `make_fat.py`. FAT16 filenames use 8.3 format. Shut down the VM before swapping disks.

The kernel supports FEX1 images up to 32 KiB, followed by an unmapped guard page at `0x40008000` and a 96 KiB writable stack starting at `0x40009000`. Use ESP to allocate stack memory. The existing FAT16 read and RAM output syscalls remain available. Syscall 10 compares a readable stack buffer (EBX pointer, ECX length) with the last published image and returns 1 for identical bytes, 0 for a mismatch, or `0xffffffff` for an invalid range.

The preview was verified in QEMU with IDE and emulated AHCI storage. UTM uses the IDE configuration in this bundle.
