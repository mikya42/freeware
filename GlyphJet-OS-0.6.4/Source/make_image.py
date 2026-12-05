from pathlib import Path
import sys

output, boot_path, kernel_path = map(Path, sys.argv[1:])
boot = boot_path.read_bytes()
kernel = kernel_path.read_bytes()
if len(boot) != 512 or boot[-2:] != b"\x55\xaa":
    raise SystemExit("Expected a signed 512-byte boot sector")
if not 0 < len(kernel) <= 32 * 512:
    raise SystemExit("Kernel must fit in the bootloader's 32-sector read")
output.write_bytes((boot + kernel).ljust(1440 * 1024, b"\0"))
