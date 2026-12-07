# Stackline for GlyphJet OS 0.6.8

Clear horizontal rows on a 10×20 board with seven colored pieces, a next-block preview, and ten speed levels.

![Stackline gameplay with three landed blocks and a next-block preview](./screenshot.png)

## Download

- [Standalone ZIP with the game and NASM Workbench source](./Stackline-GlyphJet-OS-0.6.8.zip?raw=true)
- [STACKLIN.FEX](./STACKLIN.FEX?raw=true) · [NASM source](./STACKLIN.asm)
- [All-games UTM bundle with Stackline preinstalled](../GlyphJet-OS-0.6.8/GlyphJet-OS-0.6.8-All-Games-Stackline-UTM.zip?raw=true)
- [Wiki guide](https://github.com/mikya42/freeware/wiki/Stackline-for-GlyphJet-OS)

For the standalone version, copy `STACKLIN.FEX` to compatible FAT16 USB storage. In GlyphJet OS, type `files`, use **U** to open USB, select the game, and press **I** then **Y** to install. Launch with `run STACKLIN.FEX` or through the file manager.

| Key | Action |
| --- | --- |
| Left / Right or A / D | Move |
| Up or W | Rotate |
| Down or S | Soft drop |
| Space | Hard drop |
| P | Pause or resume |
| R | Restart |
| Q | Quit |

To rebuild, open `STACKLIN.asm` in NASM Workbench, select **GlyphJet OS FEX1**, and assemble to `STACKLIN.FEX`.
