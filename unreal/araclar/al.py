# 1. adım: hazirla.py'nin glb dosyalarını /Game/KM altına alır. Ortam değişkeni KM_VERI = çıktı klasörü.
import unreal, os, glob, time
V = os.environ['KM_VERI']; T0 = time.time()
at = unreal.AssetToolsHelpers.get_asset_tools(); el = unreal.EditorAssetLibrary
gorev = []
for f in sorted(glob.glob(V + '/*.glb')) + [V + '/saha.png']:
    ad = os.path.basename(f).rsplit('.', 1)[0]
    if os.environ.get('KM_YALNIZ') and not any(ad.startswith(x) for x in os.environ['KM_YALNIZ'].split(',')): continue
    t = unreal.AssetImportTask(); t.filename = f; t.destination_path = '/Game/KM/' + ('Kisi/' if ad.startswith('kisi') else 'Sahne/') + ad; t.automated = True; t.replace_existing = True; t.save = True
    gorev.append(t)
at.import_asset_tasks(gorev)
for t in gorev:
    y = t.destination_path
    L = [(a.split('.')[-1], type(el.load_asset(a)).__name__) for a in el.list_assets(y, True)]
    if y.endswith(('kisi_00', 'kulube', 'ag', 'top', 'saha')) or not L: unreal.log_warning('KM: %s %s' % (y, [x for x in L if 'Material' not in x[1]]))
for ad in ('kulube', 'ag', 'top', 'tribun'):
    for a in el.list_assets('/Game/KM/Sahne/' + ad, True):
        m = el.load_asset(a)
        if isinstance(m, unreal.StaticMesh): b = m.get_bounding_box(); unreal.log_warning('KM: %s min %s max %s slot %s' % (ad, b.min, b.max, [str(s.material_slot_name) for s in m.static_materials][:4]))
for a in el.list_assets('/Game/KM/Kisi/kisi_00', True):
    m = el.load_asset(a)
    if isinstance(m, unreal.SkeletalMesh): unreal.log_warning('KM: iskeletli %s %s' % (m.get_bounds(), [str(s.material_slot_name) for s in m.materials]))
    if isinstance(m, unreal.AnimSequence): unreal.log_warning('KM: hareket %s sn' % m.get_play_length())
unreal.log_warning('KM: alındı %d dosya %.0f sn' % (len(gorev), time.time() - T0))
