# Duck Skies for GlyphJet OS 0.6.8

Move the `O` and shoot the randomly flying `D` ducks. The five levels require 3, 4, 5, 6, and 7 hits, with faster ducks on later levels.

![Duck Skies in GlyphJet OS with three ducks and a shot in flight](./screenshot.png)

*Gameplay captured from the GlyphJet OS serial console in QEMU.*

## Download

- [Standalone ZIP with the FEX1 game and NASM Workbench source](./Duck-Skies-GlyphJet-OS-0.6.8.zip?raw=true)
- [DUCKSKY.FEX](./DUCKSKY.FEX?raw=true)
- [All-games UTM bundle](../GlyphJet-OS-0.6.8/GlyphJet-OS-0.6.8-All-Games-Duck-Skies-UTM.zip?raw=true)

Install `DUCKSKY.FEX` from a compatible FAT16 USB drive using the GlyphJet OS file manager, then enter `run DUCKSKY.FEX` at the `glyph>` prompt. The all-games UTM bundle includes the installed game under `GAMES/`.

Move with **Left/Right** or **A/D**, shoot with **Space**, and quit with **Q**. Press **R** after clearing all five levels to play again.

To rebuild, open [DUCKSKY.asm](./DUCKSKY.asm) in NASM Workbench, select **GlyphJet OS FEX1**, and assemble to `DUCKSKY.FEX`.
