CROSS ?= i686-elf-
NASM ?= nasm
QEMU ?= qemu-system-i386
CFLAGS = -m32 -march=i686 -std=c11 -Os -g -Wall -Wextra -Werror \
         -ffreestanding -fno-builtin -fno-pie -fno-pic -fno-stack-protector \
         -mpreferred-stack-boundary=2 -mincoming-stack-boundary=2 -fno-asynchronous-unwind-tables -fno-unwind-tables
BOOT_OPTIONS = -drive file=fat16.img,format=raw,if=ide,index=1 -boot a -drive file=glyphjet-os.img,format=raw,if=floppy,readonly=on

.PHONY: all run debug clean
all: glyphjet-os.img fat16.img

build:
	mkdir -p $@

build/boot.bin: boot.asm | build
	$(NASM) -f bin $< -o $@

build/entry.o: entry.asm | build
	$(NASM) -f elf32 -g -F dwarf $< -o $@

build/kernel.o: kernel.c platform.h storage.h ahci.h usb.h install.h checkpoint.h | build
	$(CROSS)gcc $(CFLAGS) -c $< -o $@

build/kernel.elf: build/entry.o build/kernel.o linker.ld
	$(CROSS)ld -m elf_i386 -nostdlib -T linker.ld -o $@ build/entry.o build/kernel.o

build/kernel.bin: build/kernel.elf
	$(CROSS)objcopy -O binary $< $@

glyphjet-os.img: build/boot.bin build/kernel.bin make_image.py
	python3 make_image.py $@ build/boot.bin build/kernel.bin

build/ASM.ASM: Apps/Assembler.asm make_asm_source.py | build
	python3 make_asm_source.py "$(NASM)" $< $@

build/ASM.FEX: build/ASM.ASM
	$(NASM) -Werror -f bin $< -o $@

build/%.FEX: Apps/%.asm | build
	$(NASM) -f bin $< -o $@

fat16.img: build/WARBETS.FEX build/ALPHABET.FEX build/ZDUNGEON.FEX make_fat.py build/PONG.FEX build/HELLO.FEX build/ECHO.FEX build/NEBULA.FEX build/ASM.FEX build/VIEW.FEX build/FILES.FEX Apps/INPUT.ASM build/ASM.ASM
	rm -f $@.new
	python3 make_fat.py $@.new build/PONG.FEX GAMES/PONG.FEX=build/PONG.FEX GAMES/NEBULA.FEX=build/NEBULA.FEX DOCS/EXAMPLES/INPUT.ASM=Apps/INPUT.ASM build/HELLO.FEX build/ECHO.FEX build/NEBULA.FEX build/ASM.FEX build/VIEW.FEX build/FILES.FEX Apps/INPUT.ASM build/ASM.ASM build/ALPHABET.FEX build/ZDUNGEON.FEX GAMES/ALPHABET.FEX=build/ALPHABET.FEX GAMES/ZDUNGEON.FEX=build/ZDUNGEON.FEX build/WARBETS.FEX GAMES/WARBETS.FEX=build/WARBETS.FEX
	mv $@.new $@

run: glyphjet-os.img fat16.img
	$(QEMU) $(BOOT_OPTIONS)

debug: glyphjet-os.img fat16.img
	$(QEMU) $(BOOT_OPTIONS) -S -gdb tcp:127.0.0.1:1234

clean:
	rm -rf build glyphjet-os.img fat16.img
