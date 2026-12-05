# GlyphJet OS 0.6.8

[Download and unzip the UTM bundle](./GlyphJet-OS-0.6.8-Alphabet-Box-0.2-UTM.zip?raw=true), open `GlyphJet-OS-0.6.8.utm` in UTM, and start the VM.
Type `alphabet` at the `glyph>` prompt to play Alphabet Box 0.2.

## Included games and apps

Enter `files` and open `GAMES/`, or launch directly from the shell.

| Command | Program |
|---|---|
| `alphabet` | Alphabet Box 0.2 |
| `run ZDUNGEON.FEX` | Z Warp Dungeon |
| `run NEBULA.FEX` | Nebula Guard |
| `run PONG.FEX` | Paddle Rally |
| `files` | File manager and USB app installer |
| `run ASM.FEX` | GlyphJet OS assembler |
| `run VIEW.FEX` | Text viewer |
| `run HELLO.FEX` | Hello demo |
| `run ECHO.FEX` | Keyboard echo demo |

Both new games are preinstalled. The assembler source and input examples
are still included. Use a terminal at least 48 columns by 23 rows.

## Folders and Pong

- Use **Up / Down** or **W / S** to select an entry.
- Press **Enter** to open a folder, run a `.FEX` app, or preview a text file.
- Press **B** or **Esc** to go back. Use **N / P** for pages and **Q** to quit.
- Highlight **PONG.FEX** in the root and press **Enter**. In Paddle Rally, use **W / S** to move and **Q** to quit.
- The bundled disk includes `GAMES/` and `DOCS/EXAMPLES/`. The original root-level app names remain available to shell commands.

## Attach USB storage in UTM

1. Start the VM, plug the drive into your Mac, then select it in the UTM toolbar’s **USB** menu so the VM receives it.
2. In `files`, press **U** to switch to the USB drive. The USB view refreshes on a connection change. Press **4** to retry or **U** to return to the system disk.

USB access is read-only. This version supports one directly attached
full-speed USB mass-storage device using bulk-only transport, 512-byte
logical sectors, and FAT16. It accepts a FAT16 volume at the start of the
disk or in a primary MBR partition. The VM config routes one SPICE USB
redirection channel to the second UHCI port. A UTM build with USB sharing
is required for physical passthrough. Physical USB passthrough on macOS
is unverified. QEMU tests covered live attach, browsing and reading a
file, disconnect, and reattach with an MBR-partitioned image.

[UTM USB sharing documentation](https://docs.getutm.app/guest-support/sharing/usb/)

## Install an app from USB

1. In the file manager's USB view, highlight the `.FEX` file.
2. Press **I**, then **Y** to confirm. Wait for the result.
3. Press a key to return to the list, then **U** to switch to the system disk.
   Use **N** if the installed app is on the next page. Highlight it and press
   **Enter**, or use `run NAME.FEX` at the shell.

The installer writes to the root of the separate writable GlyphJet OS IDE data
disk (`fat16.img`). Source USB files stay read-only. The destination must
be a GlyphJet OS FAT16 app disk with both FAT copies. An existing name is
preserved. The installer accepts valid FEX1 images of up to 32 KiB with
8.3 filenames. Install results persist across restarts on the bundled VM.

## Build and make a directory disk

On an x86 Linux build host, install NASM, Python 3, Make and a 32-bit
freestanding GCC/binutils toolchain. Run `make CROSS=` from `Source`, or
use `make` with the configured `i686-elf-` tools.

`make_fat.py` accepts host filenames for root files and
`DESTINATION=HOST_FILE` for nested FAT paths. It creates directories
automatically and uses FAT 8.3 names. For example:

```sh
python3 make_fat.py demo.img GAMES/PONG.FEX=build/PONG.FEX DOCS/INPUT.ASM=Apps/INPUT.ASM
```

The source includes the directory iterator, the UHCI disk driver,
and the file manager. For the included self-hosting assembler, see
`Assembler.md`.
