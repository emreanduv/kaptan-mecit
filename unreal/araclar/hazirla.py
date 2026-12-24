# Kaptan Mecit → Unreal: kaydedilen atağı ve sahneyi Unreal'ın okuyacağı glb dosyalarına çevirir.
# Kullanım: blender -b --factory-startup -P unreal/araclar/hazirla.py -- <atak klasörü> <çıktı klasörü>
# Oyuncu: KM3 gövdesi (Quaternius UAL, CC0) + kumaş katmanları (forma, şort, tozluk) + yüz/saç + forma yazısı; hareket kayıttan.
import bpy, bmesh, sys, os, json, base64, struct, math
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
A, C = sys.argv[sys.argv.index('--') + 1:][:2]
os.makedirs(C, exist_ok=True)
kj = json.load(open(A + '/kisiler.json')); sj = json.load(open(A + '/sahne.json')); aj = json.load(open(A + '/atak.json'))
f32 = lambda s: np.frombuffer(base64.b64decode(s), np.float32)
i32 = lambda s: np.frombuffer(base64.b64decode(s), np.int32)

# ---------- glb yazıcı ----------
class Glb:
    def __init__(s): s.b = bytearray(); s.j = {'asset': {'version': '2.0'}, 'bufferViews': [], 'accessors': [], 'meshes': [], 'nodes': [], 'materials': [], 'scenes': [{'nodes': []}], 'scene': 0}; s.m = {}
    def acc(s, a, tip, hedef=None, mm=False):
        while len(s.b) % 4: s.b.append(0)
        v = {'buffer': 0, 'byteOffset': len(s.b), 'byteLength': a.nbytes}
        if hedef: v['target'] = hedef
        s.b += a.tobytes(); s.j['bufferViews'].append(v)
        ct = {np.dtype(np.float32): 5126, np.dtype(np.uint32): 5125, np.dtype(np.uint8): 5121}[a.dtype]
        o = {'bufferView': len(s.j['bufferViews']) - 1, 'componentType': ct, 'count': len(a), 'type': tip}
        if mm: r = a.reshape(len(a), -1); o['min'] = [float(x) for x in r.min(0)]; o['max'] = [float(x) for x in r.max(0)]
        s.j['accessors'].append(o); return len(s.j['accessors']) - 1
    def mal(s, ad):
        if ad not in s.m: s.m[ad] = len(s.j['materials']); s.j['materials'].append({'name': ad, 'pbrMetallicRoughness': {}, 'doubleSided': True})
        return s.m[ad]
    def mesh(s, ad, parcalar):   # [(malzeme, v, n, idx, uv|None, bi|None, bw|None)]
        P = []
        for mal, v, n, ix, uv, bi, bw in parcalar:
            if len(ix) == 0: continue
            at = {'POSITION': s.acc(v.astype(np.float32), 'VEC3', 34962, True), 'NORMAL': s.acc(n.astype(np.float32), 'VEC3', 34962)}
            at['TEXCOORD_0'] = s.acc((uv if uv is not None else np.zeros((len(v), 2))).astype(np.float32), 'VEC2', 34962)
            if bi is not None: at['JOINTS_0'] = s.acc(bi.astype(np.uint8), 'VEC4', 34962); at['WEIGHTS_0'] = s.acc(bw.astype(np.float32), 'VEC4', 34962)
            P.append({'attributes': at, 'indices': s.acc(ix.astype(np.uint32).ravel(), 'SCALAR', 34963), 'material': s.mal(mal)})
        s.j['meshes'].append({'name': ad, 'primitives': P}); return len(s.j['meshes']) - 1
    def dugum(s, d, kok=True):
        s.j['nodes'].append(d); i = len(s.j['nodes']) - 1
        if kok: s.j['scenes'][0]['nodes'].append(i)
        return i
    def yaz(s, yol):
        while len(s.b) % 4: s.b.append(0)
        s.j['buffers'] = [{'byteLength': len(s.b)}]
        t = json.dumps(s.j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4)
        with open(yol, 'wb') as f:
            f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(t) + len(s.b))); f.write(struct.pack('<II', len(t), 0x4E4F534A)); f.write(t)
            f.write(struct.pack('<II', len(s.b), 0x004E4942)); f.write(s.b)

def tr(t):   # Godot taban sütunları + konum
    m = np.array(t, float); return np.stack([m[0:3], m[3:6], m[6:9]], 1), m[9:12]
def uygula(t, v, n=None):
    B, o = tr(t); r = v @ B.T + o
    if n is None: return r
    N = n @ np.linalg.inv(B); return r, N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
def ters(ix): return ix.reshape(-1, 3)[:, ::-1]     # Godot ön yüzü saat yönü, glTF tersi

# ---------- yazı (font → düzlem mesh, XY'de, ortalı) ----------
_yz = {}
def yazi(metin, em, adim=0.0):
    k = (metin, round(em, 4), adim)
    if k in _yz: return _yz[k]
    c = bpy.data.curves.new('y', 'FONT'); c.body = metin; c.size = em; c.align_x = 'CENTER'; c.align_y = 'CENTER'; c.resolution_u = 4; c.fill_mode = 'FRONT'
    c.offset = em * .012   # biraz kalın
    o = bpy.data.objects.new('y', c); bpy.context.scene.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bm = bmesh.new(); bm.from_mesh(me)
    if adim and bm.verts:
        for ax in range(2):
            a = min(v.co[ax] for v in bm.verts); b = max(v.co[ax] for v in bm.verts); x = a + adim
            while x < b:
                p = [0, 0, 0]; p[ax] = x; q = [0, 0, 0]; q[ax] = 1
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=p, plane_no=q); x += adim
    bmesh.ops.triangulate(bm, faces=bm.faces[:]); bm.verts.index_update()
    v = np.array([p.co[:] for p in bm.verts]).reshape(-1, 3); ix = np.array([[q.index for q in f.verts] for f in bm.faces], int).reshape(-1, 3)
    if len(ix):
        e = np.cross(v[ix[:, 1]] - v[ix[:, 0]], v[ix[:, 2]] - v[ix[:, 0]])[:, 2]; ix[e < 0] = ix[e < 0][:, ::-1]
    bm.free(); bpy.data.objects.remove(o); _yz[k] = (v, ix); return v, ix

# ---------- oyuncu gövdesi ----------
V = f32(kj['v']).reshape(-1, 3).astype(float); N = f32(kj['n']).reshape(-1, 3).astype(float)
BI = i32(kj['bi']).reshape(-1, 4); BW = f32(kj['bw']).reshape(-1, 4).astype(float); BOL = np.frombuffer(base64.b64decode(kj['bolge']), np.uint8)
IX = ters(i32(kj['i'])); BAG = np.array(kj['bag'])
_, ilk, tk = np.unique(np.round(V, 4), axis=0, return_index=True, return_inverse=True); tk = tk.ravel()   # aynı yerdeki köşeler birlikte
NW = np.zeros((len(ilk), 3)); np.add.at(NW, tk, N); NW /= np.maximum(np.linalg.norm(NW, axis=1, keepdims=True), 1e-9); NK = NW[tk]
yb = np.array([np.bincount(BOL[t], minlength=8).argmax() for t in IX])
def katman(bolgeler, ofs):   # yüzler, köşe başına dışa itme (m)
    f = IX[np.isin(yb, bolgeler)]; u, y = np.unique(f, return_inverse=True)
    v = V[u] + NK[u] * ofs(V[u])[:, None]
    return u, v, y.reshape(-1, 3)
def yumusak(v, ix):
    n = np.zeros_like(v); f = np.cross(v[ix[:, 1]] - v[ix[:, 0]], v[ix[:, 2]] - v[ix[:, 0]])
    _, t = np.unique(np.round(v, 4), axis=0, return_inverse=True); t = t.ravel(); g = np.zeros((t.max() + 1, 3))
    for k in range(3): np.add.at(g, t[ix[:, k]], f)
    n = g[t]; return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
def adimli(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
for r in range(8):
    m = BOL == r
    if m.any(): print('bölge', r, m.sum(), 'y %.2f..%.2f' % (V[m, 1].min(), V[m, 1].max()), '|x| %.2f' % np.abs(V[m, 0]).max())
kol = lambda v: adimli(np.abs(v[:, 0]), .17, .3)
sh = BOL == 2; sy0 = V[sh, 1].min(); fy0 = V[(BOL == 0) & (np.abs(V[:, 0]) < .17), 1].min()
forma_o = lambda v: .011 + .012 * kol(v) + .014 * (1 - adimli(v[:, 1], fy0, fy0 + .16)) * (1 - kol(v))
sort_o = lambda v: .008 + .034 * (1 - adimli(v[:, 1], sy0, sy0 + .3))
KAT = [('ten', [5], lambda v: np.zeros(len(v))), ('ten', [0, 1, 2], lambda v: np.full(len(v), -.004)), ('ten', [7], lambda v: np.zeros(len(v))),
       ('forma', [0], forma_o), ('serit', [1], forma_o), ('sort', [2], sort_o), ('tozluk', [3], lambda v: np.full(len(v), .005)), ('krampon', [4], lambda v: np.full(len(v), .003)), ('sac', [6], lambda v: np.full(len(v), .004))]
GOVDE = []
for ad, bl, of in KAT:
    u, v, f = katman(bl, of)
    if len(f): GOVDE.append((ad, v, yumusak(v, f), f, BI[u], BW[u], bl))
fv = np.concatenate([g[1] for g in GOVDE if g[0] in ('forma', 'serit')]); bi_f = np.concatenate([g[4] for g in GOVDE if g[0] in ('forma', 'serit')]); bw_f = np.concatenate([g[5] for g in GOVDE if g[0] in ('forma', 'serit')])
ff = []; o = 0
for g in GOVDE:
    if g[0] in ('forma', 'serit'): ff.append(g[3] + o); o += len(g[1])
ff = np.concatenate(ff); BVH = BVHTree.FromPolygons([Vector(p) for p in fv], [tuple(int(i) for i in t) for t in ff])

H = np.fromfile(A + '/atak.bin', np.float32).reshape(aj['kare'], aj['boy'])
KEM = kj['kemik']; EB = kj['ebeveyn']; HZ = aj['hz']
def kemik_dunya(i): return BAG[i]
kisi_ozet = []
for ki, p in enumerate(kj['kisiler']):
    parca = []; ad = 'kisi_%02d' % ki
    eldiven = p['renk']['7'] != p['renk']['5']
    for m, v, n, f, bi, bw, bl in GOVDE:
        parca.append(('eldiven' if bl == [7] and eldiven else m, v, n, f, None, bi, bw))
    ekler = {}
    for e in p['ek']:
        b = e['kemik']; ofs = BAG[b]
        if 'yazi' in e:
            v, ix = yazi(e['yazi'], e['boyut'] * e['piksel'] * .92, .018)
            if not len(ix): continue
            w = uygula(e['t'], v) + ofs; yon = -1.0 if w[:, 2].mean() < 0 else 1.0
            bi = np.zeros((len(w), 4), int); bw = np.zeros((len(w), 4)); nn = np.zeros_like(w)
            for q in range(len(w)):
                h = BVH.ray_cast(Vector((w[q, 0], w[q, 1], yon * .6)), Vector((0, 0, -yon)))
                if h[0] is None: h = BVH.find_nearest(Vector(w[q]))
                w[q] = np.array(h[0]) + np.array([0, 0, yon * .0035]); nn[q] = (0, 0, yon)
                t = ff[h[2]]; k = t[np.argmin(((fv[t] - np.array(h[0])) ** 2).sum(1))]; bi[q] = bi_f[k]; bw[q] = bw_f[k]
            ekler.setdefault('yazi', []).append((w, nn, ix, bi, bw)); yr = e['renk']
        else:
            for s in e['mesh']:
                if not s['v']: continue
                v, n = uygula(e['t'], f32(s['v']).reshape(-1, 3).astype(float), f32(s['n']).reshape(-1, 3).astype(float)); v = v + ofs
                bi = np.zeros((len(v), 4), int); bi[:, 0] = b; bw = np.zeros((len(v), 4)); bw[:, 0] = 1
                ekler.setdefault('ek_' + e['mal'].get('renk', '888888ff')[:6], []).append((v, n, ters(i32(s['i'])), bi, bw))
    for m, L in ekler.items():
        o = 0; ixs = []
        for q in L: ixs.append(q[2] + o); o += len(q[0])
        parca.append((m, *(np.concatenate([q[z] for q in L]) for z in (0, 1)), np.concatenate(ixs), None, *(np.concatenate([q[z] for q in L]) for z in (3, 4))))
    g = Glb(); mi = g.mesh(ad, parca)
    kn = {}
    for i, k in enumerate(KEM):
        kn[k] = g.dugum({'name': k, 'translation': [float(x) for x in (BAG[i] - BAG[KEM.index(EB[k])] if k in EB else BAG[i])]}, kok=(k not in EB))
    for k, e in EB.items(): g.j['nodes'][kn[e]].setdefault('children', []).append(kn[k])
    ibm = np.tile(np.eye(4, dtype=np.float32), (16, 1, 1)); ibm[:, 3, :3] = -BAG     # sütun öncelikli
    g.j['skins'] = [{'joints': [kn[k] for k in KEM], 'skeleton': kn['kok'], 'inverseBindMatrices': g.acc(ibm.reshape(16, 16), 'MAT4')}]
    g.dugum({'name': ad, 'mesh': mi, 'skin': 0})
    B = 15 + ki * 75; d = H[:, B:B + 75]
    t = g.acc((np.arange(len(d)) / HZ).astype(np.float32), 'SCALAR', None, True); S = []; K = []
    def kanal(dg, yol, a, tip): S.append({'input': t, 'interpolation': 'LINEAR', 'output': g.acc(a.astype(np.float32), tip)}); K.append({'sampler': len(S) - 1, 'target': {'node': dg, 'path': yol}})
    kanal(kn['kok'], 'translation', d[:, 8:11], 'VEC3')
    for i, k in enumerate(KEM):
        q = d[:, 11 + i * 4:15 + i * 4].astype(float); q /= np.maximum(np.linalg.norm(q, axis=1, keepdims=True), 1e-9)
        isr = np.cumprod(np.concatenate([[1], np.where((q[1:] * q[:-1]).sum(1) < 0, -1, 1)])); kanal(kn[k], 'rotation', q * isr[:, None], 'VEC4')
    g.j['animations'] = [{'name': ad + '_hareket', 'samplers': S, 'channels': K}]
    g.yaz(f'{C}/{ad}.glb')
    r = p['renk']; hareketli = bool(np.ptp(d[:, 1:4], axis=0).max() > .02)
    kisi_ozet.append({'ad': ad, 'boy': p['boy'], 'renk': {'forma': r['0'], 'serit': r['1'], 'sort': r['2'], 'tozluk': r['3'], 'krampon': r['4'], 'ten': r['5'], 'sac': r['6'], 'eldiven': r['7'], 'yazi': yr if 'yazi' in ekler else 'ffffffff'},
        'takim': p['takim'], 'no': p['no'], 'isim': p['ad'], 'ust': p['ust'], 'hareketli': hareketli, 'konum': d[:, 1:4].round(4).tolist() if hareketli else d[:1, 1:4].round(4).tolist(),
        'donus': [round(float(x), 5) for x in d[0, 4:8]], 'donus_sabit': bool(np.ptp(d[:, 4:8], axis=0).max() < 1e-3), 'gorunur': d[:, 0].astype(int).tolist() if np.ptp(d[:, 0]) else int(d[0, 0])})
print('kişi', len(kisi_ozet), 'köşe', sum(len(q[1]) for q in parca))

# ---------- durağan sahne ----------
grup = {}
def ekle(ob, mal, v, n, ix, uv=None): grup.setdefault(ob, {}).setdefault(mal, []).append((v, n, ix, uv if uv is not None else np.zeros((len(v), 2))))
def malad(m, kr=None):
    if m.get('isik'): return 'isik_%s_%.1f' % (m['isik'][:6], m['guc'])
    c = m.get('renk', '888888ff'); return ('cam_%s' % c[:6]) if c[6:] != 'ff' and c[6:] else 'duz_%s_%02d' % (c[:6], round(m.get('puruz', .8) * 100))
def silindir(a, b, r, seg=6):
    a, b = np.array(a, float), np.array(b, float); y = (b - a) / np.linalg.norm(b - a); q = np.array([0, 1, 0]) if abs(y[1]) < .9 else np.array([1, 0, 0])
    u = np.cross(y, q); u /= np.linalg.norm(u); w = np.cross(y, u); p = np.arange(seg) * 2 * np.pi / seg; R = np.outer(np.cos(p), u) + np.outer(np.sin(p), w)
    v = np.concatenate([a + R * r, b + R * r]); i = np.arange(seg); j = (i + 1) % seg
    return v, np.concatenate([R, R]), np.concatenate([np.stack([i, i + seg, j], 1), np.stack([j, i + seg, j + seg], 1)])
for e in sj:
    yol = e['yol']; m = e.get('mal') or {}
    if not e['gorunur']: continue
    if 'yazi' in e:
        v, ix = yazi(e['yazi'], e['boyut'] * e['piksel'] * .95)
        if len(ix):
            w, n = uygula(e['t'], v, np.tile([0., 0, 1], (len(v), 1))); ekle('panolar', 'yaziisik_' + e['renk'][:6], w + n * .05, n, ix)   # yazı panonun ışıklı yüzünün önünde
        continue
    if 'mesh' not in e or e['tur'] == 'MultiMeshInstance3D': continue
    kod = m.get('shader', '')
    if 'Stadyum' not in yol and 'Kulube' not in yol and 'Hakem' not in yol: continue    # top, işaret, gölge lekesi
    if 'goalwear' in kod or 'gurultu' in kod or 'h21' in kod: continue                   # çim: Unreal malzemesi
    if 'aralik' in kod: continue                                                         # ağ: aşağıda gerçek ip
    for s in e['mesh']:
        if not s['v']: continue
        v, n = uygula(e['t'], f32(s['v']).reshape(-1, 3).astype(float), f32(s['n']).reshape(-1, 3).astype(float))
        ix = ters(i32(s['i'])) if s['i'] else np.arange(len(v)).reshape(-1, 3)[:, ::-1]
        if np.linalg.det(tr(e['t'])[0]) < 0: ix = ix[:, ::-1]
        if m.get('renk') == 'e9eee5ff' and len(v) > 1000: continue                       # çizgiler çim malzemesinde
        if m.get('kose_renk') and s['c']:
            c = f32(s['c']).reshape(-1, 4)[ix[:, 0]]; h = ['%02x%02x%02x' % tuple(int(round(x * 255)) for x in q[:3]) for q in c]; h = np.array(h)
            for r in np.unique(h):
                if r == '14181b': continue      # ara kat yüzü, 20. sıranın dikeyiyle aynı düzlemde (titreme)
                ekle('tribun', 'duz_%s_90' % r, v, n, ix[h == r])
        elif 'renk1' in kod: ekle('ufak', 'bayrak', v, n, ix)
        elif len(v) == 960: ekle('cati', malad(m), v, n, ix)
        else: ekle('kulube' if 'Kulube' in yol else ('panolar' if m.get('isik') else 'ufak'), malad(m), v, n, ix)
# kale ağları: 12 cm gözlü gerçek ip
for s in (-1, 1):
    z0 = s * 52.5; gw, gh, dp = 7.32, 2.44, 2.0; X = gw / 2 + .06; a = .12
    def ip(p, q): ekle('ag', 'ip', *silindir(p, q, .0035, 4))
    n = int(round(2 * X / a))
    for k in range(n + 1):
        x = -X + 2 * X * k / n; ip((x, 0, z0 + s * dp), (x, gh * .9, z0 + s * dp)); ip((x, gh * .9, z0 + s * dp), (x, gh, z0))
    for k in range(int(gh * .9 / a) + 1): y = k * a; ip((-X, y, z0 + s * dp), (X, y, z0 + s * dp)); ip((-X, y, z0), (-X, y, z0 + s * dp)); ip((X, y, z0), (X, y, z0 + s * dp))
    for k in range(int(dp / a) + 1):
        z = k * a; y = gh - gh * .1 * z / dp; ip((-X, y, z0 + s * z), (X, y, z0 + s * z)); [ip((x, 0, z0 + s * z), (x, y, z0 + s * z)) for x in (-X, X)]
# çatı kenarı projektörleri ve ara kat ışık bandı (KM3 _cati, _fascia ölçüleri)
def halka(hx, hz, r, aralik, n=0):
    dx, dz = 2 * (hx - r), 2 * (hz - r); L = [dx, math.pi / 2 * r, dz, math.pi / 2 * r] * 2; cev = sum(L); n = n or int(cev / aralik); out = []
    for i in range(n):
        s = cev * i / n; k = 0
        while k < 7 and s > L[k]: s -= L[k]; k += 1
        if k == 0: p, d = (-hx + r + s, -hz), (0, -1)
        elif k == 2: p, d = (hx, -hz + r + s), (1, 0)
        elif k == 4: p, d = (hx - r - s, hz), (0, 1)
        elif k == 6: p, d = (-hx, hz - r - s), (-1, 0)
        else:
            m = [(hx - r, -hz + r), (hx - r, hz - r), (-hx + r, hz - r), (-hx + r, -hz + r)][(k - 1) // 2]; a = [-math.pi / 2, 0, math.pi / 2, math.pi][(k - 1) // 2] + s / r
            d = (math.cos(a), math.sin(a)); p = (m[0] + d[0] * r, m[1] + d[1] * r)
        out.append((p[0], p[1], -d[0], -d[1]))
    return out
SIRA = [((2 + 20 * .82 + 3 + (r - 20) * .82) if r >= 20 else r * .82, (1.2 + 20 * .4 + 4.2 + (r - 20) * .46) if r >= 20 else 1.2 + r * .4) for r in range(38)]
hx0, hz0, R0 = 41.0, 60.5, 10.0
def kutu(c, ic, b, mal, ob):
    y = math.atan2(ic[0], ic[1]); cs, sn = math.cos(y), math.sin(y); V8 = []; Nn = []; I = []
    for ax in range(3):
        for sg in (-1, 1):
            nn = np.zeros(3); nn[ax] = sg; u = np.zeros(3); u[(ax + 1) % 3] = 1; w = np.zeros(3); w[(ax + 2) % 3] = 1; o = len(V8)
            for a, b2 in ((-1, -1), (1, -1), (1, 1), (-1, 1)): V8.append((nn + u * a + w * b2) * np.array(b) / 2); Nn.append(nn)
            I += [[o, o + 1, o + 2], [o, o + 2, o + 3]] if sg > 0 else [[o, o + 2, o + 1], [o, o + 3, o + 2]]
    M = np.array([[cs, 0, sn], [0, 1, 0], [-sn, 0, cs]]); ekle(ob, mal, np.array(V8) @ M.T + np.array(c), np.array(Nn) @ M.T, np.array(I))
d0 = SIRA[14][0]; cy = SIRA[-1][1] + 7
for x, z, a, b in halka(hx0 + d0 + .4, hz0 + d0 + .4, R0 + d0 + .4, 3.4): kutu((x, cy - .25, z), (a, b), (1.6, .35, .5), 'isik_fff6e0_40.0', 'projektor')
for x, z, a, b in halka(hx0 + SIRA[20][0] - .3, hz0 + SIRA[20][0] - .3, R0 + SIRA[20][0] - .3, 4.0): kutu((x, (SIRA[19][1] + SIRA[20][1]) / 2, z), (a, b), (2.2, .9, .05), 'isik_ffd98a_1.6', 'projektor')
for ob, M in grup.items():
    g = Glb(); P = []
    for m, L in M.items():
        o = 0; ixs = []
        for q in L: ixs.append(q[2] + o); o += len(q[0])
        P.append((m, *(np.concatenate([q[z] for q in L]) for z in (0, 1)), np.concatenate(ixs), np.concatenate([q[3] for q in L]), None, None))
    g.dugum({'name': ob, 'mesh': g.mesh(ob, P)}); g.yaz(f'{C}/{ob}.glb'); print(ob, len(P), 'malzeme', sum(len(p[3]) for p in P), 'üçgen')

# ---------- top (1 m yarıçap birimi değil: .12 m), taraftar, çim öbeği ----------
def bm_parca(kur, mal):
    bm = bmesh.new(); kur(bm); bmesh.ops.triangulate(bm, faces=bm.faces[:]); bm.verts.index_update(); bm.normal_update()
    v = np.array([p.co[:] for p in bm.verts]); n = np.array([p.normal[:] for p in bm.verts]); ix = np.array([[q.index for q in f.verts] for f in bm.faces]); bm.free()
    return mal, v, n, ix, None, None, None
from mathutils import Matrix
g = Glb(); g.dugum({'name': 'top', 'mesh': g.mesh('top', [bm_parca(lambda b: bmesh.ops.create_icosphere(b, subdivisions=4, radius=.12), 'top')])}); g.yaz(C + '/top.glb')
def kure(b, c, r, s=(1, 1, 1), sub=1): bmesh.ops.create_icosphere(b, subdivisions=sub, radius=r, matrix=Matrix.Translation(c) @ Matrix.Diagonal((*s, 1)))
def koni(b, p, q, r0, r1, seg=6):
    p, q = Vector(p), Vector(q); d = q - p; bmesh.ops.create_cone(b, cap_ends=True, segments=seg, radius1=r0, radius2=r1, depth=d.length, matrix=Matrix.Translation((p + q) / 2) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4())
for ad, kol_ in (('taraftar_a', 0), ('taraftar_b', 1), ('taraftar_c', 2)):
    def govde(b): koni(b, (0, .42, 0), (0, .98, 0), .17, .2, 8); [koni(b, (x, .95, 0), ((x * 1.25, .66, .1), (x * 1.5, 1.3, .06), (x * .75, 1.02, .28))[kol_], .06, .05) for x in (-.2, .2)]
    def ten(b):
        kure(b, (0, 1.17, .01), .115, (.9, 1.12, 1))
        for x in (-1, 1): p = ((x * .25, .66, .1), (x * .3, 1.3, .06), (x * .15, 1.02, .28))[kol_]; q = ((x * .16, .55, .26), (x * .26, 1.58, .08), (x * .04, 1.12, .34))[kol_]; koni(b, p, q, .045, .04, 5)
    P = [bm_parca(govde, 'forma'), bm_parca(ten, 'ten'), bm_parca(lambda b: kure(b, (0, 1.215, -.02), .12, (.92, .95, 1)), 'sac'), bm_parca(lambda b: [koni(b, (x, 0, .05), (x, .45, 0), .07, .09, 5) for x in (-.09, .09)], 'pantolon')]
    g = Glb(); g.dugum({'name': ad, 'mesh': g.mesh(ad, P)}); g.yaz(f'{C}/{ad}.glb'); print(ad, sum(len(p[3]) for p in P), 'üçgen')
rng = np.random.default_rng(1923)
S = .5; nb = 420; v = []; n = []; ix = []; uv = []
for k in range(nb):
    x, z = rng.uniform(-S / 2, S / 2, 2); a = rng.uniform(0, 2 * math.pi); h = rng.uniform(.022, .036); w = .0022; eg = rng.uniform(.2, .8) * h; dx, dz = math.cos(a), math.sin(a); o = len(v)
    for t, ww in ((0, w), (.55, w * .8), (1, 0)):
        c = np.array([x + dx * eg * t * t, h * t, z + dz * eg * t * t])
        for sgn in ((-1, 1) if ww else (0,)): v.append(c + np.array([-dz, 0, dx]) * ww * sgn); n.append((dx * .25, 1, dz * .25)); uv.append((k / nb, t))
    ix += [[o, o + 1, o + 2], [o + 1, o + 3, o + 2], [o + 2, o + 3, o + 4]]
n = np.array(n, float); n /= np.linalg.norm(n, axis=1, keepdims=True)
g = Glb(); g.dugum({'name': 'cim_obek', 'mesh': g.mesh('cim_obek', [('cim', np.array(v), n, np.array(ix), np.array(uv), None, None)])}); g.yaz(C + '/cim_obek.glb')

# ---------- taraftar yerleri (KM3 düzeni) ----------
T = {}
for r, (d, h) in enumerate(SIRA):
    for x, z, a, b in halka(hx0 + d + .45, hz0 + d + .45, R0 + d + .45, .62):
        if rng.random() > .92: continue
        dep = z < -57.5 and abs(x) < 22; q = rng.random()
        renk = ('dep1' if q < .6 else 'dep2' if q < .85 else 'n%d' % rng.integers(5)) if dep else ('ev1' if q < .55 else 'ev2' if q < .8 else 'n%d' % rng.integers(5))
        T.setdefault(renk + ('_d' if dep else '_e') + '_' + 'abc'[rng.choice(3, p=(.55, .2, .25))], []).append([round(x + rng.uniform(-.08, .08), 3), round(h + .02, 3), round(z + rng.uniform(-.08, .08), 3), round(math.degrees(math.atan2(a, b)) + rng.uniform(-14, 14), 1)])
print('taraftar', sum(map(len, T.values())), len(T), 'grup')

# ---------- saha çizgileri dokusu: kırmızı = çizgi, yeşil = aşınma (alan 88 × 127 m) ----------
W, HH = 88.0, 127.0; PX = 4096; PY = 5888; y, x = np.mgrid[0:PY, 0:PX].astype(np.float32); X = (x + .5) / PX * W - W / 2; Z = (y + .5) / PY * HH - HH / 2; del x, y
c = np.zeros((PY, PX), np.float32); aa = W / PX
def d2m(d): np.maximum(c, np.clip((.06 - d) / aa + .5, 0, 1), out=c)
def cizgi(x0, z0, x1, z1): d2m(np.maximum(np.maximum(min(x0, x1) - X, X - max(x0, x1)), np.maximum(min(z0, z1) - Z, Z - max(z0, z1))) if True else 0)
def dik(x0, z0, x1, z1): cizgi(x0, z0, x1, z0); cizgi(x1, z0, x1, z1); cizgi(x0, z1, x1, z1); cizgi(x0, z0, x0, z1)
dik(-34, -52.5, 34, 52.5); cizgi(-34, 0, 34, 0); rr = np.hypot(X, Z); d2m(np.abs(rr - 9.15)); d2m(np.maximum(rr - .09, 0))
for s in (-1, 1):
    dik(-20.15, s * 52.5, 20.15, s * 36); dik(-9.16, s * 52.5, 9.16, s * 47); rp = np.hypot(X, Z - s * 41.5); d2m(np.maximum(rp - .09, 0)); d2m(np.where(np.abs(Z) < 36, np.abs(rp - 9.15), 9))
    for sx in (-1, 1): d2m(np.where((np.abs(X) < 34) & (np.abs(Z) < 52.5), np.abs(np.hypot(X - sx * 34, Z - s * 52.5) - 1), 9))
asn = np.exp(-(X / 5.5) ** 2 - ((np.abs(Z) - 49) / 5) ** 2) * .9 + np.exp(-(X ** 2 + Z ** 2) / 14) * .4
im = bpy.data.images.new('saha', PX, PY, alpha=False); im.colorspace_settings.name = 'Non-Color'
px = np.zeros((PY, PX, 4), np.float32); px[..., 0] = c; px[..., 1] = np.clip(asn, 0, 1); px[..., 3] = 1
im.pixels.foreach_set(px[::-1].ravel()); im.filepath_raw = C + '/saha.png'; im.file_format = 'PNG'; im.save()   # görüntü satırı 0 = Z en küçük

json.dump({'hz': HZ, 'kare': aj['kare'], 'gol_kare': aj['gol_kare'], 'golcu_takim': aj['golcu_takim'], 'golcu': aj.get('golcu', ''), 'kit': kj['kit'], 'kisiler': kisi_ozet, 'taraftar': T, 'nesneler': list(grup), 'projektor_y': cy,
    'kamera': H[:, :8].astype(float).round(5).tolist(), 'top': H[:, 8:15].astype(float).round(5).tolist()}, open(C + '/sahne.json', 'w'))
print('HAZIR')
