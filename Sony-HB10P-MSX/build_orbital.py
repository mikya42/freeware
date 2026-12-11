"""Build the original Orbital Courier MSX cartridge using NASM and Pillow."""
from pathlib import Path
import random
import subprocess
import tempfile
from PIL import Image, ImageDraw, ImageFont

source = """
org 0x4000
db 'AB'
dw start, 0, 0, 0
times 16-($-$$) db 0
start:
    db 0xf3                       ; DI
    db 0x21
    dw regs                       ; LD HL,regs
    db 0x06,8,0x0e,0x80           ; LD B,8 / LD C,80h
.reg:
    db 0x7e,0xd3,0x99,0x79,0xd3,0x99,0x23,0x0c
    db 0x10,.reg-($+2)            ; DJNZ .reg
    db 0x21
    dw patterns
    db 0x11
    dw 0x4000
    db 0x01
    dw 2048
    db 0xcd
    dw copy
    db 0x21
    dw colors
    db 0x11
    dw 0x6000
    db 0x01
    dw 32
    db 0xcd
    dw copy
    db 0x21
    dw field
    db 0x11
    dw 0x5800
    db 0x01
    dw 768
    db 0xcd
    dw copy
    db 0xaf,0xd3,0x99,0x3e,0x5b,0xd3,0x99
    db 0x3e,208,0xd3,0x98         ; terminate sprite table
    db 0x3e,0x40,0xd3,0x99,0x3e,0x81,0xd3,0x99
    db 0x3e,15,0xd3,0xa0,0xaf,0xd3,0xa1
    db 0x3e,14,0xd3,0xa0          ; joystick port 1
    db 0x1e,15                   ; E = ship column
.wait:
    db 0xdb,0x99,0x07
    db 0x30,.wait-($+2)           ; wait for vertical blank
    db 0xdb,0xa2,0x47
    db 0xcb,0x50
    db 0x28,.left-($+2)
    db 0xcb,0x58
    db 0x20,.wait-($+2)
    db 0x7b,0xfe,28
    db 0x28,.wait-($+2)
    db 0x16,1
    db 0x18,.move-($+2)
.left:
    db 0x7b,0xfe,3
    db 0x28,.wait-($+2)
    db 0x16,255
.move:
    db 0x7b,0xd3,0x99,0x3e,0x5a,0xd3,0x99,0x3e,32,0xd3,0x98
    db 0x7b,0x82,0x5f,0xd3,0x99,0x3e,0x5a,0xd3,0x99,0x3e,136,0xd3,0x98
    db 0x18,.wait-($+2)
copy:
    db 0x7b,0xd3,0x99,0x7a,0xd3,0x99
.loop:
    db 0x7e,0xd3,0x98,0x23,0x0b,0x78,0xb1
    db 0x20,.loop-($+2)
    db 0xc9
regs db 0,0,6,128,0,54,0,1
"""

def bytes_as_asm(label, values):
    return label + ":\n" + "\n".join("db " + ",".join(map(str, values[i:i+24]))
                                      for i in range(0, len(values), 24)) + "\n"

def main():
    font = ImageFont.load_default(size=8)
    patterns = bytearray(2048)
    for code in range(32, 96):
        glyph = Image.new("1", (8, 8))
        ImageDraw.Draw(glyph).text((0,-2), chr(code), font=font, fill=1)
        for y in range(8):
            patterns[code*8+y] = sum(glyph.getpixel((x,y)) << (7-x) for x in range(8))
    shapes = {
        128: [0,0,0x10,0x38,0x7c,0x38,0x10,0],
        129: [0x80,0,0,0,0,0,0,0],
        136: [0x10,0x38,0x38,0x7c,0x7c,0xfe,0xaa,0x44],
        144: [0xff]*8,
        152: [0,0,0,0xff,0xff,0,0,0],
        160: [0,0x3c,0x7e,0xdb,0xff,0x7e,0x3c,0],
    }
    for tile, pattern in shapes.items():
        patterns[tile*8:tile*8+8] = bytes(pattern)
    colors = [0xf1]*32
    for tile, ink in [(128,11),(136,10),(144,4),(152,7),(160,6)]:
        colors[tile//8] = ink*16+1
    field = bytearray(b" "*768)
    def put(x,y,content):
        offset=y*32+x
        field[offset:offset+len(content)]=content
    put(0,0,bytes([144])*32)
    put(7,2,b"ORBITAL COURIER")
    put(5,3,b"MSX CARTRIDGE DEMO")
    put(1,5,bytes([152])*30)
    put(1,19,bytes([152])*30)
    put(4,21,b"LEFT / RIGHT: PILOT")
    put(4,22,b"F10: CARTRIDGE BROWSER")
    put(0,23,bytes([144])*32)
    rng=random.Random(19)
    for _ in range(45):
        put(rng.randrange(2,30),rng.randrange(7,16),bytes([rng.choice((128,129))]))
    for x,y in [(7,10),(16,8),(23,12),(27,7)]:
        put(x,y,bytes([160]))
    put(15,16,bytes([136]))
    blob = source + bytes_as_asm("patterns", patterns) + bytes_as_asm("colors", colors)
    blob += bytes_as_asm("field", field) + "times 8192-($-$$) db 0xff\n"
    with tempfile.TemporaryDirectory() as temporary:
        asm = Path(temporary)/"orbital.asm"
        asm.write_text(blob)
        subprocess.run(["nasm","-f","bin",asm,"-o",Path(__file__).with_name("ORBITAL.ROM")], check=True)

if __name__ == "__main__":
    main()
