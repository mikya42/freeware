# Nebula Guard for GlyphJet OS

Nebula Guard is an original alien-wave shooter written in NASM assembly.
Defend the bottom of the screen, dodge the incoming bolts, and clear
three waves. You start with three hull points.

The alien formation moves one column every half second and packs its
ranks closer together. Hide under the green `#` barriers. Shots from
either side knock out individual barrier segments, and all barriers
rebuild at the start of each wave. A pink `U` flies past at irregular
intervals and fires pink `!` bolts as it passes near your ship. Hit the
UFO for five points.

## Install and play in UTM

1. Stop your existing GlyphJet OS VM and [download and unzip the UTM bundle](./Nebula-Guard-GlyphJet-OS-0.5.3-UTM.zip?raw=true).
2. Double-click `GlyphJet-OS-0.5.3.utm` and click **Play**. The game is already on
   the included FAT16 disk.
3. At the `glyph>` prompt, type `run NEBULA.FEX` and press **Return**.

Use **Left Arrow** and **Right Arrow** to move, **Space** to fire, and **Q** to return to the shell.
Keep the terminal at least 40 columns by 19 rows. Exit code 0 means you quit,
1 means your ship was lost, and 2 means you cleared all three waves.

The color display uses ANSI indexed colors in the VM's serial terminal. The
game draws with a selection from the 256-color palette. Its color and cursor
calls require GlyphJet OS 0.5. Previous GlyphJet OS versions lack these calls.

## Edit the game in NASM Workbench

Open `NASM/NEBULA.asm` in NASM Workbench, select **GlyphJet OS FEX1**, and click
**Assemble**. Save your output under an 8.3 filename such as `NEBULA.FEX`.

To place a modified build on the VM, use the included Python 3 tool. From
the extracted package folder, run the following with the path to your
compiled program. In a source checkout, assemble it first:

```sh
nasm -f bin NASM/NEBULA.asm -o NASM/NEBULA.FEX
python3 Source/make_fat.py new-apps.img NASM/NEBULA.FEX
```

With UTM stopped, use Finder's **Show Package Contents** on the imported
`GlyphJet-OS-0.5.3.utm`. Back up `Data/fat16.img` outside the package. Copy
`new-apps.img` into `Data` and name it `fat16.img`. Start the VM and run
`run NEBULA.FEX`. The image builder creates a new FAT16 disk and includes
only the named files plus its sample README.

## GlyphJet OS console ABI additions

The game uses the existing FEX1 ring-3 format and `int 0x80` ABI. EAX
selects the call and holds its result. Other general registers are preserved.

| EAX | Operation | Arguments |
|---:|---|---|
| 5 | Set cursor position | EBX is the 1-based column (1–80), ECX the 1-based row (1–25) |
| 6 | Set indexed foreground color | EBX is an ANSI color index (0–255) |
| 7 | Clear console and hide terminal cursor | None |

These calls return zero on success or `0xffffffff` for an invalid argument.
GlyphJet OS restores terminal colors and the cursor after exit or a program fault.
`Source` contains the kernel files and Makefile for rebuilding GlyphJet OS with
NASM, Python 3, and the `i686-elf-` GCC/binutils toolchain (`make CROSS=`
on x86 Linux with 32-bit GCC/binutils support).

## GlyphJet OS 0.5.1 disk detection fix

GlyphJet OS checks both IDE channels for the separate FAT16 disk. If neither
channel has a readable data disk, it uses the FAT16 volume bundled on the
boot disk. A readable separate app disk takes priority when installed.

After rebuilding with `make`, use
`python3 make_boot_disk.py glyphjet-os-disk.img glyphjet-os.img fat16.img` from
`Source` to create a fresh IDE boot disk with the fallback volume.
