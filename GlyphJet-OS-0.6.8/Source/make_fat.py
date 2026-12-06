"""Build an 8 MiB FAT16 volume with files and nested directories."""
from pathlib import Path
import re
import struct
import sys

SECTOR = 512
SECTORS = 16384
FAT_SECTORS = 64
RESERVED = 3
ROOT_ENTRIES = 64
ROOT = RESERVED + 2 * FAT_SECTORS
DATA = ROOT + ROOT_ENTRIES * 32 // SECTOR
if len(sys.argv) < 2:
    raise SystemExit("Usage: python3 make_fat.py NEW-IMAGE.img [FILE | DEST/PATH=FILE ...]")

image = bytearray(SECTOR * SECTORS)
image[:11] = b"\xeb\x3c\x90FUNOS   "
struct.pack_into("<HBHBHHBHHHII", image, 11, SECTOR, 1, RESERVED, 2,
                 ROOT_ENTRIES, SECTORS, 0xf8, FAT_SECTORS, 32, 16, 0, 0)
struct.pack_into("<BBBI11s8s", image, 36, 0x80, 0, 0x29, 0x46554e03,
                 b"GLYPHJET OS", b"FAT16   ")
image[62:66] = b"ZDS1"
image[510:512] = b"\x55\xaa"
message = (b"Welcome to GlyphJet OS 0.6.6.\r\n"
           b"This file was read from the FAT16 data disk.\r\n"
           b"Type files to open the file manager or run NEBULA.FEX to play Nebula Guard.\r\n"
           b"\r\n" + b"FAT16 stores file data in linked clusters.\r\n" * 10
           + b"End of the sample file.\r\n")
def short_name(name):
    match = re.fullmatch(r"([A-Za-z0-9_-]{1,8})(?:\.([A-Za-z0-9_-]{1,3}))?", name)
    if not match:
        raise SystemExit(f"Expected an 8.3 ASCII name: {name}")
    stem, ext = match.groups()
    return f"{stem.upper():8}{(ext or '').upper():3}".encode("ascii")


root = {short_name("README.TXT"): message}
for argument in sys.argv[2:]:
    destination, separator, host = argument.partition("=")
    source = Path(host if separator else destination)
    parts = destination.split("/") if separator else [source.name]
    folder = root
    for component in parts[:-1]:
        folder_name = short_name(component)
        folder = folder.setdefault(folder_name, {})
        if not isinstance(folder, dict):
            raise SystemExit(f"File conflicts with directory: {component}")
    name = short_name(parts[-1])
    if name in folder:
        raise SystemExit(f"Duplicate FAT path: {destination}")
    folder[name] = source.read_bytes()

if len(root) > ROOT_ENTRIES:
    raise SystemExit("Too many root directory entries")
for fat in (RESERVED, RESERVED + FAT_SECTORS):
    struct.pack_into("<HH", image, fat * SECTOR, 0xfff8, 0xffff)
next_cluster = 2


def allocate(size):
    global next_cluster
    count = (size + SECTOR - 1) // SECTOR
    if not count:
        return 0
    first = next_cluster
    next_cluster += count
    if next_cluster > SECTORS - DATA + 2:
        raise SystemExit("Files exceed the FAT16 image capacity")
    for cluster in range(first, next_cluster):
        link = 0xffff if cluster + 1 == next_cluster else cluster + 1
        for fat in (RESERVED, RESERVED + FAT_SECTORS):
            struct.pack_into("<H", image, fat * SECTOR + cluster * 2, link)
    return first


def address(cluster):
    return (DATA + cluster - 2) * SECTOR


def write_entry(at, name, attr, cluster, size=0):
    struct.pack_into("<11sB14xHI", image, at, name, attr, cluster, size)


def write_directory(folder, current=0, parent=0):
    cursor = ROOT * SECTOR if not current else address(current)
    if current:
        write_entry(cursor, b".          ", 0x10, current)
        write_entry(cursor + 32, b"..         ", 0x10, parent)
        cursor += 64
    for name, data in folder.items():
        if isinstance(data, dict):
            child = allocate((len(data) + 2) * 32)
            write_entry(cursor, name, 0x10, child)
            write_directory(data, child, current)
        else:
            cluster = allocate(len(data))
            if cluster:
                start = address(cluster)
                image[start:start + len(data)] = data
            write_entry(cursor, name, 0x20, cluster, len(data))
        cursor += 32


write_directory(root)
with Path(sys.argv[1]).open("xb") as output:
    output.write(image)
