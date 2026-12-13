# Kaptan Mecit 3 — futbolcu gövdesi: Quaternius "Universal Animation Library" mankeni (CC0) KM3'ün 16 kemikli iskeletine taşınır.
# Kullanım: python3 govde.py <UAL Godot glb> <çıktı json>
# Kollar aşağı indirilir, ağırlıklar KM3 kemiklerine toplanır, köşelere forma bölgesi işlenir; tam ve hafif (seyreltilmiş) iki sürüm.
import bpy, sys, json, base64, math
import numpy as np
from mathutils import Vector, Matrix

glb, cikti = sys.argv[-2], sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
rig = bpy.data.objects['Rig']; man = bpy.data.objects['Mannequin']
for o in list(bpy.data.objects):
    if o.name not in ('Rig', 'Mannequin'): bpy.data.objects.remove(o)
rig.animation_data_clear() if rig.animation_data else None

# --- kollar aşağı (A-duruşu değil, KM3'ün dinlenme duruşu: hafif yana açık, sarkık) ---
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='POSE')
for pb in rig.pose.bones:
    pb.rotation_mode = 'QUATERNION'; pb.rotation_quaternion = (1, 0, 0, 0)
def asagi(ad, hedef):
    pb = rig.pose.bones[ad]
    bpy.context.view_layer.update()
    m = rig.matrix_world @ pb.matrix
    yon = (m.to_3x3() @ Vector((0, 1, 0))).normalized()
    q = yon.rotation_difference(Vector(hedef).normalized())
    # dünya dönüşünü kemiğin yerel uzayına çevir
    yerel = m.to_3x3().inverted() @ q.to_matrix() @ m.to_3x3()
    pb.rotation_quaternion = pb.rotation_quaternion @ yerel.to_quaternion()
    bpy.context.view_layer.update()
for s, t in (('L', 1), ('R', -1)):
    asagi('DEF-upper_arm.' + s, (t * .1, -.02, -1))
    asagi('DEF-forearm.' + s, (t * .05, -.12, -1))
bpy.ops.object.mode_set(mode='OBJECT')
bpy.context.view_layer.update()

def g(v):  # Blender (z yukarı, yüz -y) → Godot (y yukarı, yüz +z)
    return [v[0], v[2], -v[1]]
B = {}
for b in rig.pose.bones:
    B[b.name] = (rig.matrix_world @ b.head, rig.matrix_world @ b.tail)

# KM3 kemikleri: Godot'ta x<0 tarafı "L"
def taraf(bl):  # Blender .L (+x) → Godot +x → KM3 "R"
    return 'R' if bl == 'L' else 'L'
BAG = {'kok': [0, 0, 0], 'kalca': g(B['DEF-hips'][0]), 'bel': g(B['DEF-spine.001'][0]), 'gogus': g(B['DEF-spine.003'][0]),
       'boyun': g(B['DEF-neck'][0]), 'bas': g(B['DEF-head'][0])}
for s in 'LR':
    k = taraf(s)
    BAG['omuz' + k] = g(B['DEF-upper_arm.' + s][0]); BAG['dirsek' + k] = g(B['DEF-forearm.' + s][0])
    BAG['bacak' + k] = g(B['DEF-thigh.' + s][0]); BAG['diz' + k] = g(B['DEF-shin.' + s][0]); BAG['bilek' + k] = g(B['DEF-foot.' + s][0])
BAG['kalca'][2] = BAG['bel'][2] = 0.0  # gövde ekseni ortada

def esle(ad):
    if ad in ('root', 'DEF-hips'): return [('kalca', 1)]
    if ad == 'DEF-spine.001': return [('bel', 1)]
    if ad == 'DEF-spine.002': return [('bel', .5), ('gogus', .5)]
    if ad == 'DEF-spine.003': return [('gogus', 1)]
    if ad == 'DEF-neck': return [('boyun', 1)]
    if ad == 'DEF-head': return [('bas', 1)]
    s = ad[-1]; k = taraf(s) if ad[-2] == '.' else None
    if 'shoulder' in ad: return [('gogus', .6), ('omuz' + k, .4)]
    if 'upper_arm' in ad: return [('omuz' + k, 1)]
    if 'forearm' in ad or 'hand' in ad or 'f_' in ad or 'thumb' in ad: return [('dirsek' + k, 1)]
    if 'thigh' in ad: return [('bacak' + k, 1)]
    if 'shin' in ad: return [('diz' + k, 1)]
    if 'foot' in ad or 'toe' in ad: return [('bilek' + k, 1)]
    raise Exception(ad)
KEMIK = ["kok", "kalca", "bel", "gogus", "boyun", "bas", "omuzL", "dirsekL", "omuzR", "dirsekR", "bacakL", "dizL", "bilekL", "bacakR", "dizR", "bilekR"]

def bolge(bas, p):
    x, y, z = p
    # 0 forma, 1 şerit (yaka), 2 şort, 3 tozluk, 4 krampon, 5 ten, 6 saç, 7 eldiven
    if bas.startswith('omuz') or bas.startswith('dirsek'):
        return 0 if y > 1.26 else (7 if y < .92 else 5)
    if bas == 'bas': return 6 if (y > 1.752 or (z < -.035 and y > 1.64)) else 5
    if bas == 'boyun':
        return 1 if (1.475 < y < 1.53 and math.hypot(x, z + .01) < .088) else 5
    if y < .125: return 4
    if y < .44: return 3
    if y < .66: return 5
    if y < .985: return 2
    if 1.475 < y < 1.53 and math.hypot(x, z + .01) < .088: return 1
    return 0

def uret(oran):
    o = man.copy(); o.data = man.data.copy(); bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    for ob in bpy.context.selected_objects: ob.select_set(False)
    o.select_set(True)
    for md in o.modifiers:
        if md.type == 'ARMATURE': bpy.ops.object.modifier_apply(modifier=md.name)
    if oran < 1:
        d = o.modifiers.new('d', 'DECIMATE'); d.ratio = oran; bpy.ops.object.modifier_apply(modifier='d')
    me = o.data
    # bölge sınırlarında temiz kesik: yatay düzlemlerle böl (Blender z = Godot y)
    import bmesh
    bm = bmesh.new(); bm.from_mesh(me)
    for h in (.125, .44, .66, .92, .985, 1.26, 1.46, 1.53, 1.752):
        geo = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geo, plane_co=(0, 0, h), plane_no=(0, 0, 1))
    bm.to_mesh(me); bm.free()
    me.calc_loop_triangles()
    gad = {gr.index: gr.name for gr in o.vertex_groups}
    n = len(me.vertices)
    pos = np.zeros((n, 3), 'f4'); nor = np.zeros((n, 3), 'f4')
    bi = np.zeros((n, 4), 'u1'); bw = np.zeros((n, 4), 'u1'); bol = np.zeros(n, 'u1')
    mw = o.matrix_world; nm = mw.to_3x3().inverted().transposed()
    for v in me.vertices:
        p = g(mw @ v.co); pos[v.index] = p; nor[v.index] = g((nm @ v.normal).normalized())
        acc = {}
        for ge in v.groups:
            if ge.weight <= 0: continue
            for k, w in esle(gad[ge.group]): acc[k] = acc.get(k, 0) + w * ge.weight
        en = sorted(acc.items(), key=lambda t: -t[1])[:4]
        top = sum(w for _, w in en) or 1
        q = [int(round(w / top * 255)) for _, w in en]
        if q: q[0] += 255 - sum(q)
        for j, (k, w) in enumerate(en): bi[v.index, j] = KEMIK.index(k); bw[v.index, j] = q[j]
        bol[v.index] = 0
    tri = np.array([t.vertices[:] for t in me.loop_triangles], 'i4')
    # renk bölgeleri keskin olsun: üçgen çoğunluğun bölgesini alır, sınırdaki köşeler bölge başına çoğaltılır
    tb = []
    for t in tri:
        c = pos[t].mean(0)
        ag = {}
        for i in t:
            for j in range(4):
                if bw[i, j]: ag[int(bi[i, j])] = ag.get(int(bi[i, j]), 0) + int(bw[i, j])
        tb.append(bolge(KEMIK[max(ag, key=ag.get)] if ag else 'kalca', c))
    yeni = {}; sira = []
    for k, t in enumerate(tri):
        for j in range(3):
            anah = (int(t[j]), int(tb[k]))
            if anah not in yeni: yeni[anah] = len(sira); sira.append(anah)
            t[j] = yeni[anah]
    kaynak = np.array([a for a, _ in sira]); pos, nor, bi, bw = pos[kaynak], nor[kaynak], bi[kaynak], bw[kaynak]
    bol = np.array([b for _, b in sira], 'u1'); n = len(sira)
    # köşeler bölge başına çoğaltıldı; normal yumuşak kalır
    # Godot ön yüz saat yönünde: üçgen yönünü çevir
    idx = tri[:, ::-1].reshape(-1).astype('u2').copy()
    bpy.data.objects.remove(o)
    e = lambda a: base64.b64encode(a.tobytes()).decode()
    return {'n': n, 'pos': e(pos), 'nor': e(nor), 'bi': e(bi), 'bw': e(bw), 'bol': e(bol), 'idx': e(idx)}, pos, bol

tam, P, BL = uret(1.0)
hafif, _, _ = uret(.4)
# baş: merkez ve ön yüz (göz/kaş/saç yerleşimi için)
bas_v = P[((BL == 5) | (BL == 6)) & (P[:, 1] > 1.6)]
merkez = [(bas_v[:, 0].min() + bas_v[:, 0].max()) / 2, (bas_v[:, 1].min() + bas_v[:, 1].max()) / 2, (bas_v[:, 2].min() + bas_v[:, 2].max()) / 2]
gogus_y = BAG['gogus'][1]
sirt = P[(np.abs(P[:, 1] - (gogus_y + .1)) < .06) & (np.abs(P[:, 0]) < .09)]
yuz = P[(P[:, 1] > 1.70) & (P[:, 1] < 1.76) & (np.abs(np.abs(P[:, 0]) - .034) < .012)]
veri = {'kaynak': 'Quaternius Universal Animation Library (CC0 1.0) — manken; KM3 iskeletine taşındı',
        'BAG': {k: [round(float(c), 4) for c in v] for k, v in BAG.items()},
        'bas_merkez': [round(float(c), 4) for c in merkez], 'bas_ust': round(float(bas_v[:, 1].max()), 4),
        'bas_on': round(float(bas_v[:, 2].max()), 4), 'sirt_z': round(float(sirt[:, 2].min()), 4), 'goz_z': round(float(yuz[:, 2].max()), 4),
        'tam': tam, 'hafif': hafif}
json.dump(veri, open(cikti, 'w'), separators=(',', ':'))
print('BAG', veri['BAG']); print('bas', merkez, veri['bas_ust'], veri['bas_on'], 'sirt', veri['sirt_z'], 'n', tam['n'], hafif['n'])
