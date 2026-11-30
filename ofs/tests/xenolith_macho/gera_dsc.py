#!/usr/bin/env python3
# Gerador SINTETICO de dyld shared cache (teste do leitor, ofs/stdlib/xenolith_macho.ofs, secao dsc).
# Nao e a cache da Apple: pega dylibs thin geradas pelo clang/ld64.lld e as empacota no layout de
# dyld_cache_format.h (ver o comentario do leitor sobre a origem dos offsets). Faz o que a cache real
# faz e o leitor precisa resolver:
#   - cada dylib vai para o arquivo principal ou para um sub-cache (.01), com o __LINKEDIT no mesmo
#     arquivo da imagem; os segmentos e os offsets dos load commands sao reescritos para a cache
#     (vmaddr = orig + B, fileoff = orig + F); o trie e o symtab ficam no mesmo deslocamento;
#   - a tabela de imagens vem no formato novo (imagesOffset/imagesCount) ou no Old, e a tabela de
#     sub-caches no formato v2 (56 bytes, fileSuffix ".01") ou v1 (24 bytes, sufixo implicito);
#   - a imagem alvo (libsystem_kernel) fica no sub-cache, para testar a busca nos dois arquivos.
# Uso: gera_dsc.py <saida_base> <arch: arm64|x86_64> <formato: novo|antigo> <subcache: v1|v2>
#      <fake_a.dylib> <alvo.dylib> <fake_b.dylib>
# Escreve <saida_base> (principal) e <saida_base>.01 (sub-cache) e imprime o endereco B da imagem alvo
# (o teste soma B aos enderecos de export do llvm-objdump da dylib original).
import struct, sys

PAGE = 0x4000
HDR = 552
BASE = 0x180000000
LC_SEGMENT_64, LC_SYMTAB, LC_DYSYMTAB = 0x19, 0x2, 0xb
LC_DYLD_INFO = (0x22, 0x80000022)
LC_OFF_UM = (0x1d, 0x1e, 0x26, 0x29, 0x2b, 0x80000033, 0x80000034)  # dataoff +8

def reescreve(data, B, F):
    d = bytearray(data)
    ncmds = struct.unpack_from('<I', d, 16)[0]
    p = 32
    for _ in range(ncmds):
        cmd, cs = struct.unpack_from('<II', d, p)
        if cmd == LC_SEGMENT_64:
            vm, = struct.unpack_from('<Q', d, p + 24)
            fo, = struct.unpack_from('<Q', d, p + 40)
            if vm != fo:
                sys.exit("gera_dsc: segmento com vmaddr != fileoff (layout nao suportado)")
            struct.pack_into('<Q', d, p + 24, vm + B)   # vmaddr
            struct.pack_into('<Q', d, p + 40, fo + F)   # fileoff (vmsize fica em +32)
            nsect, = struct.unpack_from('<I', d, p + 64)
            for s in range(nsect):
                sp = p + 72 + 80 * s
                addr, = struct.unpack_from('<Q', d, sp + 32)
                off, = struct.unpack_from('<I', d, sp + 48)
                struct.pack_into('<Q', d, sp + 32, addr + B)
                if off:
                    struct.pack_into('<I', d, sp + 48, off + F)
        elif cmd == LC_SYMTAB:
            for o in (8, 16):
                v, = struct.unpack_from('<I', d, p + o)
                if v:
                    struct.pack_into('<I', d, p + o, v + F)
        elif cmd in LC_DYLD_INFO:
            for o in (8, 16, 24, 32, 40):
                v, = struct.unpack_from('<I', d, p + o)
                if v:
                    struct.pack_into('<I', d, p + o, v + F)
        elif cmd in LC_OFF_UM:
            v, = struct.unpack_from('<I', d, p + 8)
            if v:
                struct.pack_into('<I', d, p + 8, v + F)
        elif cmd == LC_DYSYMTAB:
            for o in (32, 40, 48, 56, 64, 72):
                v, = struct.unpack_from('<I', d, p + o)
                if v:
                    struct.pack_into('<I', d, p + o, v + F)
        p += cs
    return bytes(d)


def reescreve_dividida(data, B, F_text, F_le):
    """Reescreve a dylib alvo com o __TEXT em F_text e o __LINKEDIT em F_le (arquivos diferentes).
    Offsets de linkedit (symtab, dysymtab, dyld info, trie, ...) viram F_le + (orig - fileoff_orig_do_linkedit);
    o resto do texto vira F_text + orig. vmaddr = orig + B (todos os segmentos)."""
    d = bytearray(data)
    ncmds = struct.unpack_from('<I', d, 16)[0]
    le_fo = None
    p = 32
    for _ in range(ncmds):
        cmd, cs = struct.unpack_from('<II', d, p)
        if cmd == LC_SEGMENT_64 and d[p + 8:p + 24].rstrip(b'\0') == b'__LINKEDIT':
            le_fo, = struct.unpack_from('<Q', d, p + 40)
        p += cs
    if le_fo is None:
        sys.exit("gera_dsc: alvo sem __LINKEDIT")
    def map_off(o):
        return F_le + (o - le_fo) if o >= le_fo else F_text + o
    p = 32
    for _ in range(ncmds):
        cmd, cs = struct.unpack_from('<II', d, p)
        if cmd == LC_SEGMENT_64:
            vm, = struct.unpack_from('<Q', d, p + 24)
            fo, = struct.unpack_from('<Q', d, p + 40)
            struct.pack_into('<Q', d, p + 24, vm + B)
            struct.pack_into('<Q', d, p + 40, map_off(fo) if fo else 0)
            nsect, = struct.unpack_from('<I', d, p + 64)
            for sct in range(nsect):
                sp = p + 72 + 80 * sct
                addr, = struct.unpack_from('<Q', d, sp + 32)
                off, = struct.unpack_from('<I', d, sp + 48)
                struct.pack_into('<Q', d, sp + 32, addr + B)
                if off:
                    struct.pack_into('<I', d, sp + 48, map_off(off))
        elif cmd == LC_SYMTAB:
            for o in (8, 16):
                v, = struct.unpack_from('<I', d, p + o)
                if v:
                    struct.pack_into('<I', d, p + o, map_off(v))
        elif cmd in LC_DYLD_INFO:
            for o in (8, 16, 24, 32, 40):
                v, = struct.unpack_from('<I', d, p + o)
                if v:
                    struct.pack_into('<I', d, p + o, map_off(v))
        elif cmd in LC_OFF_UM:
            v, = struct.unpack_from('<I', d, p + 8)
            if v:
                struct.pack_into('<I', d, p + 8, map_off(v))
        elif cmd == LC_DYSYMTAB:
            for o in (32, 40, 48, 56, 64, 72):
                v, = struct.unpack_from('<I', d, p + o)
                if v:
                    struct.pack_into('<I', d, p + o, map_off(v))
        p += cs
    return bytes(d), le_fo

def cabecalho(magic, mapoff, mapn, imgoff, imgn, old, suboff=0, subn=0):
    h = bytearray(HDR)
    h[0:16] = magic.ljust(16).encode()
    struct.pack_into('<II', h, 16, mapoff, mapn)
    if old:  # formato Old: imagesOffsetOld/CountOld (+24/+28); campos novos zerados
        struct.pack_into('<II', h, 24, imgoff, imgn)
    else:    # formato novo: imagesOffset/imagesCount (+448/+452)
        struct.pack_into('<II', h, 448, imgoff, imgn)
    struct.pack_into('<II', h, 392, suboff, subn)
    return h

def main():
    saida, arch, formato, subv, fa, alvo, fb = sys.argv[1:8]
    magic = 'dyld_v1  ' + ('arm64e' if arch == 'arm64' else 'x86_64')
    old = formato == 'antigo'
    dylibs = {}
    for nome, cam in (('fa', fa), ('alvo', alvo), ('fb', fb)):
        dylibs[nome] = open(cam, 'rb').read()
    B = {'fa': BASE, 'alvo': BASE + 0x2000000, 'fb': BASE + 0x4000000}
    caminho = {'fa': '/usr/lib/system/libfake_a.dylib',
               'alvo': '/usr/lib/system/libsystem_kernel.dylib',
               'fb': '/usr/lib/system/libfake_b.dylib'}
    # sub-caches: .01 = __TEXT da alvo, .02 = __LINKEDIT da alvo (o trie e o symtab moram noutro arquivo,
    # como na cache dividida real). Cada arquivo tem o proprio cabecalho e o seu mapping.
    ra, le_fo = reescreve_dividida(dylibs['alvo'], B['alvo'], PAGE, PAGE)
    tam_text = le_fo   # o __TEXT ocupa [0, le_fo) do original; sem arredondar (x86-64 usa paginas de 4 KiB
                       # e o arredondamento para 16 KiB sobreporia o __LINKEDIT)
    tam_le = (len(dylibs['alvo']) - le_fo + PAGE - 1) // PAGE * PAGE
    sub1 = bytearray(PAGE + tam_text)
    sub1[0:HDR] = cabecalho(magic, HDR, 1, 0, 0, False)
    sub1[HDR:HDR + 32] = struct.pack('<QQQII', B['alvo'], tam_text, PAGE, 7, 5)
    sub1[PAGE:PAGE + le_fo] = ra[0:le_fo]
    sub2 = bytearray(PAGE + tam_le)
    sub2[0:HDR] = cabecalho(magic, HDR, 1, 0, 0, False)
    sub2[HDR:HDR + 32] = struct.pack('<QQQII', B['alvo'] + le_fo, tam_le, PAGE, 7, 5)
    sub2[PAGE:PAGE + (len(ra) - le_fo)] = ra[le_fo:]
    sub = [sub1, sub2]
    # principal: mappings de fa e fb, tabela de imagens (3) com paths, sub-cache array
    principal_m = ['fa', 'fb']
    nmap = len(principal_m)
    mapoff = HDR
    imgoff = mapoff + 32 * nmap
    nimg = 3
    subarr = imgoff + 32 * nimg
    entry = 56 if subv == 'v2' else 24
    nsub = 2
    paths_off = subarr + entry * nsub
    paths = bytearray()
    path_off = {}
    for k in ('fa', 'alvo', 'fb'):
        path_off[k] = paths_off + len(paths)
        paths += caminho[k].encode() + b'\0'
    cur = paths_off + len(paths)
    cur = (cur + PAGE - 1) // PAGE * PAGE
    F = {}
    for k in principal_m:
        F[k] = cur
        r = reescreve(dylibs[k], B[k], cur)
        cur += (len(r) + PAGE - 1) // PAGE * PAGE
    total = max(cur, paths_off + len(paths))
    m = bytearray(total)
    m[0:HDR] = cabecalho(magic, mapoff, nmap, imgoff, nimg, old, subarr, nsub)
    for i, k in enumerate(principal_m):
        size = (len(dylibs[k]) + PAGE - 1) // PAGE * PAGE
        m[mapoff + 32 * i:mapoff + 32 * i + 32] = struct.pack('<QQQII', B[k], size, F[k], 7, 5)
    for i, k in enumerate(('fa', 'alvo', 'fb')):
        m[imgoff + 32 * i:imgoff + 32 * i + 32] = struct.pack('<QQQII', B[k], 0, 0, path_off[k], 0)
    # dyld_subcache_entry (uma por sub-cache): uuid, cacheVMOffset (relativo a BASE), fileSuffix (v2)
    for i, (vm_base) in enumerate((B['alvo'], B['alvo'] + le_fo)):
        e = bytearray(entry)
        struct.pack_into('<Q', e, 16, vm_base - BASE)
        if subv == 'v2':
            e[24:24 + 3] = ('.%02d' % (i + 1)).encode()
        m[subarr + entry * i:subarr + entry * (i + 1)] = e
    m[paths_off:paths_off + len(paths)] = paths
    for k in principal_m:
        r = reescreve(dylibs[k], B[k], F[k])
        m[F[k]:F[k] + len(r)] = r
    open(saida, 'wb').write(bytes(m))
    for i, sb in enumerate(sub):
        open(saida + '.%02d' % (i + 1), 'wb').write(bytes(sb))
    print(B['alvo'])

main()
