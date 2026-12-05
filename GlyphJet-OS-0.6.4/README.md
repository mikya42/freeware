# GlyphJet OS 0.6.4 File Manager

[Download the UTM ZIP](./GlyphJet-OS-0.6.4-File-Manager-UTM.zip?raw=true), unzip it, open `GlyphJet-OS-0.6.4.utm` in UTM, and click Play.
At the `glyph>` prompt, type `files` and press Return.

| Key | Action |
| --- | --- |
| Up / Down or W / S | Move the selection up or down |
| N / P | Go to the next or previous page |
| Return | Launch a selected FEX1 app or preview other files |
| 1 | Preview the selected file as text |
| 2 | Preview its bytes in hexadecimal |
| 3 | Show its size and FAT attributes |
| 4 | Refresh the directory |
| B / Esc | Return to the file list from a preview or details |
| Q | Return to the GlyphJet OS shell |

When an app launched from the menu exits, control returns to the shell.
The kernel checks the FEX1 header and entry offset before running the app.

The manager reads regular files in the FAT16 root directory. It offers
read-only access. Text and hex previews display 128 bytes at a time,
with 16 bytes per row. Text displays tabs and line breaks as spaces and
other nonprintable bytes as periods.

The package includes the native assembly source at `Source/Apps/FILES.asm`.
To build the OS on x86 Linux with NASM, Make, Python 3, and a freestanding
32-bit GCC/binutils toolchain, use `make CROSS=` from `Source`.
Use `make` with the configured `i686-elf-` cross-toolchain.

The file manager uses `int 0x80` syscall 11 to enumerate root entries
and syscall 12 to read a file window. Syscall 11 takes the first
zero-based file index in EBX, a writable stack buffer in ECX, and a count
of 1–11 records in EDX. It returns the count copied. Each 20-byte record
has a NUL-terminated 13-byte name, a FAT attribute byte, two reserved
bytes, and a little-endian 32-bit size. Syscall 12 takes the filename
pointer in EBX, a writable stack buffer in ECX, its capacity in EDX,
and the starting file offset in ESI. It returns the bytes read, or zero
at end of file. Both calls return `0xffffffff` on error.

Syscall 13 requests launch of a FAT16 .FEX file. EBX points to the name.
A successful request exits the current app and hands the name to the
normal FEX1 loader. An invalid request returns `0xffffffff`.

Nebula Guard and the self-hosting assembler are included. For the
assembler walkthrough and syntax guide, see `Assembler.md`.
