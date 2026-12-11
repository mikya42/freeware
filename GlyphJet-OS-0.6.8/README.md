# GlyphJet OS 0.6.8

## Latest UTM release with MSX, code editor, and Stackline audio

[Download the full GlyphJet OS 0.6.8 UTM bundle](./GlyphJet-OS-0.6.8-Stackline-Audio-UTM.zip?raw=true) · [Gallery](./Gallery.md) · [Wiki](https://github.com/mikya42/freeware/wiki/GlyphJet-OS-0.6.8-Keyboard-Only)

Open the `.utm` in UTM and use the single VGA window. The bundle includes all fourteen keyboard-controlled GlyphJet games, the system utilities, the Sony HB-10P MSX cartridge emulator, and the in-guest NASM code editor. Stackline includes MIDI music and a WAV line-clear effect.

- Enter `msx` for the cartridge browser. Use **U** to switch to FAT16 USB, **Enter** to play, or **I** to install. [Standalone emulator and demo ROM](../Sony-HB10P-MSX/README.md)
- Enter `edit MYCODE.ASM` for the editor. Use **F2** to save and **Esc** to exit.
- Enter `run STACKLIN.FEX` to play the [final Stackline Tetris clone](../Stackline/README.md).

![Orbital Courier running in the Sony HB-10P emulator](../Sony-HB10P-MSX/orbital-courier.png)

![NASM source open in the GlyphJet code editor](screenshots/code-editor.png)

![Stackline in the updated UTM bundle](../Stackline/stackline-final.png)

## Keyboard-only UTM bundle

[Download the keyboard-only UTM bundle](./GlyphJet-OS-0.6.8-Stackline-Keyboard-Only-UTM.zip?raw=true) · [Wiki](https://github.com/mikya42/freeware/wiki/GlyphJet-OS-0.6.8-Keyboard-Only)

This UTM bundle contains 14 games and five utilities. Open
`GlyphJet-OS-0.6.8-Keyboard-Only.utm` in UTM and click **Play**.
At the `glyph>` prompt, enter `files`, open **GAMES**, and select a game.
You can also enter its launch command below.

Stackline uses **Left/Right** to move, **W** to rotate, **Down** to lower
the piece, and **Space** to hard-drop. **Up Arrow has no effect during
Stackline gameplay** and still works in menus. Press **Tab** in a game
for save, load, and audio options.

![Stackline running in the keyboard-only VM](screenshots/stackline-keyboard-only.png)

| Game | Launch command |
| --- | --- |
| Signal Sprint | `run SIGSPRNT.FEX` |
| Beacon Bend | `run BEACBEND.FEX` |
| Spore Switch | `run SPORESW.FEX` |
| Jewel Relay | `run JWLRELAY.FEX` |
| Perihelion Rescue | `run RESCUE.FEX` |
| Ion Sortie | `run IONSORT.FEX` |
| Stackline | `run STACKLIN.FEX` |
| Duck Skies | `run DUCKSKY.FEX` |
| War Bets | `run WARBETS.FEX` |
| Steal A Car 0.4.1 | `run STEALCAR.FEX` |
| Alphabet Box 0.2 | `run ALPHABET.FEX` |
| Nebula Guard | `run NEBULA.FEX` |
| Paddle Rally | `run PONG.FEX` |
| Z Warp Dungeon | `run ZDUNGEON.FEX` |

Utilities include the file manager and USB installer, assembler, text viewer, Hello demo, and keyboard echo demo.

## Joystick Labels UTM bundle (earlier build)

[Download the Joystick Labels UTM bundle](./GlyphJet-OS-0.6.8-Joystick-Labels-UTM.zip?raw=true). This edition includes 14 games, per-game save states, and a Mac Gamepad Mapper. The Controls screen has separate **Action**, **Keyboard**, and **Joystick** columns.

1. Unzip the archive and open `GlyphJet-OS-0.6.8-Joystick-Labels.utm` in UTM.
2. Stop any older mapper, then run the bundled `Mac-Gamepad-Mapper/Start-Mapper.command`. Approve Accessibility for Terminal if prompted.
3. Focus the VM, open a game's **Controls** screen, select the **Joystick** cell for an action, and press **Enter**. Press the controller button or D-pad direction. For example, pressing left records **Left**.
4. At the `glyph>` prompt, run `keytest` to check controller input.

Controller events, independent keyboard bindings, and reboot persistence were verified in QEMU. The physical Mac controller path still needs testing. The ZIP includes `Action-Controls.txt` with save-preserving upgrade instructions.

## Standalone disk images

[Download GlyphJet OS 0.6.8 Standalone](./GlyphJet-OS-0.6.8-Standalone.zip?raw=true)

Unzip the archive and attach `glyphjet-os-disk.img` as the first IDE disk
on a 32-bit x86 system with legacy BIOS support. Attach `fat16.img` as
the second IDE disk for writable apps and saves. The archive includes
instructions for booting with QEMU directly. Apple silicon requires x86
emulation. Physical hardware and USB boot are unverified.

## Pocket386 CompactFlash build

[Download GlyphJet OS 0.6.8 for Pocket386](./GlyphJet-OS-0.6.8-Pocket386.zip?raw=true)

This experimental 386SX build includes a single 16 MiB bootable CompactFlash image,
source code, and macOS writing instructions. Use a spare card and keep the
original DOS card out of the reader. Boot from the Pocket386's internal
CompactFlash slot.

Verified in QEMU with a 486 CPU model, 8 MiB RAM, and one IDE disk.
Booting on a physical Pocket386 remains unverified.

## All-games UTM bundle

[Download GlyphJet OS 0.6.8 with ten games and apps](./GlyphJet-OS-0.6.8-All-Games-and-Apps-Steal-A-Car-0.4.1-Save-State-UTM.zip?raw=true). Unzip it, open `GlyphJet-OS-0.6.8-Steal-A-Car-0.4.1.utm` in UTM, and click **Play**. Enter `files` and open **GAMES**, or enter `run STEALCAR.FEX` to start Steal A Car.

The bundle includes Steal A Car 0.4.1, Perihelion Rescue, Ion Sortie, Stackline, Duck Skies, War Bets, Alphabet Box 0.2, Nebula Guard, Paddle Rally, and Z Warp Dungeon with the Master Z update. The file manager, USB installer, assembler, text viewer, and demos are installed. Steal A Car supports disk-backed checkpoints with **S** to save, **L** to load, and **B** to go back.

## UTM virtual machine

[Download and unzip the Save State UTM bundle](./GlyphJet-OS-Z-Warp-Dungeon-Save-State.zip?raw=true), open `GlyphJet-OS-0.6.8-Dungeon-Save.utm` in UTM, and start the VM.
Type `alphabet` at the `glyph>` prompt to play Alphabet Box 0.2.

## War Bets

[Download the War Bets UTM bundle](./GlyphJet-OS-War-Bets-UTM.zip?raw=true)
with the game preinstalled. Open `GlyphJet-OS-0.6.8-War-Bets.utm` in UTM,
then enter `run WARBETS.FEX` at the `glyph>` prompt. The bundle also
includes the Z Warp Dungeon save-state update.

## Z Warp Dungeon save and load

[Get the standalone ZDUNGEON.FEX and see the gameplay screenshot](../Z-Warp-Dungeon/README.md).

Type `run ZDUNGEON.FEX` at the shell. During play press **P** to save
your current progress and **L** to load your latest save. After quitting
or restarting the VM, start the game again and press **L**. The save
includes the room, position, enemies and boss health, bank balance,
health, armor, and pickups. Saving again replaces the active checkpoint.

Saves live on the bundled writable IDE data disk, `Data/fat16.img`. Keep
that disk image with the VM. The bundled boot disk's fallback volume
and older GlyphJet builds cannot save this checkpoint format. To back
up your save, stop the VM and copy its data disk image.

### Screenshots

![Z Warp Dungeon after saving, with the armor meter and save confirmation](screenshots/z-warp-state-saved.png)

![Z Warp Dungeon after restoring the checkpoint](screenshots/z-warp-state-loaded.png)

## Z Warp Dungeon armor update

At `glyph>`, enter `run ZDUNGEON.FEX`. The dungeon now has a 100% health
meter, nearby-only shots from regular zombies, and random T first-aid kits
and A armor pickups per room. Unprotected acid hits cost five health points. At 25% armor or above, a regular zombie shot costs four health points and consumes ten armor points. A T kit restores five health points.
Press Space to fire a visible yellow beam in the direction you last moved.

## Nebula Guard

[Download NEBULA.FEX](./NEBULA.FEX?raw=true) or launch the bundled copy with `run NEBULA.FEX`. Use Left and Right to move, Space to fire, and Q to quit.

![Nebula Guard running in GlyphJet OS, with a UFO above the alien formation](screenshots/nebula-guard.png)

## Included games and apps

Enter `files` and open `GAMES/`, or launch directly from the shell.

| Command | Program |
|---|---|
| `run IONSORT.FEX` | Ion Sortie |
| `run WARBETS.FEX` | War Bets |
| `run DUCKSKY.FEX` | Duck Skies |
| `run STEALCAR.FEX` | Steal A Car |
| `alphabet` | Alphabet Box 0.2 |
| `run ZDUNGEON.FEX` | Z Warp Dungeon |
| `run NEBULA.FEX` | Nebula Guard |
| `run STACKLIN.FEX` | Stackline |
| `run PONG.FEX` | Paddle Rally |
| `files` | File manager and USB app installer |
| `run ASM.FEX` | GlyphJet OS assembler |
| `run VIEW.FEX` | Text viewer |
| `run HELLO.FEX` | Hello demo |
| `run ECHO.FEX` | Keyboard echo demo |

The all-games UTM bundle includes every program in this table. See the
[games and apps catalog](../GAMES-AND-APPS.md#glyphjet-os-games) for screenshots.
The assembler source and input examples are included. Use a terminal at least 48 columns by 23 rows.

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

Armor starts at 0%. Walk over A to add 10 percentage points, up to 100%.
At 25% armor or higher, a regular zombie shot takes 4 instead of 5
health points and uses 10 armor points. Boss and contact damage bypass armor.
Walk over T to restore 5 health points, up to 100%. Health and armor
carry through portals. Respawning resets health to 100% and armor to 0%.

## Steal A Car 0.4.1

[Download the Steal A Car UTM bundle](./GlyphJet-OS-0.6.8-All-Games-and-Apps-Steal-A-Car-0.4.1-Save-State-UTM.zip?raw=true) and enter `run STEALCAR.FEX`. Visit the [game page](../Steal-A-Car/README.md) for the standalone executable, source, controls, and gameplay screenshot.
