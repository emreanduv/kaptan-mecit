// Kaptan Mecit (Unity prototipi) — komut satırından WebGL derlemesi (GitHub Actions, game-ci/unity-builder: buildMethod Derle.WebGL).
// Sahne, malzemeler, gökyüzü ve görüntü sonrası işleme (bloom, renk düzenleme, ortam kapatma) burada kurulur; depoda elle
// düzenlenmiş sahne dosyası yoktur, her derleme aynı sonucu verir.
using System;
using System.IO;
using System.Linq;
using UnityEditor;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering.PostProcessing;

public static class Derle
{
    const string KOK = "Assets/Uretilen";

    static Material Malzeme(string ad, Shader sh, Action<Material> ayar)
    {
        var m = new Material(sh) { name = ad };
        ayar?.Invoke(m);
        AssetDatabase.CreateAsset(m, KOK + "/" + ad + ".mat");
        return m;
    }

    [MenuItem("Kaptan Mecit/WebGL derle")]
    public static void WebGL()
    {
        if (AssetDatabase.IsValidFolder(KOK)) AssetDatabase.DeleteAsset(KOK);
        AssetDatabase.CreateFolder("Assets", "Uretilen");

        var standart = Shader.Find("Standard");
        var opak = Malzeme("opak", standart, m => { m.SetFloat("_Glossiness", .25f); m.enableInstancing = true; });
        var kesik = Malzeme("kesik", standart, m =>
        {
            m.SetFloat("_Mode", 1); m.SetFloat("_Cutoff", .5f);
            m.SetOverrideTag("RenderType", "TransparentCutout");
            m.SetInt("_SrcBlend", (int)UnityEngine.Rendering.BlendMode.One); m.SetInt("_DstBlend", (int)UnityEngine.Rendering.BlendMode.Zero);
            m.SetInt("_ZWrite", 1); m.EnableKeyword("_ALPHATEST_ON"); m.renderQueue = 2450;
        });
        var isik = Malzeme("isik", standart, m =>
        {
            m.color = new Color(1, .98f, .9f); m.EnableKeyword("_EMISSION");
            m.SetColor("_EmissionColor", new Color(1, .97f, .88f) * 6f);
            m.globalIlluminationFlags = MaterialGlobalIlluminationFlags.None;
        });
        var font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
        var yazi = Malzeme("yazi", Shader.Find("GUI/Text Shader"), m => { m.mainTexture = font.material.mainTexture; });
        var gok = Malzeme("gokyuzu", Shader.Find("Skybox/Procedural"), m =>
        {
            m.SetFloat("_SunSize", .04f); m.SetFloat("_AtmosphereThickness", .9f);
            m.SetColor("_SkyTint", new Color(.42f, .55f, .78f)); m.SetColor("_GroundColor", new Color(.36f, .38f, .36f)); m.SetFloat("_Exposure", 1.25f);
        });

        // görüntü sonrası işleme profili
        var profil = ScriptableObject.CreateInstance<PostProcessProfile>();
        AssetDatabase.CreateAsset(profil, KOK + "/goruntu.asset");
        var bloom = profil.AddSettings<Bloom>(); bloom.intensity.Override(1.6f); bloom.threshold.Override(1.05f); bloom.softKnee.Override(.6f); bloom.fastMode.Override(true);
        var renk = profil.AddSettings<ColorGrading>(); renk.tonemapper.Override(Tonemapper.ACES); renk.postExposure.Override(.35f); renk.saturation.Override(8f); renk.contrast.Override(6f);
        var ao = profil.AddSettings<AmbientOcclusion>(); ao.mode.Override(AmbientOcclusionMode.ScalableAmbientObscurance); ao.intensity.Override(.55f); ao.radius.Override(.6f); ao.quality.Override(AmbientOcclusionQuality.Low);
        var vin = profil.AddSettings<Vignette>(); vin.intensity.Override(.22f); vin.smoothness.Override(.4f);
        foreach (var s in profil.settings) { s.hideFlags = HideFlags.HideInInspector | HideFlags.HideInHierarchy; AssetDatabase.AddObjectToAsset(s, profil); }
        EditorUtility.SetDirty(profil);
        AssetDatabase.SaveAssets();

        // sahne
        var sahne = EditorSceneManager.NewScene(NewSceneSetup.EmptyScene, NewSceneMode.Single);
        var kg = new GameObject("kamera"); kg.tag = "MainCamera";
        var kam = kg.AddComponent<Camera>(); kg.AddComponent<AudioListener>();
        kam.allowHDR = true; kam.allowMSAA = true; kam.fieldOfView = 30; kam.transform.position = new Vector3(49, 19, 0);
        var pl = kg.AddComponent<PostProcessLayer>();
        var kaynak = AssetDatabase.FindAssets("t:PostProcessResources").Select(AssetDatabase.GUIDToAssetPath).Select(AssetDatabase.LoadAssetAtPath<PostProcessResources>).FirstOrDefault(r => r != null);
        if (kaynak == null) throw new Exception("PostProcessResources bulunamadı");
        pl.Init(kaynak);
        pl.volumeLayer = 1 << 0; pl.antialiasingMode = PostProcessLayer.Antialiasing.None;
        var hacim = new GameObject("goruntu").AddComponent<PostProcessVolume>();
        hacim.isGlobal = true; hacim.sharedProfile = profil; hacim.priority = 1;

        var oyun = new GameObject("oyun").AddComponent<Oyun>();
        oyun.opak = opak; oyun.kesik = kesik; oyun.isik = isik; oyun.yaziMat = yazi; oyun.gokyuzu = gok; oyun.yazi = font;
        oyun.takimJson = AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Veri/takimlar.json");
        oyun.hareketJson = AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Veri/hareket.json");
        if (oyun.takimJson == null || oyun.hareketJson == null) throw new Exception("Veri dosyaları bulunamadı");
        RenderSettings.skybox = gok;
        string sahneYolu = KOK + "/Mac.unity";
        EditorSceneManager.SaveScene(sahne, sahneYolu);
        EditorBuildSettings.scenes = new[] { new EditorBuildSettingsScene(sahneYolu, true) };

        // yazı ve gökyüzü gölgelendiricileri derlemeye girsin
        var gsl = AssetDatabase.LoadAllAssetsAtPath("ProjectSettings/GraphicsSettings.asset");
        var so = gsl != null && gsl.Length > 0 ? new SerializedObject(gsl[0]) : null; var dizi = so?.FindProperty("m_AlwaysIncludedShaders");
        if (dizi != null)
        {
        foreach (var ad in new[] { "GUI/Text Shader", "Skybox/Procedural", "Standard" })
        {
            var sh = Shader.Find(ad); bool var_ = false;
            for (int i = 0; i < dizi.arraySize; i++) if (dizi.GetArrayElementAtIndex(i).objectReferenceValue == sh) var_ = true;
            if (!var_ && sh != null) { dizi.InsertArrayElementAtIndex(dizi.arraySize); dizi.GetArrayElementAtIndex(dizi.arraySize - 1).objectReferenceValue = sh; }
        }
        so.ApplyModifiedPropertiesWithoutUndo();
        }

        // oyuncu ayarları
        PlayerSettings.companyName = "Mr. Anduv!";
        PlayerSettings.productName = "Kaptan Mecit";
        PlayerSettings.colorSpace = ColorSpace.Linear;
        PlayerSettings.WebGL.compressionFormat = WebGLCompressionFormat.Disabled;
        PlayerSettings.WebGL.decompressionFallback = false;
        PlayerSettings.WebGL.dataCaching = true;
        PlayerSettings.WebGL.exceptionSupport = WebGLExceptionSupport.ExplicitlyThrownExceptionsOnly;
        PlayerSettings.SetGraphicsAPIs(BuildTarget.WebGL, new[] { UnityEngine.Rendering.GraphicsDeviceType.OpenGLES3 });
        PlayerSettings.runInBackground = false;

        string cikis = KomutArg("-customBuildPath") ?? Path.GetFullPath("derleme/web");
        Directory.CreateDirectory(cikis);
        var sonuc = BuildPipeline.BuildPlayer(new BuildPlayerOptions
        {
            scenes = new[] { sahneYolu }, locationPathName = cikis, target = BuildTarget.WebGL, options = BuildOptions.None
        });
        Debug.Log("Derleme sonucu: " + sonuc.summary.result + " · " + sonuc.summary.totalSize / 1048576f + " MB · " + cikis);
        if (sonuc.summary.result != UnityEditor.Build.Reporting.BuildResult.Succeeded) { EditorApplication.Exit(1); return; }
        if (Application.isBatchMode) EditorApplication.Exit(0);
    }

    static string KomutArg(string ad)
    {
        var a = Environment.GetCommandLineArgs();
        for (int i = 0; i < a.Length - 1; i++) if (a[i] == ad) return a[i + 1];
        return null;
    }
}
