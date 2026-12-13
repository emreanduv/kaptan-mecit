#!/usr/bin/env python3
"""Mixamo FBX → eklem dünya konumları (npz). Blender (bpy) ile açılır, her karede kemik başları okunur.
Eksen: Blender Z-yukarı → bizim Y-yukarı (x, z, -y); metre. Adlar CMU BVH adlarına çevrilir (donustur.py'nin aktarımı aynen kullanılır).
Kullanım: python3 mixamo_cikar.py <fbx> <çıktı.npz>"""
import sys, numpy as np, bpy
fbx, cik = sys.argv[1], sys.argv[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=fbx, automatic_bone_orientation=False)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
ESLE = {'Hips': 'Hips', 'Spine': 'Spine', 'Spine1': 'Spine2', 'Neck1': 'Neck', 'Head': 'Head',
        'LeftArm': 'LeftArm', 'LeftForeArm': 'LeftForeArm', 'LeftHand': 'LeftHand',
        'RightArm': 'RightArm', 'RightForeArm': 'RightForeArm', 'RightHand': 'RightHand',
        'LeftUpLeg': 'LeftUpLeg', 'LeftLeg': 'LeftLeg', 'LeftFoot': 'LeftFoot', 'LeftToeBase': 'LeftToeBase',
        'RightUpLeg': 'RightUpLeg', 'RightLeg': 'RightLeg', 'RightFoot': 'RightFoot', 'RightToeBase': 'RightToeBase'}
on = next(b.name.split(':')[0] + ':' for b in arm.pose.bones if ':' in b.name) if any(':' in b.name for b in arm.pose.bones) else ''
act = arm.animation_data.action if arm.animation_data else None
f0, f1 = (int(act.frame_range[0]), int(act.frame_range[1])) if act else (1, 1)
sc = bpy.context.scene; fps = sc.render.fps / sc.render.fps_base
adlar = list(ESLE) + ['Head_uc']
P = np.zeros((f1 - f0 + 1, len(adlar), 3))
M = arm.matrix_world
for i, f in enumerate(range(f0, f1 + 1)):
    sc.frame_set(f)
    for j, a in enumerate(adlar):
        if a == 'Head_uc':
            b = arm.pose.bones[on + 'Head']; v = M @ b.tail
        else:
            v = M @ arm.pose.bones[on + ESLE[a]].head
        P[i, j] = (v.x, v.z, -v.y)
np.savez(cik, P=P, adlar=np.array(adlar), fps=fps)
print('kare', len(P), 'fps', fps, 'kalça y', P[:, 0, 1].min().round(3), P[:, 0, 1].max().round(3))
