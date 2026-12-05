"""Append the native assembler's machine-code templates with NASM as the seed.

Patterns describe operand forms, with # denoting a 32-bit expression.
Templates carry a byte count, patch offset, patch width, relative flag,
and the unpatched instruction bytes. The native assembler reads these
rows as data when it assembles the generated source.
"""
import re
import subprocess
import sys
import tempfile
from pathlib import Path


REG32 = 'eax ebx ecx edx esi edi ebp esp'.split()
REG8 = 'al bl cl dl ah bh ch dh'.split()
REG16 = 'ax bx cx dx si di bp sp'.split()
REGISTERS = set(REG32 + REG8 + REG16)
RELATIVE = set('call jmp ja jae jb jbe jc je jg jge jl jle jna jnae jnb jnbe jnc jne jng jnge jnl jnle jno jnp jns jnz jo jp js jz'.split())
NUMBER = r"(?:-?(?:0x[0-9a-fA-F]+|[0-9]+)|'[^']')"


def forms(source):
    patterns = set()
    for line in source.splitlines():
        if re.match(r'^(?:\s*(?:;|$)|[^\s]|\s*;)', line):
            continue
        # Strip comments while preserving a quoted semicolon argument.
        line = re.match(r"(?:(?:'[^']*')|[^;'])*", line).group().strip()
        mnemonic, _, operands = line.partition(' ')
        # Split operand commas outside a quoted one-byte character.
        parts = re.findall(r"(?:'[^']*'|[^,'])+", operands)
        parts = [part.strip() for part in parts]
        immediate = len(parts) > 1 and re.fullmatch(NUMBER, parts[-1])
        for idx, part in enumerate(parts):
            if part in REGISTERS:
                continue
            if '[' in part and not immediate:
                parts[idx] = re.sub(r'\+' + NUMBER + r'(?=\])', '+#', part)
            elif re.fullmatch(r'[A-Za-z_.][A-Za-z_.0-9]*|' + NUMBER, part):
                if mnemonic != 'repe':
                    parts[idx] = '#'
        pattern = mnemonic + (' ' + ','.join(parts) if parts else '')
        if pattern.count('#') > 1:
            raise ValueError(f'Multiple expression fields in {line!r}')
        patterns.add(pattern)

    patterns.update(f'{mnemonic} #' for mnemonic in RELATIVE)
    patterns.update('nop ret hlt cld std leave ud2 pusha popa'.split())
    patterns.update(('push #', 'int #'))
    for reg in REG16 + REG8:
        patterns.update(f'{mnemonic} {reg},#' for mnemonic in ('mov', 'cmp'))
    for reg in REG32:
        patterns.update(f'{mnemonic} {reg},#' for mnemonic in ('mov', 'add', 'sub', 'cmp', 'and', 'or', 'xor'))
        patterns.update(f'{mnemonic} {reg}' for mnemonic in ('inc', 'dec', 'push', 'pop', 'neg', 'not'))
        for other in REG32:
            patterns.add(f'mov {reg},{other}')
    # Exact operand forms must take priority over expression forms.
    return sorted(patterns, key=lambda row: ('#' in row, row))


def fixtures(pattern):
    mnemonic = pattern.split()[0]
    if mnemonic in RELATIVE:
        return 0x11223344, 0x55667777, True
    if (mnemonic in ('int', 'shl', 'shr', 'sar', 'rol', 'ror') or
            re.match(r'\w+ (?:' + '|'.join(REG8) + r'|byte \[[^\]]+\]),#$', pattern)):
        return 0x19, 0x53, False
    if re.match(r'\w+ (?:' + '|'.join(REG16) + r'|word \[[^\]]+\]),#$', pattern):
        # Select an operand-size-override encoding, then retain a 16-bit patch.
        return 0x1122, 0x4455, False
    return 0x11223344, 0x55667788, False


def build_table(nasm, patterns):
    samples = []
    rows = []
    for pattern in patterns:
        relative = False
        instr = pattern.replace(',', ', ')
        if '#' in instr:
            a, b, relative = fixtures(pattern)
            if relative and not instr.startswith('call '):
                instr = instr.replace(' #', ' near #')
            samples.extend([instr.replace('#', hex(a)), instr.replace('#', hex(b))])
            rows.append((pattern, 2, relative))
        else:
            samples.append(instr)
            rows.append((pattern, 1, False))

    # Read each instruction's bounds directly from an offset index NASM
    # emits ahead of the sample code, so no listing parsing is required.
    count = len(samples)
    probe = 'bits 32\norg 0\n'
    probe += ''.join(f'dd sample{i}\n' for i in range(count + 1))
    probe += ''.join(f'sample{i}: {instr}\n' for i, instr in enumerate(samples))
    probe += f'sample{count}:\n'
    with tempfile.TemporaryDirectory() as folder:
        path = Path(folder)
        (path / 'probe.asm').write_text(probe, encoding='ascii')
        subprocess.run([nasm, '-Werror', '-f', 'bin', str(path / 'probe.asm'), '-o', str(path / 'probe.bin')], check=True)
        binary = (path / 'probe.bin').read_bytes()
    offsets = [int.from_bytes(binary[i:i+4], 'little') for i in range(0, (count + 1) * 4, 4)]

    # Relative fixtures are assembled at different sample addresses.
    # Both templates have identical opcodes and a four-byte suffix.
    index = 0
    out = ['opcode_table:']
    for pattern, size, relative in rows:
        sample = binary[offsets[index]:offsets[index+1]]
        patch_start = patch_width = 0
        if relative:
            patch_start, patch_width = len(sample) - 4, 4
        elif size == 2:
            other = binary[offsets[index+1]:offsets[index+2]]
            if len(sample) != len(other):
                raise ValueError(f'Unstable sample length for {pattern}')
            changes = [i for i, pair in enumerate(zip(sample, other)) if pair[0] != pair[1]]
            patch_start = changes[0]
            patch_width = len(changes)
            if patch_width not in (1, 2, 4) or changes != list(range(patch_start, patch_start + patch_width)):
                raise ValueError(f'Unexpected immediate field in {pattern}: {changes}')
        index += size
        values = [0, len(sample), patch_start, patch_width, int(relative), *sample]
        out.append('db "' + pattern + '", ' + ','.join(map(str, values)))
    out.append('db 0')
    return '\n'.join(out) + '\n'


if __name__ == '__main__':
    nasm, source_path, output_path = sys.argv[1:]
    source = Path(source_path).read_text(encoding='ascii')
    full = source + '\n' + build_table(nasm, forms(source))
    if len(full.encode('ascii')) > 32767:
        raise SystemExit('Assembler source exceeds the native source buffer')
    Path(output_path).write_text(full, encoding='ascii')
