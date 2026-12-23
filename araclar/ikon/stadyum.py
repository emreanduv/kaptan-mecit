# Kaptan Mecit / Champion Battle Manager uygulama simgesi (G153): Blender/Cycles gece stadyumu. Çalıştırma: python3 araclar/ikon/stadyum.py -- cikti.png 1024 80 km|cbm  (pip bpy); sonra projektörlere hafif parlama eklenir.
import bpy, bmesh, math, sys, os, mathutils, random
from math import radians as R
A=sys.argv[sys.argv.index('--')+1:]; OUT,RES,SMP,MOD=A[0],int(A[1]),int(A[2]),A[3]   # MOD: km | cbm
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
def M(ad,renk,purz=.5,metal=0.,es=0.,ec=None):
    m=bpy.data.materials.new(ad); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*renk,1); b.inputs['Roughness'].default_value=purz; b.inputs['Metallic'].default_value=metal
    if es: b.inputs['Emission Color'].default_value=(*(ec or renk),1); b.inputs['Emission Strength'].default_value=es
    return m
def obj(me,ad,mat=None):
    o=bpy.data.objects.new(ad,me); sc.collection.objects.link(o)
    if mat: me.materials.append(mat)
    return o
# --- top: kesik ikosahedron (12 beşgen siyah, 20 altıgen beyaz), küreye şişirilmiş
bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=0,radius=1.0)
bmesh.ops.bevel(bm,geom=list(bm.verts),offset=1/3,offset_type='PERCENT',affect='VERTICES') if False else None
bmesh.ops.bevel(bm,geom=list(bm.verts),offset=33.3333,offset_type='PERCENT',segments=1,affect='VERTICES')
for f in bm.faces: f.material_index=1 if len(f.verts)==5 else 0
bmesh.ops.subdivide_edges(bm,edges=list(bm.edges),cuts=6,use_grid_fill=True)
for v in bm.verts: v.co=v.co.normalized()*0.11
me=bpy.data.meshes.new('top'); bm.to_mesh(me)
for p in me.polygons: p.use_smooth=True
top=obj(me,'top'); me.materials.append(M('beyaz',(0.85,0.85,0.83),.35)); me.materials.append(M('siyah',(0.02,0.02,0.025),.4))
md=top.modifiers.new('k','BEVEL') ; md.width=0.0
# dikiş çizgisi hissi: hafif kabartma için solidify yok; normal yeter
# --- saha: çim şeritleri
cim=M('cim',(0.05,0.22,0.04),.85); nt=cim.node_tree
tc=nt.nodes.new('ShaderNodeTexCoord'); sep=nt.nodes.new('ShaderNodeSeparateXYZ'); mt=nt.nodes.new('ShaderNodeMath'); mt.operation='MULTIPLY'; mt.inputs[1].default_value=1/6.0
fl=nt.nodes.new('ShaderNodeMath'); fl.operation='FLOOR'; md2=nt.nodes.new('ShaderNodeMath'); md2.operation='MODULO'; md2.inputs[1].default_value=2
mx=nt.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.inputs[6].default_value=(0.045,0.20,0.035,1); mx.inputs[7].default_value=(0.075,0.30,0.055,1)
nz=nt.nodes.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=9000; nz.inputs['Detail'].default_value=4; bp=nt.nodes.new('ShaderNodeBump'); bp.inputs['Strength'].default_value=0.6
nz2=nt.nodes.new('ShaderNodeTexNoise'); nz2.inputs['Scale'].default_value=120
L=nt.links; L.new(tc.outputs['Object'],sep.inputs[0]); L.new(sep.outputs['Y'],mt.inputs[0]); L.new(mt.outputs[0],fl.inputs[0]); L.new(fl.outputs[0],md2.inputs[0]); L.new(md2.outputs[0],mx.inputs[0])
L.new(mx.outputs[2],nt.nodes['Principled BSDF'].inputs['Base Color']); L.new(nz.outputs['Fac'],bp.inputs['Height']); L.new(tc.outputs['Object'],nz.inputs['Vector']); L.new(bp.outputs['Normal'],nt.nodes['Principled BSDF'].inputs['Normal'])
bpy.ops.mesh.primitive_plane_add(size=1,location=(0,0,0)); s=bpy.context.object; s.scale=(80,120,1); s.data.materials.append(cim)
cz=M('cizgi',(0.9,0.9,0.88),.6)
def cizgi(x0,y0,x1,y1,w=.12):
    bpy.ops.mesh.primitive_plane_add(size=1,location=((x0+x1)/2,(y0+y1)/2,.004)); o=bpy.context.object
    o.scale=(max(abs(x1-x0),w),max(abs(y1-y0),w),1); o.data.materials.append(cz)
W,H=34,52.5
for a in (( -W,-H,W,-H),(-W,H,W,H),(-W,-H,-W,H),(W,-H,W,H),(-W,0,W,0)): cizgi(*a)
bm=bmesh.new()
for k in range(96):
    a=2*math.pi*k/96; b=2*math.pi*(k+1)/96
    for r0,r1 in ((9.07,9.19),):
        vs=[bm.verts.new((r0*math.cos(a),r0*math.sin(a),.005)),bm.verts.new((r1*math.cos(a),r1*math.sin(a),.005)),bm.verts.new((r1*math.cos(b),r1*math.sin(b),.005)),bm.verts.new((r0*math.cos(b),r0*math.sin(b),.005))]
        bm.faces.new(vs)
me=bpy.data.meshes.new('daire'); bm.to_mesh(me); obj(me,'daire',cz)
bpy.ops.mesh.primitive_cylinder_add(radius=.15,depth=.01,location=(0,0,.005)); bpy.context.object.data.materials.append(cz)
for sgn in (-1,1):
    yy=sgn*H; d=-sgn
    cizgi(-20.16,yy+d*16.5,20.16,yy+d*16.5); cizgi(-20.16,yy,-20.16,yy+d*16.5); cizgi(20.16,yy,20.16,yy+d*16.5)
    cizgi(-9.16,yy+d*5.5,9.16,yy+d*5.5); cizgi(-9.16,yy,-9.16,yy+d*5.5); cizgi(9.16,yy,9.16,yy+d*5.5)
    # kale
    km=M('kale',(0.92,0.92,0.92),.3)
    for x in (-3.66,3.66):
        bpy.ops.mesh.primitive_cylinder_add(radius=.06,depth=2.44,location=(x,yy,1.22)); bpy.context.object.data.materials.append(km)
    bpy.ops.mesh.primitive_cylinder_add(radius=.06,depth=7.44,location=(0,yy,2.44),rotation=(0,R(90),0)); bpy.context.object.data.materials.append(km)

# file (ağ): kalelerin arkasına tel örgü
ag=M('ag',(0.95,0.95,0.95),.6)
for sgn in (-1,1):
    yy=sgn*H
    for (sx,sy,sz,lx,ly,lz,rx) in ((7.32,2.44,1,0,yy+sgn*1.6,1.22,90),):
        bpy.ops.mesh.primitive_grid_add(x_subdivisions=60,y_subdivisions=20,size=1,location=(0,yy+sgn*1.8,1.22),rotation=(R(90),0,0))
        o=bpy.context.object; o.scale=(7.32,2.44,1)
        w=o.modifiers.new('w','WIREFRAME'); w.thickness=0.012; o.data.materials.append(ag)
    for x in (-3.66,3.66):
        bpy.ops.mesh.primitive_grid_add(x_subdivisions=15,y_subdivisions=20,size=1,location=(x,yy+sgn*0.9,1.22),rotation=(R(90),0,R(90)))
        o=bpy.context.object; o.scale=(1.8,2.44,1); w=o.modifiers.new('w','WIREFRAME'); w.thickness=0.012; o.data.materials.append(ag)
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=60,y_subdivisions=15,size=1,location=(0,yy+sgn*0.9,2.44))
    o=bpy.context.object; o.scale=(7.32,1.8,1); w=o.modifiers.new('w','WIREFRAME'); w.thickness=0.012; o.data.materials.append(ag)
# oyuncular (diziliş): kırmızı 4-3-3 ve beyaz 4-4-2
def oyuncu(x,y,renk):
    bpy.ops.mesh.primitive_cylinder_add(radius=.28,depth=1.15,location=(x,y,.58)); o=bpy.context.object; o.data.materials.append(renk)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.15,location=(x,y,1.35)); bpy.context.object.data.materials.append(M('ten',(0.55,0.38,0.27),.6))
    bpy.ops.mesh.primitive_cylinder_add(radius=.3,depth=.55,location=(x,y,.95)); bpy.context.object.data.materials.append(renk)
if False:
    kr=M('kirmizi',(0.65,0.02,0.02),.55); by=M('beyazf',(0.88,0.88,0.9),.55)
    for x,y in [(0,-50),(-24,-34),(-9,-37),(9,-37),(24,-34),(-14,-20),(0,-24),(14,-20),(-22,-6),(0,-3),(22,-6)]: oyuncu(x,y,kr)
    for x,y in [(0,50),(-24,34),(-9,37),(9,37),(24,34),(-24,18),(-8,20),(8,20),(24,18),(-7,6),(7,6)]: oyuncu(x,y,by)

# --- tribün: eğimli halka, renkli koltuk gürültüsü, seyirci ışıkları
tb=M('tribun',(0.08,0.09,0.11),.8); n2=tb.node_tree; P=n2.nodes['Principled BSDF']
vn=n2.nodes.new('ShaderNodeTexVoronoi'); vn.inputs['Scale'].default_value=420
cr=n2.nodes.new('ShaderNodeValToRGB'); cr.color_ramp.elements[0].color=(0.02,0.025,0.04,1); cr.color_ramp.elements[1].color=(0.22,0.05,0.06,1)
cr.color_ramp.elements[1].color=(0.30,0.06,0.07,1)
n2.links.new(vn.outputs['Color'],cr.inputs['Fac']); n2.links.new(cr.outputs['Color'],P.inputs['Base Color'])
v2=n2.nodes.new('ShaderNodeTexVoronoi'); v2.inputs['Scale'].default_value=320
c2=n2.nodes.new('ShaderNodeValToRGB'); c2.color_ramp.interpolation='CONSTANT'; c2.color_ramp.elements[0].color=(0,0,0,1); c2.color_ramp.elements[1].position=0.972; c2.color_ramp.elements[1].color=(1,0.95,0.85,1)
n2.links.new(v2.outputs['Color'],c2.inputs['Fac']); n2.links.new(c2.outputs['Color'],P.inputs['Emission Color']); P.inputs['Emission Strength'].default_value=10
bm=bmesh.new(); seg=120
def nokta(t,r,z):
    a=2*math.pi*t; return (r*math.cos(a)*1.0*(W+14)/ (W+14), r*math.sin(a), z)
rows=[]
for i in range(7):
    ring=[]
    for k in range(seg):
        a=2*math.pi*k/seg; sx=(W+8+i*5)*math.cos(a); sy=(H+10+i*5)*math.sin(a)
        ring.append(bm.verts.new((sx,sy,1.5+i*4.2)))
    rows.append(ring)
for a,b in zip(rows,rows[1:]):
    for k in range(seg): bm.faces.new((a[k],a[(k+1)%seg],b[(k+1)%seg],b[k]))
me=bpy.data.meshes.new('trib'); bm.to_mesh(me); obj(me,'trib',tb)
# çatı ve projektör direkleri
cat=M('cati',(0.12,0.13,0.15),.5,.6)
bm=bmesh.new(); r1=[];r2=[]
for k in range(seg):
    a=2*math.pi*k/seg; r1.append(bm.verts.new(((W+38)*math.cos(a),(H+40)*math.sin(a),30))); r2.append(bm.verts.new(((W+22)*math.cos(a),(H+24)*math.sin(a),33)))
for k in range(seg): bm.faces.new((r1[k],r1[(k+1)%seg],r2[(k+1)%seg],r2[k]))
me=bpy.data.meshes.new('cati'); bm.to_mesh(me); obj(me,'cati',cat)
lamba=M('lamba',(1,1,1),.2,es=60.,ec=(1.0,0.97,0.9))
for k in range(seg):
    if k%3: continue
    a=2*math.pi*k/seg; x=(W+22.3)*math.cos(a); y=(H+24.3)*math.sin(a)
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,32.6)); o=bpy.context.object; o.scale=(1.6,1.6,.5); o.data.materials.append(lamba)
for k in range(0,seg,10):
    a=2*math.pi*k/seg
    bpy.ops.object.light_add(type='SPOT',location=((W+22)*math.cos(a),(H+24)*math.sin(a),32))
    l=bpy.context.object; l.data.energy=float(os.environ.get('SPOT','45000')); l.data.spot_size=R(70); l.data.color=(1,.97,.92); l.data.shadow_soft_size=1.5
    l.rotation_euler=(mathutils.Vector((0,0,0))-l.location).to_track_quat('-Z','Y').to_euler()

if MOD=='cbm':
    # taktik tahtası: sahanın yanında, kenar çizgisinde masa üstünde; arkada gece stadyumu
    tx,ty,tz=W+2.0,-8.0,1.0
    tah=M('tahta',(0.02,0.16,0.07),.45)
    bpy.ops.mesh.primitive_cube_add(size=1,location=(tx,ty,tz)); b=bpy.context.object; b.scale=(0.9,1.3,0.03); b.data.materials.append(tah)
    bv=b.modifiers.new('b','BEVEL'); bv.width=.01; bv.segments=3
    cer=M('cerceve',(0.75,0.77,0.8),.25,1.)
    bpy.ops.mesh.primitive_cube_add(size=1,location=(tx,ty,tz-0.012)); c=bpy.context.object; c.scale=(0.95,1.35,0.03); c.data.materials.append(cer)
    tc_=M('tebesir',(0.92,0.92,0.9),.7)
    def tl(x0,y0,x1,y1):
        bpy.ops.mesh.primitive_cube_add(size=1,location=(tx+(x0+x1)/2,ty+(y0+y1)/2,tz+0.016)); o=bpy.context.object
        o.scale=(max(abs(x1-x0),.006),max(abs(y1-y0),.006),.001); o.data.materials.append(tc_)
    w,h=.38,.58
    for a in ((-w,-h,w,-h),(-w,h,w,h),(-w,-h,-w,h),(w,-h,w,h),(-w,0,w,0),(-.17,-h,-.17,-h+.17),(.17,-h,.17,-h+.17),(-.17,-h+.17,.17,-h+.17),(-.17,h,-.17,h-.17),(.17,h,.17,h-.17),(-.17,h-.17,.17,h-.17)): tl(*a)
    bm=bmesh.new()
    for k in range(64):
        a=2*math.pi*k/64; b2=2*math.pi*(k+1)/64; r0,r1=.098,.104
        bm.faces.new([bm.verts.new((tx+r0*math.cos(a),ty+r0*math.sin(a),tz+.017)),bm.verts.new((tx+r1*math.cos(a),ty+r1*math.sin(a),tz+.017)),bm.verts.new((tx+r1*math.cos(b2),ty+r1*math.sin(b2),tz+.017)),bm.verts.new((tx+r0*math.cos(b2),ty+r0*math.sin(b2),tz+.017))])
    me=bpy.data.meshes.new('td'); bm.to_mesh(me); obj(me,'td',tc_)
    kr=M('kirmizi',(0.62,0.02,0.03),.3,.1); by=M('beyazf',(0.9,0.9,0.92),.3)
    def pul(x,y,m):
        bpy.ops.mesh.primitive_cylinder_add(radius=.032,depth=.016,location=(tx+x,ty+y,tz+.024)); o=bpy.context.object; o.data.materials.append(m)
        bv=o.modifiers.new('b','BEVEL'); bv.width=.004; bv.segments=3
    for x,y in [(0,-.53),(-.27,-.36),(-.1,-.4),(.1,-.4),(.27,-.36),(-.18,-.2),(0,-.24),(.18,-.2),(-.26,-.06),(0,-.04),(.26,-.06)]: pul(x,y,kr)
    for x,y in [(0,.53),(-.27,.36),(-.1,.4),(.1,.4),(.27,.36),(-.27,.2),(-.09,.22),(.09,.22),(.27,.2),(-.08,.08),(.08,.08)]: pul(x,y,by)
    # ok çizgileri (kırmızı tebeşir)
    ok=M('ok',(0.85,0.12,0.1),.6)
    for (x0,y0,x1,y1) in ((0,-.24,.12,-.02),(-.18,-.2,-.3,.05),(.18,-.2,.3,.08)):
        bpy.ops.mesh.primitive_cube_add(size=1,location=(tx+(x0+x1)/2,ty+(y0+y1)/2,tz+.0165)); o=bpy.context.object
        L_=math.hypot(x1-x0,y1-y0); o.scale=(.008,L_,.001); o.rotation_euler=(0,0,math.atan2(-(x1-x0),(y1-y0))); o.data.materials.append(ok)
    top.location=(tx-.62,ty+.62,tz+.0); top.scale=(1,1,1)
    bpy.ops.mesh.primitive_cube_add(size=1,location=(tx,ty,tz/2-0.03)); d=bpy.context.object; d.scale=(1.1,1.6,tz-.06); d.data.materials.append(M('masa',(0.06,0.06,0.07),.6))
    top.location=(tx+0.12,ty+0.72,0.94+0.0825); top.scale=(.75,.75,.75)
    bpy.ops.object.light_add(type='AREA',location=(tx-1.2,ty-1.6,tz+1.8)); f=bpy.context.object; f.data.energy=140; f.data.size=1.0; f.data.color=(1,.85,.65)
    f.rotation_euler=(mathutils.Vector((tx,ty,tz))-f.location).to_track_quat('-Z','Y').to_euler()

# gece göğü
sc.world=bpy.data.worlds.new('g'); sc.world.use_nodes=True; wn=sc.world.node_tree; bg=wn.nodes['Background']
gr=wn.nodes.new('ShaderNodeTexGradient'); tc2=wn.nodes.new('ShaderNodeTexCoord'); mp=wn.nodes.new('ShaderNodeMapping'); mp.inputs['Rotation'].default_value=(0,R(-90),0)
cr2=wn.nodes.new('ShaderNodeValToRGB'); cr2.color_ramp.elements[0].color=(0.10,0.07,0.12,1); cr2.color_ramp.elements[1].color=(0.005,0.01,0.03,1)
wn.links.new(tc2.outputs['Generated'],mp.inputs['Vector']); wn.links.new(mp.outputs['Vector'],gr.inputs['Vector']); wn.links.new(gr.outputs['Fac'],cr2.inputs['Fac']); wn.links.new(cr2.outputs['Color'],bg.inputs['Color'])
bg.inputs['Strength'].default_value=1.0
# kamera ve top yeri
if MOD=='km':
    top.location=(0.05,-47.0,0.11); top.rotation_euler=(R(20),R(35),R(10))
    cam_loc=mathutils.Vector((0.16,-46.05,0.16)); hedef=mathutils.Vector((-0.2,-52.5,2.45)); lens=32; fst=1.6
    bpy.ops.object.light_add(type='AREA',location=(1.2,-45.4,1.0)); f=bpy.context.object; f.data.energy=6; f.data.size=1.2
    f.rotation_euler=(top.location-f.location).to_track_quat('-Z','Y').to_euler()
else:
    cam_loc=mathutils.Vector((W+2.0+0.62,-8.0-1.25,1.0+0.78)); hedef=mathutils.Vector((W+2.0-0.35,-8.0+0.75,1.25)); lens=30; fst=2.4
bpy.ops.object.camera_add(location=cam_loc); cam=bpy.context.object; sc.camera=cam; cam.data.lens=lens
cam.rotation_euler=(hedef-cam_loc).to_track_quat('-Z','Y').to_euler()
cam.data.dof.use_dof=True; cam.data.dof.focus_object=top if MOD=='km' else None
if MOD=='cbm': cam.data.dof.focus_distance=(mathutils.Vector((W+2.0,-8.0,1.0))-cam_loc).length; cam.data.dof.aperture_fstop=fst
sc.render.engine='CYCLES'; sc.cycles.samples=SMP; sc.cycles.use_denoising=True
sc.render.resolution_x=sc.render.resolution_y=RES
sc.view_settings.view_transform='AgX'
try: sc.view_settings.look='AgX - Punchy'
except Exception: pass
sc.use_nodes=True
try:
    nt3=sc.node_tree; rl=nt3.nodes.new('CompositorNodeRLayers'); gl=nt3.nodes.new('CompositorNodeGlare'); co=[n for n in nt3.nodes if n.bl_idname=='CompositorNodeComposite']
    co=co[0] if co else nt3.nodes.new('CompositorNodeComposite')
    try: gl.glare_type='FOG_GLOW'
    except Exception: pass
    try: gl.threshold=1.2; gl.size=8
    except Exception: pass
    nt3.links.new(rl.outputs['Image'],gl.inputs[0]); nt3.links.new(gl.outputs[0],co.inputs[0])
except Exception as e: print('kompozit',e)
sc.render.filepath=OUT; bpy.ops.render.render(write_still=True)
