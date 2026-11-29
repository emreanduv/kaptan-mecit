// Kaptan Mecit (Unity prototipi) — açılış: dil sorusu → maç seçimi → maç. Kamera (yayın / yakın), dokunmatik kumanda
// (sol yarı: sürüklenen kol; sağda PAS ve ŞUT, ŞUT basılı tutuldukça güç), klavye (WASD/oklar, Boşluk şut, E pas, Shift depar),
// yordamsal sesler (düdük, vuruş, tribün uğultusu, gol), skor tabelası. Her şey çalışma anında kurulur; sahne yalnız kamera ve bu bileşen.
using System.Collections.Generic;
using UnityEngine;

public class Oyun : MonoBehaviour
{
    [Header("Derleme betiğinin bağladıkları")]
    public Material opak, kesik, isik, yaziMat, gokyuzu;
    public Font yazi;
    public TextAsset takimJson, hareketJson;

    enum Ekran { Dil, Menu, Mac, Son }
    Ekran ekran = Ekran.Dil;
    bool en;           // İngilizce mi
    int evSec = 0, depSec = 1, kameraKip = 1;
    Mac M; Saha saha; Camera kam;
    readonly List<Futbolcu> F = new List<Futbolcu>();
    Transform topG, isaret;
    float birikim;
    Vector3 kamYer; float kamFov = 30;
    AudioSource ugultu, efekt; AudioClip dudukS, vurusS, golS, sekmeS;
    float golSes;

    string T(string tr, string eng) { return en ? eng : tr; }

    void Awake()
    {
        Application.targetFrameRate = 60;
        QualitySettings.shadows = ShadowQuality.All;
        QualitySettings.shadowResolution = ShadowResolution.VeryHigh;
        QualitySettings.shadowDistance = 140;
        QualitySettings.shadowCascades = 2;
        QualitySettings.antiAliasing = 4;
        QualitySettings.anisotropicFiltering = AnisotropicFiltering.ForceEnable;
        Input.multiTouchEnabled = true;
        Veri.Yukle(takimJson, hareketJson);
        try { en = PlayerPrefs.GetInt("km.dil", 0) == 1; } catch { }  // dil sorusu her açılışta sorulur; son seçim öne seçili
        kam = Camera.main;
        if (kam == null) { kam = new GameObject("kamera").AddComponent<Camera>(); kam.tag = "MainCamera"; }
        kam.nearClipPlane = .3f; kam.farClipPlane = 900; kam.allowMSAA = true; kam.allowHDR = true;
        IsikKur();
        SesKur();
        // menüde arka plan olarak stadyum ve bir gösteri maçı
        MacKur(evSec, depSec, true);
    }

    void IsikKur()
    {
        var gunes = new GameObject("gunes").AddComponent<Light>();
        gunes.type = LightType.Directional; gunes.intensity = 1.3f; gunes.color = new Color(1f, .95f, .86f);
        gunes.shadows = LightShadows.Soft; gunes.shadowStrength = .82f; gunes.shadowBias = .03f; gunes.shadowNormalBias = .25f;
        gunes.transform.rotation = Quaternion.Euler(48, -38, 0);
        RenderSettings.sun = gunes;
        if (gokyuzu != null) RenderSettings.skybox = gokyuzu;
        RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Trilight;
        RenderSettings.ambientSkyColor = new Color(.56f, .64f, .78f);
        RenderSettings.ambientEquatorColor = new Color(.47f, .5f, .52f);
        RenderSettings.ambientGroundColor = new Color(.22f, .25f, .2f);
        RenderSettings.fog = true; RenderSettings.fogMode = FogMode.Linear;
        RenderSettings.fogColor = new Color(.68f, .75f, .84f); RenderSettings.fogStartDistance = 160; RenderSettings.fogEndDistance = 520;
        kam.clearFlags = gokyuzu != null ? CameraClearFlags.Skybox : CameraClearFlags.SolidColor;
        kam.backgroundColor = new Color(.6f, .72f, .88f);
    }

    // ---------------- maç kurulumu ----------------
    void MacKur(int ev, int dep, bool gosteri)
    {
        foreach (var f in F) if (f != null) Destroy(f.gameObject);
        F.Clear();
        if (topG != null) Destroy(topG.gameObject);
        if (isaret != null) Destroy(isaret.gameObject);
        var tk = Veri.Takimlar.takimlar;
        M = new Mac(tk[ev], tk[dep]);
        if (gosteri) { M.macUzunluk = 1e9f; M.gosteri = true; }
        M.olay = Olay;
        if (saha == null)
        {
            saha = new GameObject("saha").AddComponent<Saha>();
            saha.opak = opak; saha.kesik = kesik; saha.isik = isik; saha.yazi = yazi; saha.yaziMat = yaziMat;
            saha.Kur(Veri.Takimlar, tk[ev], tk[dep]);
        }
        var kok = new GameObject("oyuncular").transform;
        foreach (var o in M.O) F.Add(Futbolcu.Kur(kok, o, M.tv[o.takim], o.kaleci, opak, yazi, yaziMat));
        // top
        var t = GameObject.CreatePrimitive(PrimitiveType.Sphere); Destroy(t.GetComponent<Collider>());
        t.name = "top"; t.transform.localScale = Vector3.one * .22f;
        var tm = new Material(opak); tm.mainTexture = TopDokusu(); if (tm.HasProperty("_Glossiness")) tm.SetFloat("_Glossiness", .55f);
        t.GetComponent<Renderer>().sharedMaterial = tm;
        topG = t.transform;
        // kontrol halkası
        var h = GameObject.CreatePrimitive(PrimitiveType.Quad); Destroy(h.GetComponent<Collider>());
        h.transform.rotation = Quaternion.Euler(90, 0, 0); h.transform.localScale = Vector3.one * 1.5f;
        var hm = new Material(kesik); hm.mainTexture = HalkaDokusu(); hm.color = new Color(1f, .86f, .2f);
        h.GetComponent<Renderer>().sharedMaterial = hm; h.GetComponent<Renderer>().shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
        isaret = h.transform;
        birikim = 0;
        kamYer = new Vector3(52, 21, 0);
        gosteriMaci = gosteri;
    }
    bool gosteriMaci;

    static Texture2D TopDokusu()
    {
        int n = 128; var t = new Texture2D(n * 2, n, TextureFormat.RGB24, true);
        var p = new Color32[n * 2 * n];
        for (int y = 0; y < n; y++) for (int x = 0; x < n * 2; x++)
            {
                float u = x / (float)(n * 2) * 12, v = y / (float)n * 6;
                float d = Mathf.Abs(Mathf.Sin(u * Mathf.PI) * Mathf.Sin(v * Mathf.PI));
                bool siyah = ((int)u + (int)v) % 3 == 0 && d > .55f;
                p[y * n * 2 + x] = siyah ? new Color32(30, 30, 34, 255) : new Color32(245, 245, 245, 255);
            }
        t.SetPixels32(p); t.Apply(true); return t;
    }

    static Texture2D HalkaDokusu()
    {
        int n = 128; var t = new Texture2D(n, n, TextureFormat.RGBA32, true);
        var p = new Color32[n * n];
        for (int y = 0; y < n; y++) for (int x = 0; x < n; x++)
            {
                float r = new Vector2(x - n / 2f + .5f, y - n / 2f + .5f).magnitude / (n / 2f);
                bool ic = r > .74f && r < .92f;
                p[y * n + x] = new Color32(255, 255, 255, (byte)(ic ? 255 : 0));
            }
        t.SetPixels32(p); t.Apply(true); return t;
    }

    // ---------------- ses (yordamsal) ----------------
    void SesKur()
    {
        int hz = 44100; var rnd = new System.Random(3);
        // tribün uğultusu: süzülmüş gürültü, yavaş dalgalanma
        var u = new float[hz * 4]; float s1 = 0, s2 = 0;
        for (int i = 0; i < u.Length; i++)
        {
            float g = (float)rnd.NextDouble() * 2 - 1; s1 += (g - s1) * .06f; s2 += (s1 - s2) * .08f;
            float dal = .75f + .25f * Mathf.Sin(i / (float)hz * Mathf.PI * 2 * .5f);
            u[i] = s2 * 2.6f * dal;
        }
        // döngü dikişi yumuşasın
        for (int i = 0; i < 2000; i++) { float k = i / 2000f; u[i] = u[i] * k + u[u.Length - 2000 + i] * (1 - k); }
        var ug = AudioClip.Create("ugultu", u.Length, 1, hz, false); ug.SetData(u, 0);
        ugultu = gameObject.AddComponent<AudioSource>(); ugultu.clip = ug; ugultu.loop = true; ugultu.volume = .35f; ugultu.Play();
        efekt = gameObject.AddComponent<AudioSource>();
        dudukS = Klip("duduk", .55f, (t, i) => Mathf.Sin(t * Mathf.PI * 2 * 2950) * (.6f + .4f * Mathf.Sign(Mathf.Sin(t * Mathf.PI * 2 * 28))) * Zarf(t, .55f, .02f, .12f));
        vurusS = Klip("vurus", .16f, (t, i) => (Mathf.Sin(t * Mathf.PI * 2 * (120 - 300 * t)) * .9f + ((float)rnd.NextDouble() * 2 - 1) * .35f * Mathf.Exp(-t * 60)) * Mathf.Exp(-t * 22));
        sekmeS = Klip("sekme", .1f, (t, i) => Mathf.Sin(t * Mathf.PI * 2 * 180) * Mathf.Exp(-t * 40) * .5f);
        float a1 = 0, a2 = 0;
        golS = Klip("gol", 3.5f, (t, i) => { float g = (float)rnd.NextDouble() * 2 - 1; a1 += (g - a1) * .18f; a2 += (a1 - a2) * .3f; return a2 * 3.2f * Zarf(t, 3.5f, .25f, 1.6f); });
    }

    static float Zarf(float t, float boy, float gir, float cik) { return Mathf.Clamp01(t / gir) * Mathf.Clamp01((boy - t) / cik); }

    static AudioClip Klip(string ad, float sn, System.Func<float, int, float> f)
    {
        int hz = 44100, n = Mathf.CeilToInt(sn * hz); var v = new float[n];
        for (int i = 0; i < n; i++) v[i] = Mathf.Clamp(f(i / (float)hz, i), -1, 1);
        var c = AudioClip.Create(ad, n, 1, hz, false); c.SetData(v, 0); return c;
    }

    void Olay(string tur, Vector3 yer)
    {
        if (efekt == null) return;
        if (tur == "duduk" || tur == "bitis") efekt.PlayOneShot(dudukS, gosteriMaci ? .15f : .55f);
        else if (tur == "pas" || tur == "sut" || tur == "kafa") efekt.PlayOneShot(vurusS, tur == "sut" ? .9f : .55f);
        else if (tur == "sekme") efekt.PlayOneShot(sekmeS, .3f);
        else if (tur == "gol") { efekt.PlayOneShot(golS, gosteriMaci ? .3f : .9f); golSes = 4; }
        else if (tur == "kurtaris") golSes = Mathf.Max(golSes, 1.2f);
    }

    // ---------------- döngü ----------------
    void Update()
    {
        if (M == null) return;
        if (ekran == Ekran.Mac) Girdi();
        else { M.girdi = Vector2.zero; M.kontrol = gosteriMaci ? null : M.kontrol; }
        if (gosteriMaci) { M.girdi = Vector2.zero; }
        float dt = Mathf.Min(Time.deltaTime, .1f);
        birikim += dt; int adim = 0;
        while (birikim >= Mac.ADIM && adim < 4)
        {
            birikim -= Mac.ADIM; adim++;
            M.Adim();
        }
        if (M.durum == Mac.Durum.Bitti && ekran == Ekran.Mac && M.durumSure > 2.5f) ekran = Ekran.Son;
        Ciz(dt);
        golSes = Mathf.Max(0, golSes - dt);
        if (ugultu != null) ugultu.volume = Mathf.Lerp(ugultu.volume, .3f + golSes * .12f, dt * 2);
    }

    void Ciz(float dt)
    {
        float a = Mathf.Clamp01(birikim / Mac.ADIM);
        for (int i = 0; i < F.Count; i++)
        {
            var o = F[i].oy;
            Vector2 p = (o.yer - o.oncekiYer).sqrMagnitude > 4 ? o.yer : Vector2.Lerp(o.oncekiYer, o.yer, a);
            F[i].transform.position = new Vector3(p.x, 0, p.y);
            F[i].Poz(M, dt);
        }
        var t = M.top;
        Vector3 tp = (t.yer - t.oncekiYer).sqrMagnitude > 9 ? t.yer : Vector3.Lerp(t.oncekiYer, t.yer, a);
        Vector3 dunya = new Vector3(tp.x, tp.z, tp.y);
        Vector3 hiz = new Vector3(t.hiz.x, 0, t.hiz.y);
        if (hiz.sqrMagnitude > .01f) topG.Rotate(Vector3.Cross(Vector3.up, hiz.normalized), hiz.magnitude * dt / .11f * Mathf.Rad2Deg, Space.World);
        topG.position = dunya;
        bool insanVar = !gosteriMaci && M.kontrol != null && ekran == Ekran.Mac;
        isaret.gameObject.SetActive(insanVar);
        if (insanVar)
        {
            var k = M.kontrol; Vector2 kp = Vector2.Lerp(k.oncekiYer, k.yer, a);
            isaret.position = new Vector3(kp.x, .03f, kp.y);
        }
        Kamera(dunya, dt);
    }

    void Kamera(Vector3 top, float dt)
    {
        float oran = (float)Screen.width / Mathf.Max(1, Screen.height);
        bool dik = oran < 1;
        Vector3 hedefYer, bak;
        float yatayFov;
        if (kameraKip == 1 || M.durum == Mac.Durum.Gol)
        {
            // yakın yayın: alçak, topa yakın
            hedefYer = new Vector3(top.x + 26, 9.5f, Mathf.Clamp(top.z * .92f, -46, 46));
            bak = new Vector3(top.x * .7f, .8f, top.z);
            yatayFov = dik ? 62 : 44;
        }
        else
        {
            // yayın kamerası (Kaptan Mecit 3 ile aynı yer): yan tribünün üstünden
            hedefYer = new Vector3(49, 19, Mathf.Clamp(top.z * .8f, -34, 34));
            bak = new Vector3(top.x * .55f, 0, top.z);
            yatayFov = dik ? 78 : 54;
        }
        if (dik) hedefYer += new Vector3(-12, 6, 0);
        float k = 1 - Mathf.Exp(-dt * 3.2f);
        kamYer = Vector3.Lerp(kamYer, hedefYer, k);
        kam.transform.position = kamYer;
        var don = Quaternion.LookRotation(bak - kamYer);
        kam.transform.rotation = Quaternion.Slerp(kam.transform.rotation, don, 1 - Mathf.Exp(-dt * 5));
        float dikeyFov = 2 * Mathf.Atan(Mathf.Tan(yatayFov * Mathf.Deg2Rad / 2) / oran) * Mathf.Rad2Deg;
        kamFov = Mathf.Lerp(kamFov, Mathf.Clamp(dikeyFov, 18, 95), k);
        kam.fieldOfView = kamFov;
    }

    // ---------------- girdi ----------------
    int kolParmak = -1, pasParmak = -1, sutParmak = -1; Vector2 kolMerkez, kolSu; float sutBas = -1;
    bool fareKol;

    Rect PasRect { get { float s = Screen.height * .2f; return new Rect(Screen.width - s * 2.35f, Screen.height - s * 1.15f, s, s); } }
    Rect SutRect { get { float s = Screen.height * .24f; return new Rect(Screen.width - s * 1.12f, Screen.height - s * 1.45f, s, s); } }
    static Vector2 GuiNokta(Vector2 ekranNokta) { return new Vector2(ekranNokta.x, Screen.height - ekranNokta.y); }

    void Girdi()
    {
        Vector2 kol = Vector2.zero; bool dep = false;
        // dokunmatik
        for (int i = 0; i < Input.touchCount; i++)
        {
            var t = Input.GetTouch(i); Vector2 g = GuiNokta(t.position);
            if (t.phase == TouchPhase.Began)
            {
                if (SutRect.Contains(g)) { sutParmak = t.fingerId; sutBas = Time.time; }
                else if (PasRect.Contains(g)) { pasParmak = t.fingerId; M.pasIstek = true; }
                else if (g.x < Screen.width * .55f) { kolParmak = t.fingerId; kolMerkez = t.position; kolSu = t.position; }
            }
            if (t.fingerId == kolParmak) { kolSu = t.position; if (t.phase == TouchPhase.Ended || t.phase == TouchPhase.Canceled) kolParmak = -1; }
            if (t.fingerId == pasParmak && (t.phase == TouchPhase.Ended || t.phase == TouchPhase.Canceled)) pasParmak = -1;
            if (t.fingerId == sutParmak && (t.phase == TouchPhase.Ended || t.phase == TouchPhase.Canceled)) { SutBirak(); sutParmak = -1; }
        }
        // fare (masaüstü, dokunmatik yoksa): sol yarıda sürükle, düğmelere tıkla
        if (Input.touchCount == 0)
        {
            Vector2 g = GuiNokta(Input.mousePosition);
            if (Input.GetMouseButtonDown(0))
            {
                if (SutRect.Contains(g)) sutBas = Time.time;
                else if (PasRect.Contains(g)) M.pasIstek = true;
                else if (g.x < Screen.width * .55f) { fareKol = true; kolMerkez = Input.mousePosition; }
            }
            if (fareKol) kolSu = Input.mousePosition;
            if (Input.GetMouseButtonUp(0)) { if (sutBas > 0 && !fareKol) SutBirak(); fareKol = false; }
        }
        if (kolParmak >= 0 || fareKol)
        {
            float r = Screen.height * .12f;
            Vector2 d = (kolSu - kolMerkez) / r;
            if (d.magnitude > 1.15f) { kolMerkez = kolSu - d.normalized * 1.15f * r; d = d.normalized * 1.15f; }
            if (d.magnitude > .12f) kol = d;
            dep = d.magnitude > 1.0f;
        }
        // klavye: WASD + oklar (aynı iş), Boşluk şut, E pas, Shift depar
        float kx = (Input.GetKey(KeyCode.D) || Input.GetKey(KeyCode.RightArrow) ? 1 : 0) - (Input.GetKey(KeyCode.A) || Input.GetKey(KeyCode.LeftArrow) ? 1 : 0);
        float ky = (Input.GetKey(KeyCode.W) || Input.GetKey(KeyCode.UpArrow) ? 1 : 0) - (Input.GetKey(KeyCode.S) || Input.GetKey(KeyCode.DownArrow) ? 1 : 0);
        if (kx != 0 || ky != 0) kol = new Vector2(kx, ky).normalized;
        if (Input.GetKey(KeyCode.LeftShift) || Input.GetKey(KeyCode.RightShift)) dep = true;
        if (Input.GetKeyDown(KeyCode.E) || Input.GetKeyDown(KeyCode.J)) M.pasIstek = true;
        if (Input.GetKeyDown(KeyCode.Space) || Input.GetKeyDown(KeyCode.K)) sutBas = Time.time;
        if ((Input.GetKeyUp(KeyCode.Space) || Input.GetKeyUp(KeyCode.K)) && sutBas > 0) SutBirak();
        if (Input.GetKeyDown(KeyCode.C)) kameraKip = 1 - kameraKip;
        // ekran yönü: kamera +x tarafında, -x'e bakıyor → ekranda sağ = +z (sahada +y), yukarı = -x
        M.girdi = new Vector2(-kol.y, kol.x);
        M.depar = dep;
    }

    void SutBirak()
    {
        if (sutBas < 0) return;
        float g = Mathf.Clamp01((Time.time - sutBas) / .7f);
        M.sutGuc = Mathf.Lerp(.45f, 1f, g); M.sutIstek = true; sutBas = -1;
    }

    // ---------------- arayüz ----------------
    GUIStyle sB, sYazi, sBuyuk, sKucuk, sTabela, sDugme;
    Texture2D tBeyaz, tDaire;

    void Stiller(float o)
    {
        if (tBeyaz == null)
        {
            tBeyaz = new Texture2D(1, 1); tBeyaz.SetPixel(0, 0, Color.white); tBeyaz.Apply();
            int n = 128; tDaire = new Texture2D(n, n, TextureFormat.RGBA32, true);
            for (int y = 0; y < n; y++) for (int x = 0; x < n; x++)
                {
                    float r = new Vector2(x - n / 2f + .5f, y - n / 2f + .5f).magnitude;
                    tDaire.SetPixel(x, y, new Color(1, 1, 1, Mathf.Clamp01(n / 2f - 1 - r)));
                }
            tDaire.Apply();
        }
        sYazi = new GUIStyle { font = yazi, fontSize = Mathf.RoundToInt(22 * o), alignment = TextAnchor.MiddleCenter, wordWrap = true };
        sYazi.normal.textColor = Color.white;
        sBuyuk = new GUIStyle(sYazi) { fontSize = Mathf.RoundToInt(64 * o), fontStyle = FontStyle.Bold };
        sBuyuk.normal.textColor = new Color(1f, .84f, .25f);
        sKucuk = new GUIStyle(sYazi) { fontSize = Mathf.RoundToInt(17 * o) };
        sKucuk.normal.textColor = new Color(1, 1, 1, .85f);
        sTabela = new GUIStyle(sYazi) { fontSize = Mathf.RoundToInt(24 * o), fontStyle = FontStyle.Bold, alignment = TextAnchor.MiddleLeft };
        sDugme = new GUIStyle(sYazi) { fontSize = Mathf.RoundToInt(26 * o), fontStyle = FontStyle.Bold };
    }

    void Kutu(Rect r, Color c) { var e = GUI.color; GUI.color = c; GUI.DrawTexture(r, tBeyaz); GUI.color = e; }

    bool Dugme(Rect r, string yaziS, Color zemin, bool secili = false)
    {
        Kutu(r, secili ? new Color(1f, .84f, .25f) : zemin);
        var s = new GUIStyle(sDugme); s.normal.textColor = secili ? new Color(.1f, .1f, .12f) : Color.white;
        GUI.Label(r, yaziS, s);
        return GUI.Button(r, GUIContent.none, GUIStyle.none);
    }

    void OnGUI()
    {
        float o = Mathf.Clamp(Mathf.Min(Screen.height / 720f, Screen.width / 760f), .5f, 3f);
        Stiller(o);
        float W = Screen.width, H = Screen.height;
        if (ekran == Ekran.Dil)
        {
            Kutu(new Rect(0, 0, W, H), new Color(0, 0, 0, .55f));
            GUI.Label(new Rect(0, H * .18f, W, 80 * o), "Kaptan Mecit", sBuyuk);
            GUI.Label(new Rect(0, H * .18f + 78 * o, W, 30 * o), "Dil seçin · Choose your language", sYazi);
            float bw = Mathf.Min(W * .38f, 300 * o), bh = 64 * o, y = H * .5f;
            if (Dugme(new Rect(W / 2 - bw - 10 * o, y, bw, bh), "Türkçe", new Color(.75f, .1f, .14f), !en)) { en = false; Kaydet(); ekran = Ekran.Menu; }
            if (Dugme(new Rect(W / 2 + 10 * o, y, bw, bh), "English", new Color(.15f, .25f, .45f), en)) { en = true; Kaydet(); ekran = Ekran.Menu; }
            GUI.Label(new Rect(0, H - 50 * o, W, 30 * o), "Bir Mr. Anduv! yapımıdır.", sKucuk);
            return;
        }
        if (ekran == Ekran.Menu)
        {
            Kutu(new Rect(0, 0, W, H), new Color(0, 0, 0, .45f));
            GUI.Label(new Rect(0, H * .07f, W, 80 * o), "Kaptan Mecit", sBuyuk);
            GUI.Label(new Rect(0, H * .07f + 72 * o, W, 30 * o), T("Unity deneme sürümü", "Unity prototype"), sYazi);
            var tk = Veri.Takimlar.takimlar;
            float bw = Mathf.Min(W * .8f, 560 * o), bh = 56 * o, x = (W - bw) / 2, y = H * .36f;
            TakimSecici(new Rect(x, y, bw, bh), ref evSec, T("Ev sahibi", "Home"), tk);
            TakimSecici(new Rect(x, y + bh + 12 * o, bw, bh), ref depSec, T("Deplasman", "Away"), tk);
            if (Dugme(new Rect(x, y + 2 * (bh + 12 * o) + 8 * o, bw, bh * 1.15f), T("Maça başla", "Kick off"), new Color(.12f, .55f, .25f), true))
            {
                if (depSec == evSec) depSec = (depSec + 1) % tk.Count;
                MacKur(evSec, depSec, false); ekran = Ekran.Mac;
            }
            GUI.Label(new Rect(x, y + 3 * (bh + 12 * o) + 30 * o, bw, 60 * o),
                T("Sol: sürükleyerek koş (sonuna kadar: depar) · PAS · ŞUT (basılı tut: güç) · Klavye: WASD/oklar, E pas, Boşluk şut, Shift depar, C kamera",
                  "Left: drag to run (all the way: sprint) · PASS · SHOOT (hold: power) · Keyboard: WASD/arrows, E pass, Space shoot, Shift sprint, C camera"), sKucuk);
            if (Dugme(new Rect(W - 130 * o, 14 * o, 116 * o, 40 * o), en ? "Türkçe" : "English", new Color(.15f, .15f, .2f, .8f))) { en = !en; Kaydet(); }
            GUI.Label(new Rect(0, H - 44 * o, W, 30 * o), "Bir Mr. Anduv! yapımıdır.", sKucuk);
            return;
        }
        // maç: tabela
        var a = M.tv[0]; var b = M.tv[1];
        float tw = 360 * o, th = 44 * o;
        Kutu(new Rect(12 * o, 12 * o, tw, th), new Color(.05f, .06f, .09f, .82f));
        Kutu(new Rect(12 * o, 12 * o, 8 * o, th), Veri.Renk(a.c1, Color.red));
        Kutu(new Rect(12 * o + tw - 8 * o, 12 * o, 8 * o, th), Veri.Renk(b.c1, Color.blue));
        GUI.Label(new Rect(28 * o, 12 * o, tw - 30 * o, th), a.kisa + "  " + M.skor[0] + " - " + M.skor[1] + "  " + b.kisa + "     " + Mathf.FloorToInt(M.macDakika) + "'", sTabela);
        if (M.durum == Mac.Durum.Gol) GUI.Label(new Rect(0, H * .3f, W, 90 * o), T("GOL!", "GOAL!"), sBuyuk);
        if (M.kontrol != null && ekran == Ekran.Mac) GUI.Label(new Rect(12 * o, H - 44 * o, W * .5f, 30 * o), M.kontrol.no + "  " + M.kontrol.ad, new GUIStyle(sTabela) { fontSize = Mathf.RoundToInt(18 * o) });
        if (Dugme(new Rect(W - 120 * o, 12 * o, 108 * o, 40 * o), kameraKip == 0 ? T("Yayın", "Broadcast") : T("Yakın", "Close"), new Color(.05f, .06f, .09f, .75f))) kameraKip = 1 - kameraKip;
        if (ekran == Ekran.Mac)
        {
            // dokunmatik kumanda
            var e = GUI.color;
            GUI.color = new Color(1, 1, 1, .22f); GUI.DrawTexture(PasRect, tDaire);
            GUI.color = new Color(1, .85f, .25f, sutBas > 0 ? .55f : .3f); GUI.DrawTexture(SutRect, tDaire);
            GUI.color = e;
            GUI.Label(PasRect, T("PAS", "PASS"), sDugme); GUI.Label(SutRect, T("ŞUT", "SHOOT"), sDugme);
            if (sutBas > 0)
            {
                float g = Mathf.Clamp01((Time.time - sutBas) / .7f); var r = SutRect;
                Kutu(new Rect(r.x, r.y - 18 * o, r.width, 10 * o), new Color(0, 0, 0, .5f));
                Kutu(new Rect(r.x, r.y - 18 * o, r.width * g, 10 * o), Color.Lerp(new Color(1, .85f, .2f), new Color(1, .25f, .15f), g));
            }
            if (kolParmak >= 0 || fareKol)
            {
                float r = Screen.height * .12f; Vector2 m = GuiNokta(kolMerkez), s = GuiNokta(kolSu);
                Vector2 d = Vector2.ClampMagnitude(s - m, r * 1.15f);
                GUI.color = new Color(1, 1, 1, .18f); GUI.DrawTexture(new Rect(m.x - r, m.y - r, r * 2, r * 2), tDaire);
                GUI.color = new Color(1, 1, 1, .5f); GUI.DrawTexture(new Rect(m.x + d.x - r * .45f, m.y + d.y - r * .45f, r * .9f, r * .9f), tDaire);
                GUI.color = e;
            }
        }
        if (ekran == Ekran.Son)
        {
            Kutu(new Rect(0, 0, W, H), new Color(0, 0, 0, .5f));
            GUI.Label(new Rect(0, H * .25f, W, 50 * o), T("Maç sonu", "Full time"), sYazi);
            GUI.Label(new Rect(0, H * .33f, W, 90 * o), a.kisa + "  " + M.skor[0] + " - " + M.skor[1] + "  " + b.kisa, sBuyuk);
            float bw = Mathf.Min(W * .6f, 380 * o);
            if (Dugme(new Rect((W - bw) / 2, H * .55f, bw, 58 * o), T("Yeni maç", "New match"), new Color(.12f, .55f, .25f), true)) { MacKur(evSec, depSec, true); ekran = Ekran.Menu; }
            GUI.Label(new Rect(0, H - 44 * o, W, 30 * o), "Bir Mr. Anduv! yapımıdır.", sKucuk);
        }
    }

    void TakimSecici(Rect r, ref int sec, string baslik, List<TakimVeri> tk)
    {
        float o = r.height / 56f;
        Kutu(r, new Color(.05f, .06f, .09f, .8f));
        Kutu(new Rect(r.x, r.y, 10 * o, r.height), Veri.Renk(tk[sec].c1, Color.red));
        Kutu(new Rect(r.x + 10 * o, r.y, 6 * o, r.height), Veri.Renk(tk[sec].c2, Color.white));
        var s = new GUIStyle(sYazi) { alignment = TextAnchor.MiddleCenter };
        GUI.Label(new Rect(r.x + r.height, r.y, r.width - 2 * r.height, r.height), baslik + ":  " + tk[sec].ad, s);
        if (Dugme(new Rect(r.x + 18 * o, r.y + 4 * o, r.height - 8 * o, r.height - 8 * o), "<", new Color(.2f, .22f, .3f))) sec = (sec + tk.Count - 1) % tk.Count;
        if (Dugme(new Rect(r.xMax - r.height + 4 * o, r.y + 4 * o, r.height - 8 * o, r.height - 8 * o), ">", new Color(.2f, .22f, .3f))) sec = (sec + 1) % tk.Count;
    }

    void Kaydet() { try { PlayerPrefs.SetInt("km.dil", en ? 1 : 0); PlayerPrefs.Save(); } catch { } }
}
