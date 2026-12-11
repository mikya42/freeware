# Stackline — Tetris Clone for GlyphJet OS 0.6.8

**Final release.** Stackline is a keyboard-controlled Tetris clone with a
10×20 board, seven falling pieces, a next-piece preview, and ten speed
levels. The supplied MIDI arrangement loops during gameplay, and the WAV
effect plays once when a move clears one or more rows. The audio is
handled by the updated GlyphJet kernel.

![Stackline final release during gameplay](stackline-final.png)

- [Final standalone Stackline download](./Stackline-Tetris-Clone-Final-GlyphJet-0.6.8.zip?raw=true)
- [STACKLIN.FEX](./STACKLIN.FEX?raw=true) · [NASM Workbench source](./STACKLIN.asm)
- [Full GlyphJet UTM bundle with audio support](../GlyphJet-OS-0.6.8/GlyphJet-OS-0.6.8-Stackline-Audio-UTM.zip?raw=true)
- [Wiki guide](https://github.com/mikya42/freeware/wiki/Stackline-for-GlyphJet-OS)

Copy the FEX to a FAT16 USB drive. In GlyphJet, open `files`, press **U**,
select the FEX, and press **I** then **Y**. Launch with `run STACKLIN.FEX`.
For music and the line-clear effect, use the matching GlyphJet release
linked above. The standalone ZIP includes the original audio files and
asset generator so the soundtrack can be rebuilt with the kernel.

| Key | Action |
| --- | --- |
| Left / Right | Move |
| W | Rotate |
| Down | Soft drop |
| Space | Hard drop |
| P | Pause or resume |
| Tab | Save, load, or configure audio |
| R | Restart |
| Q | Quit |

Open `STACKLIN.asm` in NASM Workbench with the **GlyphJet OS FEX1** target
to rebuild the game. The historical standalone download remains
[available here](./Stackline-GlyphJet-OS-0.6.8.zip?raw=true).
