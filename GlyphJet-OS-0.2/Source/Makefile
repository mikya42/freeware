CROSS ?= i686-elf-
NASM ?= nasm
QEMU ?= qemu-system-i386
CFLAGS = -m32 -march=i686 -std=c11 -Os -g -Wall -Wextra -Werror \
         -ffreestanding -fno-builtin -fno-pie -fno-pic -fno-stack-protector \
         -fno-asynchronous-unwind-tables -fno-unwind-tables
BOOT_OPTIONS = -boot a -drive file=glyphjet-os.img,format=raw,if=floppy,readonly=on

.PHONY: all run debug clean
all: glyphjet-os.img

build:
	mkdir -p $@

build/boot.bin: boot.asm | build
	$(NASM) -f bin $< -o $@

build/entry.o: entry.asm | build
	$(NASM) -f elf32 -g -F dwarf $< -o $@

build/kernel.o: kernel.c | build
	$(CROSS)gcc $(CFLAGS) -c $< -o $@

build/kernel.elf: build/entry.o build/kernel.o linker.ld
	$(CROSS)ld -m elf_i386 -nostdlib -T linker.ld -o $@ build/entry.o build/kernel.o

build/kernel.bin: build/kernel.elf
	$(CROSS)objcopy -O binary $< $@

glyphjet-os.img: build/boot.bin build/kernel.bin make_image.py
	python3 make_image.py $@ build/boot.bin build/kernel.bin

run: glyphjet-os.img
	$(QEMU) $(BOOT_OPTIONS)

debug: glyphjet-os.img
	$(QEMU) $(BOOT_OPTIONS) -S -gdb tcp:127.0.0.1:1234

clean:
	rm -rf build glyphjet-os.img
