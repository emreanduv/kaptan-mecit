# 2. adım: malzemeler, stadyum, ışık, taraftar, oyuncular ve sekans → /Game/KM/Mac + /Game/KM/Atak (al.py'den sonra).
# Eksen: Godot (x, y yukarı, z) metre → Unreal (x, z, y) cm.
import unreal, os, json, math, time
T0 = time.time(); V = os.environ['KM_VERI']; J = json.load(open(V + '/sahne.json'))
el = unreal.EditorAssetLibrary; ml = unreal.MaterialEditingLibrary; at = unreal.AssetToolsHelpers.get_asset_tools()
log = lambda s: unreal.log_warning('KM: %.0f sn %s' % (time.time() - T0, s))
vec = lambda p: unreal.Vector(p[0] * 100, p[2] * 100, p[1] * 100)
def quat(q): return unreal.Quat(-q[0], -q[2], -q[1], q[3])
def lin(h): f = lambda c: c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4; return unreal.LinearColor(*[f(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)], 1)

def bul(ad, sinif=unreal.StaticMesh, kok='Sahne'):
    for y in el.list_assets(f'/Game/KM/{kok}/{ad}', True):
        a = el.load_asset(y)
        if isinstance(a, sinif): return a
    raise RuntimeError('yok: ' + ad)
# ---------- malzemeler ----------
MP = unreal.MaterialProperty
def malzeme(ad, kod, girdi=(), par=(), skal=(), cikti=(('puruz', 1),), ozellik=None, wpo=None):
    """Custom HLSL: float3 renk döner; ek çıktılar: puruz, isik, normal, parlak. girdi: (ad, ifade sınıfı)"""
    y = '/Game/KM/M/' + ad
    if el.does_asset_exist(y): el.delete_asset(y)
    m = at.create_asset(ad, '/Game/KM/M', unreal.Material, unreal.MaterialFactoryNew())
    for k, v in {'used_with_nanite': True, **(ozellik or {})}.items(): m.set_editor_property(k, v)
    def ozel(kod, tip, ek, yy):
        c = ml.create_material_expression(m, unreal.MaterialExpressionCustom, -400, yy); c.set_editor_property('code', kod); c.set_editor_property('output_type', tip)
        G = [g[0] for g in girdi] + [p[0] for p in par] + [s[0] for s in skal]; L = []
        for g in G: i = unreal.CustomInput(); i.set_editor_property('input_name', g); L.append(i)
        c.set_editor_property('inputs', L)
        O = []
        for a, n in ek: o = unreal.CustomOutput(); o.set_editor_property('output_name', a); o.set_editor_property('output_type', getattr(unreal.CustomMaterialOutputType, 'CMOT_FLOAT%d' % n)); O.append(o)
        c.set_editor_property('additional_outputs', O)
        for g in G: ml.connect_material_expressions(D[g][0], D[g][1], c, g)
        return c
    D = {}; yy = -300
    for g in girdi:
        e = ml.create_material_expression(m, getattr(unreal, 'MaterialExpression' + g[1]), -900, yy); yy += 120
        for k, v in (g[2] if len(g) > 2 else {}).items(): e.set_editor_property(k, v)
        if g[1] == 'PreSkinnedPosition':      # yalnız köşe gölgelendiricide okunur: piksele taşı
            vi = ml.create_material_expression(m, unreal.MaterialExpressionVertexInterpolator, -700, yy); ml.connect_material_expressions(e, '', vi, ''); e = vi
        D[g[0]] = (e, g[3] if len(g) > 3 else '')
    for a, v in par: e = ml.create_material_expression(m, unreal.MaterialExpressionVectorParameter, -900, yy); e.set_editor_property('parameter_name', a); e.set_editor_property('default_value', v); D[a] = (e, ''); yy += 150
    for a, v in skal: e = ml.create_material_expression(m, unreal.MaterialExpressionScalarParameter, -900, yy); e.set_editor_property('parameter_name', a); e.set_editor_property('default_value', v); D[a] = (e, ''); yy += 90
    F3 = unreal.CustomMaterialOutputType.CMOT_FLOAT3
    c = ozel(kod, F3, cikti, 0)
    unlit = (ozellik or {}).get('shading_model') == unreal.MaterialShadingModel.MSM_UNLIT
    ml.connect_material_property(c, 'return' if cikti else '', MP.MP_EMISSIVE_COLOR if unlit else MP.MP_BASE_COLOR)
    hedef = {'puruz': MP.MP_ROUGHNESS, 'isik': MP.MP_EMISSIVE_COLOR, 'normal': MP.MP_NORMAL, 'parlak': MP.MP_SPECULAR, 'alt': MP.MP_SUBSURFACE_COLOR, 'saydam': MP.MP_OPACITY, 'ao': MP.MP_AMBIENT_OCCLUSION}
    for a, n in cikti:
        if not ml.connect_material_property(c, a, hedef[a]): log('BAĞLANMADI %s.%s' % (ad, a))
    if wpo: w = ozel(wpo, F3, (), 500); ml.connect_material_property(w, '', MP.MP_WORLD_POSITION_OFFSET)
    ml.recompile_material(m); el.save_loaded_asset(m); return m
GR = '''struct K{ float h(float2 p){ p=frac(p*float2(123.34,456.21)); p+=dot(p,p+45.32); return frac(p.x*p.y);} 
float g(float2 p){ float2 i=floor(p),f=frac(p); f=f*f*(3-2*f); return lerp(lerp(h(i),h(i+float2(1,0)),f.x),lerp(h(i+float2(0,1)),h(i+1),f.x),f.y);} 
float g3(float3 p){ return g(p.xy+p.z*17.3)*.5+g(p.yz+p.x*11.1)*.5; } }; K k;\n'''
DUNYA = ('WP', 'WorldPosition'); UN = unreal.MaterialShadingModel.MSM_UNLIT
CIM = GR + '''float2 w=WP.xy*.01; float s=fmod(floor((w.y+52.5)/(105.0/18))+36,2); float s2=fmod(floor((w.x+34)/8.5)+36,2);
bool ic=abs(w.x)<34.0&&abs(w.y)<52.5; if(!ic){s=.35;s2=.5;}
float2 bk=normalize(KB.xy+1e-4); float yon=(s>.5?1:-1)*bk.y*.55+(s2>.5?1:-1)*bk.x*.35;   // biçme yönü: ışığı kameraya göre açık/koyu yansıtır
float n=k.g(w*.35)*.5+k.g(w*2.3)*.3+k.g(w*9)*.2; float ince=k.g(w*float2(95,60))*.6+k.g(w*190)*.4;
float3 c=lerp(float3(.022,.074,.012),float3(.036,.112,.018),s*.75+s2*.12); c*=1+yon*.26; c*=.76+.46*n; c*=lerp(1,.62+.76*ince,Y);
c=lerp(c,c*float3(1.35,1.05,.6),saturate(k.g(w*.9+7)*1.6-1.0)*.5);
float as=saturate(M.g*(.5+n)); c=lerp(c,float3(.105,.078,.040)*(.7+.6*ince),as*.75);
'''
cizgi = 'float ciz=smoothstep(.25,.75,M.r)*(.78+.22*k.g(w*45)); c=lerp(c,float3(.72,.74,.70),ciz);'
tex = el.load_asset('/Game/KM/Sahne/saha/saha'); tex.set_editor_property('srgb', False); tex.set_editor_property('compression_settings', unreal.TextureCompressionSettings.TC_MASKS); tex.set_editor_property('max_texture_size', 0); el.save_loaded_asset(tex)
def saha_uv(m, ad): pass
UVKOD = 'float3 M=Texture2DSample(SAHA,SAHASampler,float2((WP.x*.01+44)/88,(WP.y*.01+63.5)/127)).rgb;\n'
SAHA = ('SAHA', 'TextureObject', {'texture': tex, 'sampler_type': unreal.MaterialSamplerType.SAMPLERTYPE_MASKS})
KB = ('KB', 'CameraVectorWS')
M = {}
M['cim'] = malzeme('M_Cim', UVKOD + CIM + cizgi + '''puruz=lerp(.78,.9,as); parlak=.22; float e=.012; float2 q=w*70;
float hx=k.g(q+float2(.5,0))-k.g(q-float2(.5,0)), hy=k.g(q+float2(0,.5))-k.g(q-float2(0,.5)); normal=normalize(float3(-hx*.55*Y,-hy*.55*Y+(s>.5?.10:-.10),1)); return c;''', [DUNYA, KB, SAHA], skal=[('Y', 1.0)], cikti=(('puruz', 1), ('parlak', 1), ('normal', 3)))
M['obek'] = malzeme('M_CimObek', UVKOD + 'float Y=0;' + CIM + cizgi + 'float t=UV.y; c*=lerp(.42,1.5,t); c*=.8+.4*k.h(floor(UV.xx*420)+floor(w*2)); puruz=.62; parlak=.3; alt=c*float3(1.2,1.5,.5)*.6; return c;', [DUNYA, KB, SAHA, ('UV', 'TextureCoordinate')], cikti=(('puruz', 1), ('parlak', 1), ('alt', 3)),
    ozellik={'shading_model': unreal.MaterialShadingModel.MSM_TWO_SIDED_FOLIAGE, 'two_sided': True, 'used_with_instanced_static_meshes': True, 'used_with_nanite': True})
IS = {'used_with_skeletal_mesh': True, 'two_sided': True}
PS = ('P', 'PreSkinnedPosition')
# kumaş: göz göz dokuma, gövdeye göre akan kırışıklık, omuzda çizgi
M['kumas'] = malzeme('M_Kumas', GR + '''float3 p=P; float a=k.g3(p*float3(.16,.16,.055)+T)*.6+k.g3(p*float3(.38,.38,.14))*.4; float e=.6;
float ax=k.g3((p+float3(e,0,0))*float3(.16,.16,.055)+T)*.6+k.g3((p+float3(e,0,0))*float3(.38,.38,.14))*.4, az=k.g3((p+float3(0,0,e))*float3(.16,.16,.055)+T)*.6+k.g3((p+float3(0,0,e))*float3(.38,.38,.14))*.4;
normal=normalize(float3((a-ax)*KIR,(a-az)*KIR,1)); float d=.5+.5*sin(p.x*21)*sin(p.z*21); puruz=.66+.12*d; return Renk.rgb*(.80+.28*a)*(.93+.09*d);''',
    [PS], [('Renk', lin('a90432'))], [('T', 0.0), ('KIR', 2.6)], (('normal', 3), ('puruz', 1)), IS)
M['ten'] = malzeme('M_Ten', GR + '''float n=k.g3(P*.9)*.5+k.g3(P*3.1)*.5; float yz=saturate((P.z-150)/10); puruz=.44+.16*n; float3 c=Renk.rgb*(.86+.22*n);
c=lerp(c,c*float3(1.1,.9,.85),yz*saturate(1-abs(P.z-166)/5)*.5); parlak=.42; return c;''', [PS], [('Renk', lin('cca27d'))], cikti=(('puruz', 1), ('parlak', 1)), ozellik=IS)
M['sac'] = malzeme('M_Sac', GR + 'float n=k.g(float2(atan2(P.x,P.y)*26,P.z*.35)); puruz=.48+.2*n; return Renk.rgb*(.55+.8*n);', [PS], [('Renk', lin('2a1a10'))], ozellik=IS)
M['duz'] = malzeme('M_Duz', GR + 'float n=k.g(WP.xy*.013+WP.z*.02); puruz=Puruz*(.9+.2*n); return Renk.rgb*(.85+.25*n);', [DUNYA], [('Renk', lin('888888'))], [('Puruz', .8)], ozellik=IS)
M['isik'] = malzeme('M_Isik', 'return Renk.rgb*Guc;', (), [('Renk', lin('ffffff'))], [('Guc', 500.0)], (), {'shading_model': UN, 'two_sided': True})
# LED pano: yakından nokta nokta diyot, uzaktan düz ışık
M['led'] = malzeme('M_Led', 'float2 q=frac(float2(WP.x+WP.y,WP.z)/2.0)-.5; float f=saturate(1-(PD-900)/2200); float d=lerp(1,smoothstep(.5,.18,length(q))*1.9,f); return Renk.rgb*Guc*d;', [DUNYA, ('PD', 'PixelDepth')], [('Renk', lin('ffffff'))], [('Guc', 300.0)], (), {'shading_model': UN, 'two_sided': True})
M['cam'] = malzeme('M_Cam', 'puruz=.08; saydam=.22; return Renk.rgb*.4;', (), [('Renk', lin('cfe3f0'))], cikti=(('puruz', 1), ('saydam', 1)), ozellik={'blend_mode': unreal.BlendMode.BLEND_TRANSLUCENT, 'two_sided': True, 'translucency_lighting_mode': unreal.TranslucencyLightingMode.TLM_SURFACE})
M['top'] = malzeme('M_Top', '''float3 n=normalize(P); float g=1.618034; const float3 V[6]={float3(0,1,g),float3(0,-1,g),float3(1,g,0),float3(-1,g,0),float3(g,0,1),float3(-g,0,1)}; float e=0,i2=0;
for(int i=0;i<6;i++){float d=abs(dot(n,normalize(V[i]))); if(d>e){i2=e;e=d;} else i2=max(i2,d);} float bes=smoothstep(.925,.932,e); float dik=saturate(1-abs(e-.928)/.012); puruz=.32; return lerp(float3(.83,.84,.85),float3(.02,.025,.05),bes)*(1-.4*dik);''', [('P', 'LocalPosition')], cikti=(('puruz', 1),), ozellik=IS)
# taraftar: her kişi kendi fazında kıpırdar; COS golden sonra yükselir
mpc_y = '/Game/KM/M/MPC_Tribun'
if el.does_asset_exist(mpc_y): el.delete_asset(mpc_y)
MPC = at.create_asset('MPC_Tribun', '/Game/KM/M', unreal.MaterialParameterCollection, unreal.MaterialParameterCollectionFactoryNew())
cs = unreal.CollectionScalarParameter(); cs.set_editor_property('parameter_name', 'Gol'); cs.set_editor_property('default_value', 0.0); MPC.set_editor_property('scalar_parameters', [cs]); el.save_loaded_asset(MPC)
WPO = 'float t=View.GameTime; float z=saturate(PL.z/60); float s=sin(t*(1.1+R)+R*40)*1.6*z; float zip=pow(abs(sin(t*(4.2+R*2.2)+R*31)),1.5)*saturate(.06+GOL*COS)*(16+18*frac(R*7)); return float3(s,s*.6*frac(R*13),zip);'
def taraftar_mal(ad, kod): return malzeme(ad, 'puruz=.85; float q=frac(R*91.7); ' + kod, [('R', 'PerInstanceRandom'), ('PL', 'LocalPosition'), ('GOL', 'CollectionParameter', {'collection': MPC, 'parameter_name': 'Gol'})], [('Renk', lin('a90432'))], [('COS', .12)], ozellik={'used_with_instanced_static_meshes': True, 'two_sided': True}, wpo=WPO)
M['t_forma'] = taraftar_mal('M_TForma', 'return Renk.rgb*(.65+.5*q);')
M['t_ten'] = taraftar_mal('M_TTen', 'const float3 a[4]={float3(.76,.52,.36),float3(.62,.38,.22),float3(.46,.26,.14),float3(.24,.12,.07)}; return a[(int)(q*3.99)]*.85;')
M['t_sac'] = taraftar_mal('M_TSac', 'const float3 a[4]={float3(.015,.012,.01),float3(.045,.026,.015),float3(.02,.016,.014),float3(.22,.2,.18)}; return q>.93?Renk.rgb:a[(int)(q*3.99)];')
M['t_pan'] = taraftar_mal('M_TPan', 'return lerp(float3(.02,.03,.06),float3(.05,.05,.05),q);')
log('malzemeler')
OR = {}
def ornek(ana, renk, **s):
    ad = 'MI_%s_%s%s' % (ana, renk, ''.join('_%s%d' % (k, round(v * 100)) for k, v in s.items())); 
    if ad in OR: return OR[ad]
    y = '/Game/KM/M/I/' + ad
    if el.does_asset_exist(y): el.delete_asset(y)
    i = at.create_asset(ad, '/Game/KM/M/I', unreal.MaterialInstanceConstant, unreal.MaterialInstanceConstantFactoryNew()); ml.set_material_instance_parent(i, M[ana])
    ml.set_material_instance_vector_parameter_value(i, 'Renk', lin(renk))
    for k, v in s.items(): ml.set_material_instance_scalar_parameter_value(i, k, v)
    ml.update_material_instance(i); el.save_loaded_asset(i); OR[ad] = i; return i
ISIK = 420.0
def slot_mal(s):
    p = s.split('_')
    if p[0] == 'isik': p = [p[0], p[1], '.'.join(p[2:])]      # içe alımda nokta alt çizgiye döner
    if p[0] == 'duz': return ornek('duz', p[1], Puruz=int(p[2]) / 100)
    if p[0] == 'isik': return ornek('led' if float(p[2]) < 1.2 else 'isik', p[1], Guc=ISIK * float(p[2]) * (.55 if float(p[2]) < 1.2 else 1))
    if p[0] == 'yaziisik': return ornek('led', p[1], Guc=ISIK * .9)
    if p[0] == 'cam': return ornek('cam', p[1])
    if p[0] == 'ip': return ornek('duz', 'f0f0f0', Puruz=.8)
    if p[0] == 'bayrak': return ornek('duz', 'f3c21a', Puruz=.8)
    if p[0] == 'ek': return ornek('duz', p[1], Puruz=.7)
    if p[0] == 'top': return M['top']
    return M['duz']

# ---------- sahne ----------
les = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem); eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
if el.does_asset_exist('/Game/KM/Mac'): el.delete_asset('/Game/KM/Mac')
les.new_level('/Game/KM/Mac')
def aktor(sinif, ad, p=(0, 0, 0), r=None): a = eas.spawn_actor_from_class(sinif, vec(p), r or unreal.Rotator()); a.set_actor_label(ad); return a
SLOT = {}
def statik(ad, golge=True):
    m = bul(ad); a = aktor(unreal.StaticMeshActor, ad); c = a.static_mesh_component; c.set_static_mesh(m)
    for i, s in enumerate(m.static_materials):
        n = str(s.material_slot_name); c.set_material(i, slot_mal(n)); SLOT.setdefault(ad, []).append(n)
    if ad in ('panolar', 'ufak'): log('%s %s' % (ad, SLOT[ad][:6]))
    c.set_cast_shadow(golge)
    if ad in ('ag', 'panolar', 'projektor'): ns = m.get_editor_property('nanite_settings'); ns.set_editor_property('enabled', False); m.set_editor_property('nanite_settings', ns); el.save_loaded_asset(m)      # ince ip ve yazı Nanite'te kayboluyor
    return a
for ad in J['nesneler']: statik(ad, ad not in ('projektor', 'panolar'))
# zemin
z = aktor(unreal.StaticMeshActor, 'saha'); z.static_mesh_component.set_static_mesh(el.load_asset('/Engine/BasicShapes/Plane')); z.set_actor_scale3d(unreal.Vector(88, 127, 1)); z.static_mesh_component.set_material(0, M['cim']); z.static_mesh_component.set_cast_shadow(False)
b = aktor(unreal.StaticMeshActor, 'cevre', (0, -.03, 0)); b.static_mesh_component.set_static_mesh(el.load_asset('/Engine/BasicShapes/Plane')); b.set_actor_scale3d(unreal.Vector(400, 400, 1)); b.static_mesh_component.set_material(0, ornek('duz', '2b3135', Puruz=.9))
sds = unreal.get_engine_subsystem(unreal.SubobjectDataSubsystem)
def cogul(ad, mesh, donusumler, sinif=unreal.InstancedStaticMeshComponent):
    a = aktor(unreal.Actor, ad); h = sds.k2_gather_subobject_data_for_instance(a)[0]
    yeni, _ = sds.add_new_subobject(unreal.AddNewSubobjectParams(parent_handle=h, new_class=sinif)); c = unreal.SubobjectDataBlueprintFunctionLibrary.get_object(sds.k2_find_subobject_data_from_handle(yeni))
    c.set_static_mesh(mesh); c.add_instances(donusumler, False, False); return c
kit = J['kit']; RT = {'ev1': kit[0]['c1'][1:], 'ev2': kit[0]['c2'][1:], 'dep1': kit[1]['c1'][1:], 'dep2': kit[1]['c2'][1:], 'n0': 'd8d8d8', 'n1': '2a2a2a', 'n2': '3b5b8c', 'n3': '7a7a7a', 'n4': 'c9a227'}
tar_mi = []; say = 0
for g, L in J['taraftar'].items():
    r, yan, poz = g.split('_'); m = bul('taraftar_' + poz)
    c = cogul('taraftar_' + g, m, [unreal.Transform(vec(p[:3]), unreal.Rotator(yaw=-p[3]), unreal.Vector(1, 1, 1)) for p in L]); say += len(L); c.set_cast_shadow(False)
    for i, s in enumerate(m.static_materials):
        t = {'forma': 't_forma', 'ten': 't_ten', 'sac': 't_sac', 'pantolon': 't_pan'}[str(s.material_slot_name)]; c.set_material(i, ornek(t, RT[r], COS=1.0 if yan == 'e' else 0.0))
log('taraftar %d' % say)

# ---------- ışık: dört köşe projektörü (yıldız gölge) + iki uzun kenar dolgusu ----------
def spot(ad, p, hedef, lux, ic, dis, golge, kaynak=60):
    a = aktor(unreal.SpotLight, ad, p); a.set_actor_rotation(unreal.MathLibrary.find_look_at_rotation(vec(p), vec(hedef)), False); c = a.light_component; a.root_component.set_mobility(unreal.ComponentMobility.MOVABLE)
    d2 = sum((x - y) ** 2 for x, y in zip(p, hedef)); c.set_intensity_units(unreal.LightUnits.CANDELAS); c.set_intensity(lux * d2); c.set_attenuation_radius(24000); c.set_inner_cone_angle(ic); c.set_outer_cone_angle(dis)
    c.set_cast_shadows(golge); c.set_source_radius(kaynak); c.set_use_temperature(True); c.set_temperature(5700); c.set_volumetric_scattering_intensity(1.0); return a
for x in (-1, 1):
    for z in (-1, 1): spot('projektor_%d%d' % (x, z), (x * 47, 44, z * 66), (x * 4, 0, z * 12), 620, 30, 46, True)
    for z in (-34, 0, 34): spot('kenar_%d_%d' % (x, z), (x * 50, 27, z), (-x * 2, 0, z), 210, 38, 62, z == 0, 220)
    for z in (-1, 1): spot('tribun_%d%d' % (x, z), (x * 10, 30, z * 20), (x * 70, 10, z * 40), 60, 50, 80, False, 200)
for z in (-1, 1): spot('kale_arkasi_%d' % z, (0, 30, z * 10), (0, 10, z * 90), 60, 50, 80, False, 200)
g = aktor(unreal.SkyLight, 'gok').light_component; g.set_mobility(unreal.ComponentMobility.MOVABLE); g.set_editor_property('source_type', unreal.SkyLightSourceType.SLS_SPECIFIED_CUBEMAP); g.set_light_color(unreal.LinearColor(.32, .45, .75)); g.set_intensity(26.0)
s = aktor(unreal.ExponentialHeightFog, 'sis', (0, 0, 0)).component; s.set_editor_property('fog_density', .0032); s.set_editor_property('fog_height_falloff', .08); s.set_volumetric_fog(True); s.set_volumetric_fog_extinction_scale(.55); s.set_volumetric_fog_distance(26000); s.set_editor_property('fog_inscattering_luminance', unreal.LinearColor(.25, .4, .8)); s.set_volumetric_fog_scattering_distribution(.45)
pp = aktor(unreal.PostProcessVolume, 'goruntu'); pp.set_editor_property('unbound', True); st = pp.settings
def ayar(**k):
    for a, v in k.items(): st.set_editor_property('override_' + a, True); st.set_editor_property(a, v)
ayar(auto_exposure_method=unreal.AutoExposureMethod.AEM_MANUAL, auto_exposure_apply_physical_camera_exposure=False, auto_exposure_bias=-8.2, bloom_intensity=.45, vignette_intensity=.28, motion_blur_amount=.5, film_slope=.92, film_toe=.52, color_saturation=unreal.Vector4(1.06, 1.06, 1.06, 1), color_contrast=unreal.Vector4(1.04, 1.04, 1.04, 1),
     lumen_scene_lighting_quality=1.0, lumen_final_gather_quality=2.0, lens_flare_intensity=.12, ambient_occlusion_intensity=.6, local_exposure_shadow_contrast_scale=.85)
pp.set_editor_property('settings', st)
log('ışık')

# ---------- oyuncular + top + kamera + sekans ----------
if el.does_asset_exist('/Game/KM/Atak'): el.delete_asset('/Game/KM/Atak')
sq = at.create_asset('Atak', '/Game/KM', unreal.LevelSequence, unreal.LevelSequenceFactoryNew()); HZ = J['hz']; N = J['kare']
sq.set_display_rate(unreal.FrameRate(HZ, 1)); sq.set_playback_start(0); sq.set_playback_end(N); FN = unreal.FrameNumber
def kanallar(b, tur, ad=None): t = b.add_track(tur); s = t.add_section(); s.set_range(0, N); return t, s, s.get_all_channels()
def yaz(k, d, adim=1):
    for f in range(0, N, adim): k.add_key(FN(f), float(d[f]), 0.0, unreal.MovieSceneTimeUnit.DISPLAY_RATE, unreal.MovieSceneKeyInterpolation.LINEAR)
def ac(ps):   # açıları sarma
    o = []
    for p in ps: o.append(p if not o else o[-1] + ((p - o[-1] + 180) % 360 - 180))
    return o
for ki, p in enumerate(J['kisiler']):
    m = bul(p['ad'], unreal.SkeletalMesh, 'Kisi'); an = bul(p['ad'], unreal.AnimSequence, 'Kisi')
    a = aktor(unreal.SkeletalMeshActor, p['ad'], p['konum'][0]); a.set_actor_rotation(quat(p['donus']).rotator(), False); a.set_actor_scale3d(unreal.Vector(*[p['boy']] * 3)); c = a.skeletal_mesh_component; c.set_skeletal_mesh_asset(m)
    c.set_editor_property('bounds_scale', 1.6); R = p['renk']
    for i, s in enumerate(m.materials):
        n = str(s.material_slot_name)
        if n in ('forma', 'serit', 'sort', 'tozluk'): q = ornek('kumas', R[n][:6], T=float(ki % 9) * 3.7, KIR=1.1 if n != 'tozluk' else .8)
        elif n == 'ten': q = ornek('ten', R[n][:6])
        elif n == 'sac': q = ornek('sac', R[n][:6])
        elif n in ('krampon', 'eldiven'): q = ornek('duz', R[n][:6], Puruz=.4)
        elif n == 'yazi': q = ornek('duz', R['yazi'][:6], Puruz=.55)
        else: q = slot_mal(n)
        c.set_material(i, q)
    if p['gorunur'] == 0: a.set_actor_hidden_in_game(True); continue
    b = sq.add_possessable(a); cb = sq.add_possessable(c)
    t = cb.add_track(unreal.MovieSceneSkeletalAnimationTrack); s = t.add_section(); s.set_range(0, N); pr = s.get_editor_property('params'); pr.set_editor_property('animation', an); s.set_editor_property('params', pr)
    if p['hareketli']:
        _, _, k = kanallar(b, unreal.MovieScene3DTransformTrack); P = p['konum']; r0 = a.get_actor_rotation()
        yaz(k[0], [q[0] * 100 for q in P], 2); yaz(k[1], [q[2] * 100 for q in P], 2); yaz(k[2], [q[1] * 100 for q in P], 2)
        for i, v in ((3, r0.roll), (4, r0.pitch), (5, r0.yaw), (6, p['boy']), (7, p['boy']), (8, p['boy'])): k[i].set_default(v)
        if not p['donus_sabit']: log('DÖNÜŞ DEĞİŞKEN ' + p['ad'])
t = sq.add_track(unreal.MovieSceneMaterialParameterCollectionTrack); t.set_editor_property('mpc', MPC); se = t.add_section(); se.set_range(0, N); GK = J['gol_kare']
res = sq.get_tick_resolution().numerator / HZ
for f, v in ((0, .02), (GK - 180, .08), (GK - 6, .25), (GK + 12, 1.0), (N, .9)): se.add_scalar_parameter_key('Gol', FN(int(f * res)), v)
# kale önü (kameranın yaklaştığı yer): tek tek çim yaprakları
gz = 1 if J['top'][GK][2] > 0 else -1; import random; rr = random.Random(1923)
ob = cogul('cim_yaprak', bul('cim_obek'), [unreal.Transform(vec((-33.75 + i * .5, 0, gz * (56.25 - j * .5))), unreal.Rotator(yaw=90 * rr.randrange(4)), unreal.Vector(1, 1, rr.uniform(.85, 1.1))) for i in range(136) for j in range(52)])
ob.set_material(0, M['obek']); ob.set_cast_shadow(False)
log('oyuncular')
tp = statik('top'); tp.root_component.set_mobility(unreal.ComponentMobility.MOVABLE); b = sq.add_possessable(tp); _, _, k = kanallar(b, unreal.MovieScene3DTransformTrack); TT = J['top']; R = [quat(q[3:7]).rotator() for q in TT]
for i, d in enumerate(([q[0] * 100 for q in TT], [q[2] * 100 for q in TT], [q[1] * 100 for q in TT], ac([r.roll for r in R]), [r.pitch for r in R], ac([r.yaw for r in R]))): yaz(k[i], d)
for i in (6, 7, 8): k[i].set_default(1.0)
def kamera_ekle(seq, ad, poz, rot, fov, odak=None, f=8.0):
    a = aktor(unreal.CineCameraActor, ad); c = a.get_cine_camera_component(); fb = c.get_editor_property('filmback'); fb.sensor_width = 36.0; fb.sensor_height = 20.25; c.set_editor_property('filmback', fb); c.set_editor_property('current_aperture', f)
    ls = c.get_editor_property('lens_settings'); ls.min_focal_length = 4; ls.max_focal_length = 1000; ls.max_f_stop = 32; c.set_editor_property('lens_settings', ls)
    fs = c.get_editor_property('focus_settings'); fs.focus_method = unreal.CameraFocusMethod.MANUAL if odak else unreal.CameraFocusMethod.DISABLE; c.set_editor_property('focus_settings', fs)
    b = seq.add_possessable(a); cb = seq.add_possessable(c); _, _, k = kanallar(b, unreal.MovieScene3DTransformTrack)
    for i, d in enumerate(([p.x for p in poz], [p.y for p in poz], [p.z for p in poz], [r.roll for r in rot], [r.pitch for r in rot], ac([r.yaw for r in rot]))): yaz(k[i], d, 2)
    for i in (6, 7, 8): k[i].set_default(1.0)
    ft = cb.add_track(unreal.MovieSceneFloatTrack); ft.set_property_name_and_path('CurrentFocalLength', 'CurrentFocalLength'); s = ft.add_section(); s.set_range(0, N); yaz(s.get_all_channels()[0], [20.25 / 2 / math.tan(math.radians(v) / 2) for v in fov], 2)
    if odak: ft = cb.add_track(unreal.MovieSceneFloatTrack); ft.set_property_name_and_path('ManualFocusDistance', 'FocusSettings.ManualFocusDistance'); s = ft.add_section(); s.set_range(0, N); yaz(s.get_all_channels()[0], odak, 2)
    ct = seq.add_track(unreal.MovieSceneCameraCutTrack); s = ct.add_section(); s.set_range(0, N); s.set_camera_binding_id(seq.get_binding_id(b))
KM = J['kamera']; poz = [vec(q[:3]) for q in KM]; rot = []
for q in KM:
    x, y_, z_, w = q[3:7]; il = (-(2 * (x * z_ + w * y_)), -(2 * (y_ * z_ - w * x)), -(1 - 2 * (x * x + y_ * y_))); rot.append(unreal.MathLibrary.make_rot_from_x(unreal.Vector(il[0], il[2], il[1])))
# tekrar kameraları aynı oyuncu sekansını alt sekans olarak kullanır
def yeni_sq(ad):
    if el.does_asset_exist('/Game/KM/' + ad): el.delete_asset('/Game/KM/' + ad)
    s = at.create_asset(ad, '/Game/KM', unreal.LevelSequence, unreal.LevelSequenceFactoryNew()); s.set_display_rate(unreal.FrameRate(HZ, 1)); s.set_playback_start(0); s.set_playback_end(N)
    t = s.add_track(unreal.MovieSceneSubTrack); q = t.add_section(); q.set_range(0, N); q.set_sequence(sq); return s
kamera_ekle(yeni_sq('Yayin'), 'kam_yayin', poz, rot, [q[7] for q in KM])
def izle(ad, yer, fov, yumus=.12, f=2.8):   # topu izleyen kamera
    h = None; H = []; PZ = []
    for q in TT:
        t = vec((q[0], max(q[1], .6), q[2])); h = t if h is None else h + (t - h) * yumus; H.append(h); PZ.append(vec(yer(q)) if callable(yer) else vec(yer))
    kamera_ekle(yeni_sq(ad), 'kam_' + ad, PZ, [unreal.MathLibrary.find_look_at_rotation(a, b) for a, b in zip(PZ, H)], [fov] * N, [(b - a).length() for a, b in zip(PZ, H)], f)
izle('Kale', (2.7, 1.75, gz * 54.1), 52, .2, 4.0)
def oyuncu_izle(ad, kisi, yer, fov, f=2.0):
    P = kisi['konum']; h = None; H = []
    for q in P: t = vec((q[0], 1.15, q[2])); h = t if h is None else h + (t - h) * .15; H.append(h)
    y = vec(yer); kamera_ekle(yeni_sq(ad), 'kam_' + ad, [y] * N, [unreal.MathLibrary.find_look_at_rotation(y, b) for b in H], [fov] * N, [(b - y).length() for b in H], f)
golcu = next((p for p in J['kisiler'] if J.get('golcu') and p['takim'] == J['golcu_takim'] and p['isim'] == J['golcu']), None) or min((p for p in J['kisiler'] if p['takim'] >= 0), key=lambda p: math.dist((p['konum'][GK][0], p['konum'][GK][2]), (TT[GK][0], TT[GK][2])) if p['no'] != 1 and p['takim'] == J['golcu_takim'] else 1e9)
son = golcu['konum'][min(N - 1, GK + 240)]; oyuncu_izle('Golcu', golcu, (son[0] * .92, 1.25, son[2] - gz * 8.5), 24)
uz = [k / (N - 1) for k in range(N)]; PZ = [vec((52 - 30 * u, 26 - 4 * u, -gz * (58 - 60 * u))) for u in [min(1, k / 420) for k in range(N)]]
kamera_ekle(yeni_sq('Genel'), 'kam_genel', PZ, [unreal.MathLibrary.find_look_at_rotation(a, vec((-8, 2, gz * 22))) for a in PZ], [58] * N)
les.save_current_level()
# Canli: kendi kendine oynayan kopya. Çekim sahnesinde (Mac) oynatıcı olmaz: ikinci sekans aynı oyuncuları kendi saatiyle sürer, konumlar ortalanır.
aut = aktor(unreal.LevelSequenceActor, 'oynat'); aut.set_sequence(el.load_asset('/Game/KM/Yayin')); ps = aut.get_editor_property('playback_settings'); ps.set_editor_property('auto_play', True); lc = ps.get_editor_property('loop_count'); lc.value = -1; ps.set_editor_property('loop_count', lc); aut.set_editor_property('playback_settings', ps)
unreal.EditorLoadingAndSavingUtils.save_map(unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem).get_editor_world(), '/Game/KM/Canli')
el.save_directory('/Game/KM', only_if_is_dirty=True)
les.load_level('/Game/KM/Mac'); ea = unreal.get_editor_subsystem(unreal.EditorActorSubsystem)
for a in ea.get_all_level_actors():
    if isinstance(a, unreal.LevelSequenceActor): ea.destroy_actor(a)
les.save_current_level(); log('TAMAM')
