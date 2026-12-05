"""Build an 8 MiB FAT16 volume with root-level files."""
from pathlib import Path
import re
import struct
import sys

SECTOR = 512
SECTORS = 16384
FAT_SECTORS = 64
ROOT_ENTRIES = 64
ROOT = 1 + 2 * FAT_SECTORS
DATA = ROOT + ROOT_ENTRIES * 32 // SECTOR
if len(sys.argv) < 2:
    raise SystemExit("Usage: python3 make_fat.py NEW-IMAGE.img [FILE ...]")

image = bytearray(SECTOR * SECTORS)
image[:11] = b"\xeb\x3c\x90FUNOS   "
struct.pack_into("<HBHBHHBHHHII", image, 11, SECTOR, 1, 1, 2,
                 ROOT_ENTRIES, SECTORS, 0xf8, FAT_SECTORS, 32, 16, 0, 0)
struct.pack_into("<BBBI11s8s", image, 36, 0x80, 0, 0x29, 0x46554e03,
                 b"GLYPHJET OS", b"FAT16   ")
image[510:512] = b"\x55\xaa"
message = (b"Welcome to GlyphJet OS 0.4.\r\n"
           b"This file was read from the FAT16 data disk by the ATA driver.\r\n"
           b"Use ls to list files and run HELLO.FEX to launch the sample app.\r\n"
           b"\r\n" + b"FAT16 stores file data in linked clusters.\r\n" * 10
           + b"End of the sample file.\r\n")
entries = [(b"README  TXT", message)]
names = {entries[0][0]}
for source in map(Path, sys.argv[2:]):
    match = re.fullmatch(r"([A-Za-z0-9_-]{1,8})\.([A-Za-z0-9_-]{1,3})", source.name)
    if not match:
        raise SystemExit(f"Expected an 8.3 ASCII filename: {source.name}")
    stem, ext = match.groups()
    name = f"{stem.upper():8}{ext.upper():3}".encode("ascii")
    if name in names:
        raise SystemExit(f"Duplicate filename: {source.name}")
    names.add(name)
    entries.append((name, source.read_bytes()))

if len(entries) > ROOT_ENTRIES:
    raise SystemExit("Too many root directory entries")
for fat in (1, 1 + FAT_SECTORS):
    struct.pack_into("<HH", image, fat * SECTOR, 0xfff8, 0xffff)
next_cluster = 2
for index, (name, data) in enumerate(entries):
    clusters = (len(data) + SECTOR - 1) // SECTOR
    first = next_cluster if clusters else 0
    next_cluster += clusters
    if next_cluster > SECTORS - DATA + 2:
        raise SystemExit("Files exceed the FAT16 image capacity")
    for cluster in range(first, next_cluster if clusters else 0):
        link = cluster + 1 if cluster + 1 < next_cluster else 0xffff
        for fat in (1, 1 + FAT_SECTORS):
            struct.pack_into("<H", image, fat * SECTOR + cluster * 2, link)
    if clusters:
        offset = (DATA + first - 2) * SECTOR
        image[offset:offset + len(data)] = data
    directory = ROOT * SECTOR + index * 32
    struct.pack_into("<11sB14xHI", image, directory, name, 0x20, first, len(data))

# Make replacement images explicitly so an existing VM disk is never overwritten.
with Path(sys.argv[1]).open("xb") as output:
    output.write(image)
