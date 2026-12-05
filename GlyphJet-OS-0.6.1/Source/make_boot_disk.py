"""Combine the GlyphJet OS boot image and fallback FAT16 volume in one IDE image."""
from pathlib import Path
import sys

FAT_OFFSET = 2048 * 512
output, boot_image, fat_image = map(Path, sys.argv[1:])
boot = boot_image.read_bytes()
fat = fat_image.read_bytes()
# The floppy image is padded. Sectors 0 through 32 contain the bootloader
# and kernel, and the rest must be empty before overlaying the fallback.
if len(boot) < FAT_OFFSET or any(boot[FAT_OFFSET:]):
    raise SystemExit("Unexpected data beyond the boot area")
with output.open("xb") as disk:
    disk.write(boot[:FAT_OFFSET])
    disk.write(fat)
    disk.truncate(16 * 1024 * 1024)
