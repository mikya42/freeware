# Sony Hit Bit HB-10P MSX for GlyphJet OS 0.6.8

[Download the standalone MSX VM](./Sony-HB10P-MSX-GlyphJet-0.6.8-Standalone.zip?raw=true). Unzip it, open **GlyphJet-HB10P-MSX.utm** and type `msx` at the GlyphJet prompt.
Select **ORBITAL.ROM** and press **Enter**. After the C-BIOS splash, press
**Left / Right** to pilot the ship. **F10** returns to the cartridge
browser. Use Fn–F10 if your Mac's function row controls media.

To play a cartridge from USB, put its `.ROM` file at the root of a FAT16
USB drive and connect the drive through UTM. Use short DOS 8.3 filenames.
In the cartridge browser, press **U** to switch to USB, then select the
file. **Enter** plays directly, and **I** installs a copy to the writable
data disk. Press **R** to refresh.

The emulator models the PAL Sony HB-10P and supports plain 8, 16, 32,
and 48 KiB MSX1 cartridge images. A 48 KiB cartridge needs its header at
offset 16 KiB. This edition includes C-BIOS. A 32 KiB Sony BIOS dump can
be supplied as `HB10P.ROM`. MegaROM mappers, disks, tapes, MSX2, and
expansion hardware are outside this build's compatibility. PSG playback
uses a single PC-speaker tone. QEMU verified the original demo and virtual
USB. Physical USB passthrough on macOS has yet to be verified.

`HB10P.FEX` and NASM Workbench source are included. The FEX launcher
requires the HB-10P-capable GlyphJet kernel included in this standalone
VM and in the [full GlyphJet release](https://github.com/mikya42/freeware/tree/main/GlyphJet-OS-0.6.8).
The full release ZIP includes the kernel source.

![Orbital Courier running in the MSX emulator](orbital-courier.png)
