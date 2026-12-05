# NASM Workbench

Edit assembly source and assemble it into a GlyphJet OS FEX1 app or a raw binary.
The editor includes a starter app, an output log, and file open and save controls.

[Download NASM Workbench](./NASM-Workbench.zip?raw=true) and unzip it.

## Start the editor

Install Python 3 with Tkinter and NASM. On a Mac with Homebrew, install NASM
with `brew install nasm`. If `python3 -m tkinter` fails, install a Python
distribution with Tkinter support. On Debian or Ubuntu, the packages are
`python3-tk` and `nasm`.

```sh
python3 workbench.py
```

If NASM is installed in a custom location, use **Choose NASM** to select
its executable. **Assemble** saves the source if it has changed, then prompts
for the output location. NASM errors and warnings appear in **Build output**.
The GlyphJet OS target checks the FEX1 header, entry offset, and size. The raw
binary target uses NASM's flat binary format.

## Run the starter program on GlyphJet OS

1. Keep **GlyphJet OS FEX1** selected and save the starter as `HELLO.asm`.
2. Click **Assemble** and save the result as `HELLO.FEX`.
3. Build a data image with the included GlyphJet OS `make_fat.py`, then follow the
   GlyphJet OS instructions to swap the data image into the stopped UTM VM.
4. Start GlyphJet OS and enter `run HELLO.FEX`.

[Download GlyphJet OS 0.4 and read the FEX1 format guide](../GlyphJet-OS-0.4/README.md)
