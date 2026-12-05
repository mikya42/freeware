# GlyphJet OS 0.4

## Try the sample apps

[Download the UTM bundle](./GlyphJet-OS-0.4-UTM.zip?raw=true), unzip it and open `GlyphJet-OS-0.4.utm` in UTM. Start the VM and press
**Return** if the terminal is blank. Run `ls` to list the FAT16 data disk.
Use `run HELLO.FEX` to print a message and `run ECHO.FEX` to echo
keyboard input until Return. `pong` still launches Paddle Rally.

## Build and add your own app

Install NASM and Python 3 on the host. From the extracted `Source` directory,
assemble your program and build a fresh FAT16 image. This example rebuilds
HELLO from its editable source and keeps the bundled ECHO sample.

```sh
nasm -f bin Apps/HELLO.asm -o HELLO.FEX
nasm -f bin Apps/ECHO.asm -o ECHO.FEX
python3 make_fat.py my-apps.img HELLO.FEX ECHO.FEX
```

Use an 8.3 ASCII filename such as `MYAPP.FEX`. Add any other files you want to
keep to the image-building command. The script creates a fresh image and
refuses to overwrite an existing output file.

1. Stop the VM in UTM.
2. In Finder, locate the imported `GlyphJet-OS-0.4.utm` package. Right-click it and
   select **Show Package Contents**.
3. Move `Data/fat16.img` to a backup folder outside the bundle. Put your new
   image in `Data` with the name `fat16.img`.
4. Start the VM. Use `ls` to check the disk and `run MYAPP.FEX` to launch your
   app, substituting its filename.

The guest mounts the data disk read-only. Installing apps currently means
staging a data disk on the host. You can update that disk without recompiling
the kernel or changing the VM's boot disk.

## FEX1 executable format

A FEX1 file is a flat 32-bit x86 binary, 9 to 4096 bytes long.

| File offset | Length | Field |
|---|---:|---|
| 0 | 4 | ASCII magic `FEX1` |
| 4 | 4 | Little-endian entry offset from the start of the file, at least 8 and less than file size |
| 8 | Variable | Machine code and optional read-only data |

The loader maps the entire file at virtual address `0x40000000` as a
read-only user page and starts execution at base plus entry offset in ring 3.
A private writable stack occupies the next 4 KiB, with initial ESP set to
`0x40002000`. Use the stack for mutable variables. The format has no
relocations, imports, or runtime. In NASM, use `bits 32` and
`org 0x40000000`, and write `dd start - $$` after the magic. An app exits
through a syscall rather than returning from its entry point.

### System calls

Use `int 0x80` with the call number in EAX. EAX carries the result and
the other general-purpose registers are preserved. Calls marked as returning
an error use `0xffffffff`.

| EAX | Call | Input | Result |
|---:|---|---|---|
| 0 | Get ticks | None | 100 Hz timer count |
| 1 | Exit | EBX is the unsigned exit code | Returns control to the shell |
| 2 | Get task ID | None | Task ID |
| 3 | Write character | EBX is one printable ASCII character, LF, or Backspace | Zero on success, error for unsupported characters |
| 4 | Read character | None | Next byte, or zero if no input is ready |

The input call is nonblocking. The console translates serial Return to
LF and Del to Backspace. The app runs in the foreground. If it stops
responding, restart the VM. A CPU exception in an app returns to the shell
and reports its vector number.

## Rebuild the OS

From `Source`, run `make` with NASM, Python 3, GNU Make, and an
`i686-elf-` GCC/binutils toolchain. On x86 Linux with 32-bit ELF support,
`make CROSS=` is also supported. `make run` boots the rebuilt images in
QEMU with VGA and PS/2 input. The bundled UTM VM uses its serial terminal.

[Write and assemble programs with NASM Workbench](../NASM-Workbench/README.md).
