# 3. adım: film çekim ayarları (/Game/KM/Cekim/<ad>). KM_CEKIM: ad:en:boy:ilk:son:adım:örnek[;...]
import unreal, os
el = unreal.EditorAssetLibrary; at = unreal.AssetToolsHelpers.get_asset_tools()
for s in os.environ['KM_CEKIM'].split(';'):
    ad, en, boy, ilk, son, adim, orn = s.split(':'); y = '/Game/KM/Cekim/' + ad
    if int(adim) < 1 or 60 % int(adim): raise SystemExit('KM: adım 60\'ı tam bölmeli (1, 2, 3, 4, 5, 6, 10…): ' + adim)
    if el.does_asset_exist(y): el.delete_asset(y)
    c = at.create_asset(ad, '/Game/KM/Cekim', unreal.MoviePipelinePrimaryConfig, unreal.MoviePipelinePrimaryConfigFactory())
    o = c.find_or_add_setting_by_class(unreal.MoviePipelineOutputSetting); o.output_resolution = unreal.IntPoint(int(en), int(boy)); o.output_directory = unreal.DirectoryPath(os.environ['KM_CIKTI'] + '/' + ad); o.file_name_format = '{sequence_name}_{frame_number}'; o.zero_pad_frame_numbers = 5
    o.use_custom_playback_range = True; o.custom_start_frame = int(ilk); o.custom_end_frame = int(son); o.override_existing_output = True; o.use_custom_frame_rate = int(adim) > 1; o.output_frame_rate = unreal.FrameRate(60 // int(adim) if 60 % int(adim) == 0 else 60, 1)
    c.find_or_add_setting_by_class(unreal.MoviePipelineDeferredPassBase); c.find_or_add_setting_by_class(unreal.MoviePipelineImageSequenceOutput_JPG)
    a = c.find_or_add_setting_by_class(unreal.MoviePipelineAntiAliasingSetting); a.temporal_sample_count = int(orn); a.spatial_sample_count = 1; a.render_warm_up_count = 48; a.engine_warm_up_count = 32; a.use_camera_cut_for_warm_up = False
    if int(orn) > 1: a.override_anti_aliasing = True; a.anti_aliasing_method = unreal.AntiAliasingMethod.AAM_TSR
    k = c.find_or_add_setting_by_class(unreal.MoviePipelineConsoleVariableSetting)
    for q, v in (('r.VolumetricFog.GridPixelSize', 8), ('r.Shadow.Virtual.SMRT.RayCountLocal', 12), ('r.MotionBlurQuality', 4), ('r.SkeletalMeshLODBias', -2), ('r.ScreenPercentage', 100)): k.add_or_update_console_variable(q, float(v))
    el.save_loaded_asset(c); unreal.log_warning('KM: çekim ' + ad)
