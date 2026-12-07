# Perihelion Rescue · Solar Duel

Duel a computer pilot around a central sun that pulls on both ships. Use the arrow keys to thrust and aim, and Space to fire. Each hit scores one point. First to 10 wins.

[Download the standalone ZIP](./Perihelion-Rescue-GlyphJet-OS-0.6.8.zip?raw=true) · [NASM source](./RESCUE.ASM)

![Solar Duel gameplay with both ships firing near the sun and the pilot ahead 1–0](./screenshot.png)

Gameplay frame captured from the game's terminal output in the test harness.

## Play on GlyphJet OS 0.6.8

Unzip the download and copy `RESCUE.FEX` to the root of the GlyphJet FAT16 data disk. At the `glyph>` prompt, enter `run RESCUE.FEX`. If using a FAT16 USB drive, select the file in the file manager's USB view and press **I**, then **Y**, to install it.

| Key | Action |
| --- | --- |
| Arrow keys | Thrust and set your firing direction |
| Space | Fire in the last thrust direction |
| R | Restart |
| Q | Quit |

Your ship is **P** and the computer is **C**. The sun absorbs shots. A sun collision resets the ships without awarding a point.

## Build in NASM Workbench

Copy `RESCUE.ASM` to the root of the data disk. Enter `run ASM.FEX`, select `RESCUE.ASM`, then enter `run @output`. The flight update was informed by the supplied reconstruction of the PDP-1 Spacewar 2b listing.
