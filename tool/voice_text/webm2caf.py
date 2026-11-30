# Prototype of the planned Dart remuxer: WebM(Opus, as Chrome MediaRecorder writes it) -> CAF(Opus) without 'kuki'.
import sys, struct
UNKNOWN = -1
def vint(b, i, strip=True):
    first = b[i]; n = 1; mask = 0x80
    while n <= 8 and not (first & mask): n += 1; mask >>= 1
    if n > 8: raise ValueError('bad vint')
    v = first & (mask - 1) if strip else first
    for k in range(1, n): v = (v << 8) | b[i + k]
    if strip and v == (1 << (7 * n)) - 1: v = UNKNOWN
    return v, n
MASTER = {0x18538067, 0x1654AE6B, 0xAE, 0x1F43B675, 0xA0, 0xE1}   # Segment, Tracks, TrackEntry, Cluster, BlockGroup, Audio
CLUSTER_LEVEL = {0x1F43B675, 0x1549A966, 0x1654AE6B, 0x1C53BB6B, 0x114D9B74, 0x1254C367, 0x1941A469}
def opus_samples(pkt):  # RFC 6716 §3.1
    toc = pkt[0]; cfg = toc >> 3; c = toc & 3
    if cfg < 12: fs = [480, 960, 1920, 2880][cfg & 3]
    elif cfg < 16: fs = [480, 960][cfg & 1]
    else: fs = [120, 240, 480, 960][cfg & 3]
    n = 1 if c == 0 else 2 if c in (1, 2) else (pkt[1] & 0x3F)
    return fs * n
def parse(b):
    tracks = {}; cur = {}; packets = []
    def walk(i, end, parent):
        while i < end:
            eid, n1 = vint(b, i, strip=False); size, n2 = vint(b, i + n1); body = i + n1 + n2
            stop = end if size == UNKNOWN else min(end, body + size)
            if eid in MASTER:
                if eid == 0xAE: cur.clear()
                if size == UNKNOWN and eid == 0x1F43B675:   # unknown-size Cluster: ends at next top-level element
                    j = body
                    while j < end:
                        cid, m1 = vint(b, j, strip=False)
                        if cid in CLUSTER_LEVEL: break
                        csz, m2 = vint(b, j + m1)
                        handle(cid, j + m1 + m2, j + m1 + m2 + csz)
                        j = j + m1 + m2 + csz
                    i = j; continue
                walk(body, stop, eid)
                if eid == 0xAE and cur.get('codec'): tracks[cur.get('num', 1)] = dict(cur)
            else:
                handle(eid, body, stop)
            i = stop
    def handle(eid, s, e):
        if eid == 0xD7: cur['num'] = int.from_bytes(b[s:e], 'big')
        elif eid == 0x86: cur['codec'] = b[s:e].decode()
        elif eid == 0x63A2: cur['priv'] = b[s:e]
        elif eid in (0xA3, 0xA1):   # SimpleBlock / Block
            tn, n = vint(b, s); flags = b[s + n + 2]
            if (flags >> 1) & 3: raise ValueError('lacing not supported')
            packets.append((tn, b[s + n + 3:e]))
        elif eid == 0xA0: walk(s, e, eid)
    walk(0, len(b), None)
    return tracks, packets
def vlq(v):
    out = [v & 0x7F]; v >>= 7
    while v: out.insert(0, 0x80 | (v & 0x7F)); v >>= 7
    return bytes(out)
src, dst = sys.argv[1], sys.argv[2]
b = open(src, 'rb').read()
tracks, packets = parse(b)
num, t = next((k, v) for k, v in tracks.items() if v['codec'] == 'A_OPUS')
head = t['priv']; assert head[:8] == b'OpusHead'
ch = head[9]; pre = struct.unpack('<H', head[10:12])[0]
pk = [p for (tn, p) in packets if tn == num]
fr = [opus_samples(p) for p in pk]
const = fr[0] if len(set(fr)) == 1 else 0
total = sum(fr)
table = b''.join(vlq(len(p)) + (b'' if const else vlq(f)) for p, f in zip(pk, fr))
desc = struct.pack('>d4sIIIII', 48000.0, b'opus', 0, 0, const, ch, 0)
pakt = struct.pack('>qqii', len(pk), total - pre, pre, 0) + table
data = struct.pack('>I', 0) + b''.join(pk)
out = b'caff' + struct.pack('>HH', 1, 0)
for typ, body in ((b'desc', desc), (b'pakt', pakt), (b'data', data)):
    out += typ + struct.pack('>q', len(body)) + body
open(dst, 'wb').write(out)
print(f'{src}: track={num} ch={ch} preskip={pre} packets={len(pk)} framesPerPacket={const or "variable"} seconds={(total-pre)/48000:.2f} -> {dst} ({len(out)} bytes)')
