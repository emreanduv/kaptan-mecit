# 4. adım: çekim sahnesinden (/Game/KM/Mac) oynanır şut serisini (/Game/KM/Oyun) kurar. Ortam: KM_VERI, KM3 (km3 klasörü).
import unreal, os, json, shutil
el = unreal.EditorAssetLibrary; log = lambda s: unreal.log_warning('KM: ' + str(s)); J = json.load(open(os.environ['KM_VERI'] + '/sahne.json')); KM3 = os.environ['KM3']
# hareket klipleri ve sesler oyunun kendi dosyalarından
h = unreal.Paths.project_content_dir() + 'KM/Veri'; os.makedirs(h, exist_ok=True); shutil.copy(KM3 + '/veri/hareket.json', h)
gorev = []
for ad in ('ugultu', 'gol', 'file', 'direk1', 'ooo', 'ooo2', 'islik', 'vurus_gercek', 'vurus_gercek2', 'vurus_gercek3'):
    t = unreal.AssetImportTask(); t.filename = f'{KM3}/ses/klip/{ad}.wav'; t.destination_path = '/Game/KM/Ses'; t.automated = True; t.replace_existing = True; t.save = True; gorev.append(t)
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(gorev)
s = el.load_asset('/Game/KM/Ses/ugultu'); s.set_editor_property('looping', True); el.save_loaded_asset(s)
les = unreal.get_editor_subsystem(unreal.LevelEditorSubsystem); eas = unreal.get_editor_subsystem(unreal.EditorActorSubsystem); ues = unreal.get_editor_subsystem(unreal.UnrealEditorSubsystem)
if el.does_asset_exist('/Game/KM/Oyun'): el.delete_asset('/Game/KM/Oyun')
les.load_level('/Game/KM/Mac'); unreal.EditorLoadingAndSavingUtils.save_map(ues.get_editor_world(), '/Game/KM/Oyun'); les.load_level('/Game/KM/Oyun')
KISI = {p['ad']: p for p in J['kisiler']}
KADRO = {'kisi_10': (0, False), 'kisi_07': (0, False), 'kisi_08': (0, False), 'kisi_13': (1, False), 'kisi_14': (1, False), 'kisi_15': (1, False), 'kisi_11': (1, True)}
n = 0
for a in eas.get_all_level_actors():
    ad = a.get_actor_label()
    if isinstance(a, unreal.CineCameraActor): eas.destroy_actor(a); continue
    if ad == 'top':
        a.tags = ['KmTop']; a.static_mesh_component.set_mobility(unreal.ComponentMobility.MOVABLE); continue
    if ad == 'cim_yaprak': a.tags = ['KmCim']; continue      # hızlı kipte gizlenir
    if ad not in KISI: continue
    p = KISI[ad]; c = a.skeletal_mesh_component
    if ad in KADRO:
        o = eas.spawn_actor_from_class(unreal.KmOyuncu, unreal.Vector(), unreal.Rotator()); o.set_actor_label('oyuncu_%d' % p['no']); g = o.get_editor_property('govde')
        g.set_skinned_asset_and_update(c.get_skeletal_mesh_asset())
        for i in range(c.get_num_materials()): g.set_material(i, c.get_material(i))
        o.set_actor_scale3d(unreal.Vector(*[p['boy']] * 3))
        for k, v in (('takim', KADRO[ad][0]), ('no', p['no']), ('isim', p['isim']), ('kaleci', KADRO[ad][1])): o.set_editor_property(k, v)
        n += 1
    elif p['takim'] == -1 and not p['hareketli'] and p['gorunur'] != 0:      # yedek kulübesi: kendi kaydında oturur
        for y in el.list_assets('/Game/KM/Kisi/' + ad, True):
            an = el.load_asset(y)
            if isinstance(an, unreal.AnimSequence):
                c.set_animation_mode(unreal.AnimationMode.ANIMATION_SINGLE_NODE); d = c.get_editor_property('animation_data'); d.set_editor_property('anim_to_play', an); d.set_editor_property('saved_looping', True); d.set_editor_property('saved_playing', True); c.set_editor_property('animation_data', d)
        continue
    eas.destroy_actor(a)
ues.get_editor_world().get_world_settings().set_editor_property('default_game_mode', unreal.KmOyun)
les.save_current_level(); log('OYUN HAZIR oyuncu %d' % n)
