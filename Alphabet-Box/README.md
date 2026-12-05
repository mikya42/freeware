# Alphabet Box 0.2 for GlyphJet OS

[Download Alphabet Box 0.2](./Alphabet-Box-GlyphJet-OS.zip?raw=true)

The screenshots below were captured before the GlyphJet OS rename.

![Alphabet Box showing falling letters in the original GlyphJet OS build](./screenshot.png)

Catch the letters of a random mystery word. Each correct catch fills
one matching blank, so a repeated letter takes more than one catch.
Wrong letters and letters you already finished are harmless. Red,
round **O** bombs freeze the falling letters and knock the catcher over.
The game displays **You Were Killed By A Red O Bomb**. A yellow **O** is a letter.

| Key | Action |
| --- | --- |
| Left / Right or A / D | Move the catcher |
| Enter | Start or play another round |
| Q | Quit to GlyphJet OS |

Use a terminal at least 44 columns by 23 rows.

## Install from USB

If Alphabet Box is already installed, rename the new file to `ALPHA02.FEX`
on the USB drive before installing. Select that file and launch it with
`run ALPHA02.FEX`. GlyphJet OS 0.6.8 already includes Alphabet Box 0.2.

1. Unzip this archive and copy `ALPHABET.FEX` to a compatible FAT16 USB drive.
2. Attach the drive to the running GlyphJet OS 0.6.6 VM through UTM's USB menu.
3. At `glyph>`, type `files` and press **U** for USB.
4. Highlight `ALPHABET.FEX`, press **I**, then **Y** to install.
5. At the shell, enter `run ALPHABET.FEX`. You can also select the
   installed app in the system-disk view and press **Enter**.

## Edit in NASM Workbench

Open `ALPHABET.asm`, choose **GlyphJet OS FEX1**, and click **Assemble**.
Save the result as `ALPHABET.FEX`. The included executable is ready to use.
