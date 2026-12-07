# Ion Sortie

Ion Sortie is a Galaga-inspired arcade shooter for GlyphJet OS 0.6.8. Pilot the ship along the bottom of the screen and clear five waves of a drifting enemy fleet. Diving attackers break formation and fire red shots. You start with three lives. Each hit destroys your ship, and you respawn in the center with your score and wave progress after the first two hits. A formation hit earns 10 points, and a diving attacker earns 25.

![Ion Sortie in GlyphJet OS, with a diving attacker and a shot approaching the player's ship](./screenshot.png)

## Download and play

- [Standalone game and NASM Workbench source](./Ion-Sortie-GlyphJet-OS-0.6.8.zip?raw=true). Copy `IONSORT.FEX` to a compatible FAT16 USB drive and install it from the GlyphJet file manager. Open the USB drive with **U**, select the game, then press **I** and **Y**.
- [GlyphJet OS 0.6.8 all-games UTM bundle](../GlyphJet-OS-0.6.8/GlyphJet-OS-0.6.8-All-Games-Ion-Sortie-UTM.zip?raw=true). Unzip the download, open the `.utm` bundle in UTM, and click **Play**.

At the `glyph>` prompt, enter `run IONSORT.FEX`. In the bundled VM you can also enter `files`, open **GAMES**, and launch **IONSORT.FEX** with Enter.

| Key | Action |
| --- | --- |
| Left / Right or A / D | Move |
| Space | Fire |
| Q | Quit to GlyphJet OS |
| R | Replay after victory or game over |

To rebuild, open `IONSORT.asm` in NASM Workbench, select **GlyphJet OS FEX1**, and assemble the source.
