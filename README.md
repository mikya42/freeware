# Michael Mangine’s Freeware

[Download the entire repository as a ZIP](https://github.com/mikya42/freeware/archive/refs/heads/main.zip) · [Browse all downloads](./DOWNLOADS.md) · [Games and apps with screenshots](./GAMES-AND-APPS.md) · [Wiki catalog](https://github.com/mikya42/freeware/wiki/Games-and-Apps)

The download index includes Mac apps, Windows 95 utilities, GlyphJet OS builds for UTM and Pocket386, PanelScript games, and individual project files.

## Mac M1 mappers and launchers

[Browse Mac M1 downloads, setup instructions, icons, and screenshots](./Mac-M1-Gaming-Tools/README.md).

## Windows 95 BMP Viewer

Freeware BMP image viewer created by Michael Mangine, 2026.

[Download the Windows 95 BMP Viewer ISO](./BMP-Viewer-Windows95.iso?raw=true)

Mount the ISO in Pi486 or another Windows 95 virtual machine and run `BMPVIEW.EXE` from the virtual CD-ROM. Use **File → Open** to open a BMP. The **View** menu offers zoom, fit to window, and actual size. Use **Help → About BMP Viewer** to see the author credit.

The ISO includes `BMPVIEW.ICO`. Copy it to your Windows 95 drive and select it under **Properties → Shortcut → Change Icon** for your BMP Viewer shortcut.

![Windows 95 BMP Viewer displaying a forest bitmap](./screenshots/windows-95-bmp-viewer.webp)

## PanelScript Studio

PanelScript is an event-driven programming language for interactive browser apps. Its offline WYSIWYG editor keeps the visual canvas and source in sync and exports standalone HTML apps.

[Project description and download](./PanelScript/README.md)

## BIN-CUE to ISO for Mac M1

Convert one or more BIN/CUE CD-ROM data images to ISO on an Apple silicon Mac. Unzip the download, open **BIN-CUE to ISO.app**, and select the `.cue` files. Keep the matching `.bin` files beside them. Choose an output folder and click **Convert**. ISO files contain the supported data tracks. CD audio tracks are omitted.

[Download BIN-CUE to ISO for Mac](./BIN-CUE-to-ISO-for-Mac.zip?raw=true)

## Win95 MP3 Converter

Convert MP3s on an Apple silicon Mac for playback in a Windows 95-compatible player.

[Setup guide and download](./Windows-95-MP3-Converter/README.md)

## Team Card Checklist

A PanelScript app for grouping trading cards by team and checking off the cards you own. The included 1987 Topps Baseball and 1986 Fleer Basketball Stickers sets work offline.

[Project guide and download](./Team-Card-Checklist/README.md)

## Guess A Number Between One And Ten

A PanelScript game for one player against the computer or two people sharing a device. Guess the Thinker’s secret number from 1 to 10. A match scores for the Guesser, a miss scores for the Thinker, and the first to 10 points wins.

[Game guide and download](./Guess-A-Number/README.md)

## Cascade Blocks

An original PanelScript falling-block game with keyboard and on-screen controls. Fill rows to clear them and score points. The pieces fall faster every six cleared rows.

[Game guide and download](./Cascade-Blocks/README.md)

## Prism Paddle

An original PanelScript brick-breaker with three stages, three lives, and keyboard, mouse, and touch controls.

[Game guide and download](./Prism-Paddle/README.md)

## PanelDesk 1.3 App Bundle

An offline PanelScript desktop with a file manager, sandboxed app launcher, and task monitor. The bundle includes seven preinstalled projects and opens compatible new imports automatically. Programs open maximized, with a full-screen option.

[Project guide and download](./PanelDesk/README.md)


## Relay Defense

An original PanelScript arcade shooter with four drone waves and keyboard and on-screen controls.

[Game guide and download](./Relay-Defense/README.md)

## Neon Rally

An original PanelScript paddle game with a computer opponent and local two-player mode.

[Game guide and download](./Neon-Rally/README.md)

## Screenshots

- [Windows 95 BMP Viewer screenshot](./screenshots/windows-95-bmp-viewer.webp)
- [PanelDesk 1.3 screenshot](./PanelDesk/screenshot.png)
- [PanelScript Studio screenshot](./PanelScript/screenshot.png)
- [Cascade Blocks screenshot](./Cascade-Blocks/screenshot.png)
- [Guess A Number screenshot](./Guess-A-Number/screenshot.png)
- [Neon Rally screenshot](./Neon-Rally/screenshot.png)
- [Prism Paddle screenshot](./Prism-Paddle/screenshot.png)
- [Relay Defense screenshot](./Relay-Defense/screenshot.png)
- [Team Card Checklist screenshot](./Team-Card-Checklist/screenshot.png)

## GlyphJet OS 0.2 and Paddle Rally

A bootable hobby operating system for UTM with a built-in paddle game against the computer. Type `pong` in the GlyphJet OS terminal to play.

[UTM download, source, and screenshots](./GlyphJet-OS-0.2/README.md)

## GlyphJet OS 0.3

A bootable x86 hobby OS for UTM with hardware interrupts, memory allocation, ring-3 tasks, read-only FAT16 access, and Paddle Rally.

[UTM download, source, and command guide](./GlyphJet-OS-0.3/README.md)

## GlyphJet OS 0.4 and NASM Workbench

GlyphJet OS 0.4 loads standalone FEX1 apps from its FAT16 data disk. NASM Workbench is a desktop editor for writing and assembling those apps and raw binaries.

[Download GlyphJet OS 0.4 and read the FEX1 guide](./GlyphJet-OS-0.4/README.md) · [Get NASM Workbench](./NASM-Workbench/README.md)

## GlyphJet OS 0.5.3 and Nebula Guard

A color alien-wave shooter for the UTM terminal, with arrow-key controls, destructible barriers, a tighter and slower alien formation, and armed UFO flybys.

[UTM download, controls, and source](./GlyphJet-OS-0.5.3/README.md)

## GlyphJet OS 0.6.1 and the self-hosting assembler

The native two-pass assembler supports forward and local labels, additive expressions, and additional 32-bit x86 instructions. It can rebuild itself inside GlyphJet OS and produce a byte-for-byte identical second native build.

[Download the UTM bundle and follow the self-hosting walkthrough](./GlyphJet-OS-0.6.1/README.md) · [Read the wiki](https://github.com/mikya42/freeware/wiki/FUN-OS-0.6.1-and-the-Self%E2%80%90Hosting-Assembler)

## GlyphJet OS 0.6.4 File Manager

Type `files` to browse the FAT16 root. Use Up/Down or W/S to select an entry. Enter launches a FEX1 app or previews other files. The menu also offers hex previews, file details, and refresh.

[Download the UTM bundle and browse the source](./GlyphJet-OS-0.6.4/README.md) · [File manager wiki](https://github.com/mikya42/freeware/wiki/FUN-OS-0.6.4-File-Manager)

## GlyphJet OS 0.6.6 USB App Installer

The file manager browses nested FAT16 folders, launches Pong, and installs valid FEX1 apps from a compatible USB drive onto the writable GlyphJet OS app disk. Press **U** to open USB, select a `.FEX` file, then press **I** and **Y** to install. Installed apps persist across reboots.

[Download the UTM bundle and browse the source](./GlyphJet-OS-0.6.6/README.md) · [USB App Installer wiki](https://github.com/mikya42/freeware/wiki/FUN-OS-0.6.6-USB-App-Installer)

## Alphabet Box 0.2 for GlyphJet OS

Catch falling letters to complete a mystery word. If a red O bomb hits the catcher, the letters freeze, the catcher falls over, and the game shows the cause of death. Version 0.2 is included in GlyphJet OS 0.6.8 and is available as a separate FEX1 download.

[Download, screenshot, and NASM Workbench source](./Alphabet-Box/README.md) · [Alphabet Box wiki](https://github.com/mikya42/freeware/wiki/Alphabet-Box)

## GlyphJet OS Wi-Fi Game Installer for Mac

Send MicroPython games from an Apple silicon Mac to the XiaoMiao ESP32 handheld. Includes the handheld update, a Mac file picker, and the sample game Star Dash.

[Download, installation guide, and screenshots](./GlyphJet-OS-WiFi-Game-Installer/README.md) · [Wiki](https://github.com/mikya42/freeware/wiki/FUN-OS-Wi-Fi-Game-Installer)

## GlyphJet OS 0.6.8

GlyphJet OS is the new name for this repository’s hobby operating system. Version 0.6.8 includes Alphabet Box 0.2, Z Warp Dungeon with persistent Save State and Load State, Nebula Guard, Paddle Rally, the assembler, and the USB app installer.

[Download the latest UTM bundle with all 14 games, Sony HB-10P MSX, the code editor, and Stackline audio](./GlyphJet-OS-0.6.8/GlyphJet-OS-0.6.8-Stackline-Audio-UTM.zip?raw=true) · [Screenshot gallery](./GlyphJet-OS-0.6.8/Gallery.md) · [Standalone MSX emulator](./Sony-HB10P-MSX/README.md) · [Final Stackline Tetris clone](./Stackline/README.md)

[Download the keyboard-only UTM bundle with all 14 games](./GlyphJet-OS-0.6.8/GlyphJet-OS-0.6.8-Stackline-Keyboard-Only-UTM.zip?raw=true) · [Game list and setup](./GlyphJet-OS-0.6.8/README.md#keyboard-only-utm-bundle) · [Wiki](https://github.com/mikya42/freeware/wiki/GlyphJet-OS-0.6.8-Keyboard-Only)

[Download the current GlyphJet OS VM and source](./GlyphJet-OS-0.6.8/README.md)

[Download the all-games UTM bundle with Duck Skies](./GlyphJet-OS-0.6.8/GlyphJet-OS-0.6.8-All-Games-Duck-Skies-UTM.zip?raw=true)

[Download the updated all-games UTM bundle with Stackline](./GlyphJet-OS-0.6.8/GlyphJet-OS-0.6.8-All-Games-Stackline-UTM.zip?raw=true)

[Download GlyphJet OS 0.6.8 with ten games, apps, and Steal A Car save states](./GlyphJet-OS-0.6.8/GlyphJet-OS-0.6.8-All-Games-and-Apps-Steal-A-Car-0.4.1-Save-State-UTM.zip?raw=true)

### Perihelion Rescue · Solar Duel

Duel a computer pilot around a central sun that pulls on both ships. Use the arrow keys to thrust and aim, and Space to fire. Each hit scores one point. First to 10 wins. [Standalone game, source, and screenshot](./Perihelion-Rescue/README.md)

### Ion Sortie

Clear five waves of drifting and diving enemies, dodge red shots, and survive with three lives. [Standalone game, source, and screenshot](./Ion-Sortie/README.md) · [Wiki](https://github.com/mikya42/freeware/wiki/Ion-Sortie-for-GlyphJet-OS)

### Stackline

Clear rows on a 10×20 board and advance through ten speed levels. [Standalone game, source, and screenshot](./Stackline/README.md) · [Wiki](https://github.com/mikya42/freeware/wiki/Stackline-for-GlyphJet-OS)

### Duck Skies

Move the `O` and shoot the flying `D` ducks through five levels. [Standalone game, NASM source, and screenshot](./Duck-Skies/README.md).

### War Bets

Pick the red or pink army, place a $100 fictional bet, and watch the
letter armies clash. [Download and play War Bets](./War-Bets/README.md).

### Z Warp Dungeon

Master Z’s arena spawns random first-aid kits and armor. If he kills you, he returns to 1,000 HP when you respawn. [Download the updated UTM bundle](./Z-Warp-Dungeon/Z-Warp-Dungeon-Master-Z-UTM.zip?raw=true) · [Standalone game and screenshot](./Z-Warp-Dungeon/README.md).

### Steal A Car 0.4.1

Evade police and gangs, sell cars for $100 at the Chop Shop, and face the Godfather at $1,000,000. Press **S** to save, **L** to load, and **B** to go back. [Download, controls, and screenshot](./Steal-A-Car/README.md) · [Wiki](https://github.com/mikya42/freeware/wiki/Steal-A-Car-for-GlyphJet-OS)
