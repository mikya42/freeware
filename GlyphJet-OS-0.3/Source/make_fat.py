"""Build an 8 MiB FAT16 volume with a sample file spanning two clusters."""
from pathlib import Path
import struct
import sys

SECTOR = 512
SECTORS = 16384
FAT_SECTORS = 64
ROOT_ENTRIES = 64
ROOT = 1 + 2 * FAT_SECTORS
DATA = ROOT + ROOT_ENTRIES * 32 // SECTOR
image = bytearray(SECTOR * SECTORS)
image[:11] = b"\xeb\x3c\x90FUNOS   "
struct.pack_into("<HBHBHHBHHHII", image, 11, SECTOR, 1, 1, 2,
                 ROOT_ENTRIES, SECTORS, 0xf8, FAT_SECTORS, 32, 16, 0, 0)
struct.pack_into("<BBBI11s8s", image, 36, 0x80, 0, 0x29, 0x46554e03,
                 b"GLYPHJET OS", b"FAT16   ")
image[510:512] = b"\x55\xaa"
for fat in (1, 1 + FAT_SECTORS):
    struct.pack_into("<HHHH", image, fat * SECTOR, 0xfff8, 0xffff, 3, 0xffff)
message = (b"Welcome to GlyphJet OS 0.3.\r\n"
           b"This file was read from the FAT16 data disk by the ATA driver.\r\n"
           b"Use ls to see the directory and cat README.TXT to read it again.\r\n"
           b"\r\n" + b"FAT16 stores file data in linked clusters.\r\n" * 10
           + b"End of the sample file.\r\n")
assert SECTOR < len(message) <= 2 * SECTOR
root = ROOT * SECTOR
struct.pack_into("<11sB14xHI", image, root, b"README  TXT", 0x20, 2, len(message))
image[DATA * SECTOR:DATA * SECTOR + len(message)] = message
Path(sys.argv[1]).write_bytes(image)
