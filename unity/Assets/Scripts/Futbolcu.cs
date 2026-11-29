// Kaptan Mecit (Unity prototipi) — iskeletli futbolcu. Kaptan Mecit 3'ün aynı iskeleti (16 kemik, aynı dinlenme konumları)
// ve aynı CMU hareket kayıtları: yürü / koş / depar harmanı, vuruş klibi; yere düşme, kaleci duruşu ve uçuşu, kafa, gol sevinci
// yordamsal. Gövde parçaları kemiklere bağlı yumuşak hatlı ağlar (konik uzuv + elips gövde); dış model ya da lisans yok.
using System.Collections.Generic;
using UnityEngine;

public class Futbolcu : MonoBehaviour
{
    public static readonly string[] KEMIK = { "kok", "kalca", "bel", "gogus", "boyun", "bas", "omuzL", "dirsekL", "omuzR", "dirsekR", "bacakL", "dizL", "bilekL", "bacakR", "dizR", "bilekR" };
    static readonly Vector3[] BAG = {
        new Vector3(0, 0, 0), new Vector3(0, .95f, 0), new Vector3(0, 1.08f, 0), new Vector3(0, 1.28f, 0), new Vector3(0, 1.5f, 0), new Vector3(0, 1.6f, 0),
        new Vector3(-.2f, 1.44f, 0), new Vector3(-.23f, 1.15f, 0), new Vector3(.2f, 1.44f, 0), new Vector3(.23f, 1.15f, 0),
        new Vector3(-.095f, .93f, 0), new Vector3(-.1f, .5f, .01f), new Vector3(-.1f, .085f, 0),
        new Vector3(.095f, .93f, 0), new Vector3(.1f, .5f, .01f), new Vector3(.1f, .085f, 0) };
    static readonly int[] EBEVEYN = { -1, 0, 1, 2, 3, 4, 3, 6, 3, 8, 1, 10, 11, 1, 13, 14 };
    static int K(string ad) { return System.Array.IndexOf(KEMIK, ad); }

    public Transform[] kemik = new Transform[16];
    public Oyuncu oy;
    float yaw, egim, evre, sonYol = -1;
    readonly Quaternion[] hedef = new Quaternion[16], yumusak = new Quaternion[16], qa = new Quaternion[16], qb = new Quaternion[16];
    float kokY, yumusakKokY; bool ilk = true;

    // ---------------- ağ üretimi (bir kez, bütün futbolcular paylaşır) ----------------
    static readonly Dictionary<string, Mesh> agBellek = new Dictionary<string, Mesh>();

    // aşağı (-Y) doğru konik uzuv; iki ucu yarım küre kapaklı; rx/rz elips oranı
    public static Mesh Uzuv(float r1, float r2, float boy, float elips = 1f)
    {
        string a = "u" + r1 + "_" + r2 + "_" + boy + "_" + elips;
        Mesh m; if (agBellek.TryGetValue(a, out m)) return m;
        const int SEG = 14, HALKA = 6;
        var v = new List<Vector3>(); var n = new List<Vector3>(); var t = new List<int>();
        // profil: üst kapak (HALKA), gövde, alt kapak (HALKA)
        var prof = new List<Vector3>(); // (yarıçap, y, normal y)
        for (int i = 0; i <= HALKA; i++) { float th = Mathf.PI / 2 * (1 - (float)i / HALKA); prof.Add(new Vector3(r1 * Mathf.Cos(th), r1 * Mathf.Sin(th), Mathf.Sin(th))); }
        for (int i = 0; i <= HALKA; i++) { float th = -Mathf.PI / 2 * (float)i / HALKA; prof.Add(new Vector3(r2 * Mathf.Cos(th), -boy + r2 * Mathf.Sin(th), Mathf.Sin(th))); }
        for (int i = 0; i < prof.Count; i++)
            for (int s = 0; s <= SEG; s++)
            {
                float ph = Mathf.PI * 2 * s / SEG; float c = Mathf.Cos(ph), sn = Mathf.Sin(ph);
                v.Add(new Vector3(prof[i].x * c, prof[i].y, prof[i].x * sn * elips));
                float ny = prof[i].z, nr = Mathf.Sqrt(Mathf.Max(0, 1 - ny * ny));
                n.Add(new Vector3(nr * c, ny, nr * sn / elips).normalized);
            }
        for (int i = 0; i < prof.Count - 1; i++)
            for (int s = 0; s < SEG; s++)
            {
                int p0 = i * (SEG + 1) + s, p1 = p0 + SEG + 1;
                t.Add(p0); t.Add(p0 + 1); t.Add(p1); t.Add(p1); t.Add(p0 + 1); t.Add(p1 + 1);
            }
        m = new Mesh { name = a }; m.SetVertices(v); m.SetNormals(n); m.SetTriangles(t, 0); m.RecalculateBounds();
        agBellek[a] = m; return m;
    }

    public static Mesh Kure(float r, int seg = 18, int hs = 12)
    {
        string a = "k" + r + "_" + seg;
        Mesh m; if (agBellek.TryGetValue(a, out m)) return m;
        var v = new List<Vector3>(); var n = new List<Vector3>(); var t = new List<int>();
        for (int y = 0; y <= hs; y++)
        {
            float th = Mathf.PI * y / hs;
            for (int x = 0; x <= seg; x++)
            {
                float ph = Mathf.PI * 2 * x / seg;
                var d = new Vector3(Mathf.Cos(ph) * Mathf.Sin(th), Mathf.Cos(th), Mathf.Sin(ph) * Mathf.Sin(th));
                v.Add(d * r); n.Add(d);
            }
        }
        for (int y = 0; y < hs; y++)
            for (int x = 0; x < seg; x++)
            {
                int a0 = y * (seg + 1) + x, b0 = a0 + seg + 1;
                t.Add(a0); t.Add(a0 + 1); t.Add(b0); t.Add(b0); t.Add(a0 + 1); t.Add(b0 + 1);
            }
        m = new Mesh { name = a }; m.SetVertices(v); m.SetNormals(n); m.SetTriangles(t, 0); m.RecalculateBounds();
        agBellek[a] = m; return m;
    }

    // ---------------- kurulum ----------------
    static Material Boya(Material taban, Color c, float parlak = .25f)
    {
        var m = new Material(taban); m.color = c;
        if (m.HasProperty("_Glossiness")) m.SetFloat("_Glossiness", parlak);
        return m;
    }

    GameObject Parca(int k, Mesh ag, Material mat, Vector3 yer, Quaternion don, Vector3 olcek)
    {
        var g = new GameObject("p");
        g.transform.SetParent(kemik[k], false);
        g.transform.localPosition = yer; g.transform.localRotation = don; g.transform.localScale = olcek;
        g.AddComponent<MeshFilter>().sharedMesh = ag;
        var r = g.AddComponent<MeshRenderer>(); r.sharedMaterial = mat;
        r.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.On; r.receiveShadows = true;
        return g;
    }

    // kemikten çocuğuna uzanan uzuv
    void Uzuv(int k, int cocuk, float r1, float r2, Material mat, float bas = 0, float son = 1, float elips = 1)
    {
        Vector3 d = BAG[cocuk] - BAG[k];
        float boy = d.magnitude;
        var don = Quaternion.FromToRotation(Vector3.down, d.normalized);
        Parca(k, Uzuv(Mathf.Lerp(r1, r2, bas), Mathf.Lerp(r1, r2, son), boy * (son - bas), elips), mat, d * bas, don, Vector3.one);
    }

    public static Futbolcu Kur(Transform ebeveyn, Oyuncu oy, TakimVeri tv, bool kaleci, Material opak, Font yazi, Material yaziMat)
    {
        var g = new GameObject(oy.ad); g.transform.SetParent(ebeveyn, false);
        var f = g.AddComponent<Futbolcu>(); f.oy = oy;
        for (int i = 0; i < 16; i++)
        {
            var b = new GameObject(KEMIK[i]).transform;
            b.SetParent(i == 0 ? g.transform : f.kemik[EBEVEYN[i]], false);
            b.localPosition = i == 0 ? Vector3.zero : BAG[i] - BAG[EBEVEYN[i]];
            f.kemik[i] = b;
        }
        Color c1 = Veri.Renk(tv.c1, Color.red), c2 = Veri.Renk(tv.c2, Color.white);
        if (kaleci) { c1 = oy.takim == 0 ? new Color(.12f, .55f, .25f) : new Color(.95f, .75f, .1f); c2 = new Color(.1f, .1f, .12f); }
        // şort: formanın ikinci rengi; ikinci renk çok açık değilse koyu lacivert dengesi
        Color sortR = c2, corap = c1;
        var forma = Boya(opak, c1, .35f); var sort = Boya(opak, sortR, .3f); var corp = Boya(opak, corap, .3f);
        var ten = Boya(opak, Veri.Renk(oy.ten, new Color(.85f, .66f, .5f)), .3f);
        var sac = Boya(opak, Veri.Renk(oy.sac, new Color(.15f, .1f, .07f)), .15f);
        var krampon = Boya(opak, new Color(.06f, .06f, .07f), .6f);
        var beyaz = Boya(opak, new Color(.95f, .95f, .95f), .2f);
        var goz = Boya(opak, new Color(.05f, .05f, .06f), .8f);

        // kalça + şort
        f.Parca(K("kalca"), Kure(.16f), sort, new Vector3(0, -.02f, 0), Quaternion.identity, new Vector3(1.1f, .72f, .78f));
        // bel (karın) ve göğüs: forma
        f.Parca(K("bel"), Uzuv(.15f, .14f, .14f, .7f), forma, new Vector3(0, .16f, 0), Quaternion.identity, Vector3.one);
        f.Parca(K("gogus"), Uzuv(.205f, .16f, .26f, .62f), forma, new Vector3(0, .22f, -.005f), Quaternion.identity, Vector3.one);
        // boyun, baş, saç, gözler, kulaklar
        f.Parca(K("boyun"), Uzuv(.05f, .055f, .1f), ten, new Vector3(0, .08f, 0), Quaternion.identity, Vector3.one);
        f.Parca(K("bas"), Kure(.115f), ten, new Vector3(0, .1f, .005f), Quaternion.identity, new Vector3(.9f, 1.05f, .98f));
        int stil = Mathf.Abs(oy.ad.GetHashCode()) % 4;
        if (stil != 3) f.Parca(K("bas"), Kure(.122f, 18, 12), sac, new Vector3(0, .135f + stil * .006f, -.012f), Quaternion.Euler(-12, 0, 0), new Vector3(.93f, .62f + stil * .06f, 1.0f));
        f.Parca(K("bas"), Kure(.017f, 8, 6), goz, new Vector3(-.038f, .115f, .1f), Quaternion.identity, Vector3.one);
        f.Parca(K("bas"), Kure(.017f, 8, 6), goz, new Vector3(.038f, .115f, .1f), Quaternion.identity, Vector3.one);
        f.Parca(K("bas"), Kure(.026f, 8, 6), ten, new Vector3(-.105f, .1f, 0), Quaternion.identity, new Vector3(.5f, 1, .8f));
        f.Parca(K("bas"), Kure(.026f, 8, 6), ten, new Vector3(.105f, .1f, 0), Quaternion.identity, new Vector3(.5f, 1, .8f));
        // kollar: kısa kollu forma + çıplak kol, el
        foreach (var yan in new[] { "L", "R" })
        {
            int om = K("omuz" + yan), di = K("dirsek" + yan);
            f.Parca(om, Kure(.075f), forma, Vector3.zero, Quaternion.identity, new Vector3(1, .95f, 1));
            f.Uzuv(om, di, .068f, .06f, forma, 0, .5f);
            f.Uzuv(om, di, .05f, .043f, ten, .3f, 1);
            Vector3 onkol = new Vector3(0, -.25f, .02f);
            f.Parca(di, Uzuv(.043f, .034f, .25f), ten, Vector3.zero, Quaternion.FromToRotation(Vector3.down, onkol.normalized), Vector3.one);
            f.Parca(di, Kure(.045f), kaleci ? Boya(opak, new Color(.9f, .9f, .92f), .3f) : ten, onkol + new Vector3(0, -.04f, 0), Quaternion.identity, new Vector3(.8f, 1.1f, .6f));
            // bacaklar: şort paçası, but, tozluk, krampon
            int ba = K("bacak" + yan), dz = K("diz" + yan), bi = K("bilek" + yan);
            f.Uzuv(ba, dz, .1f, .085f, sort, 0, .45f);
            f.Uzuv(ba, dz, .082f, .058f, ten, .35f, 1);
            f.Uzuv(dz, bi, .058f, .04f, corp, 0, 1);
            f.Parca(dz, Uzuv(.06f, .05f, .05f), beyaz, new Vector3(0, -.06f, .005f), Quaternion.identity, Vector3.one);
            f.Parca(bi, Kure(.06f), krampon, new Vector3(0, -.04f, .055f), Quaternion.identity, new Vector3(.75f, .55f, 1.85f));
        }
        // sırt numarası
        var no = new GameObject("no"); no.transform.SetParent(f.kemik[K("gogus")], false);
        no.transform.localPosition = new Vector3(0, .16f, -.135f); no.transform.localRotation = Quaternion.Euler(0, 180, 0);
        var tm = no.AddComponent<TextMesh>(); tm.font = yazi; tm.text = oy.no.ToString(); tm.fontSize = 64; tm.characterSize = .012f;
        tm.anchor = TextAnchor.MiddleCenter; tm.alignment = TextAlignment.Center; tm.fontStyle = FontStyle.Bold;
        tm.color = kaleci ? Color.white : (c2.grayscale > .55f && c1.grayscale > .55f ? new Color(.1f, .1f, .15f) : c2);
        var mr = no.GetComponent<MeshRenderer>(); mr.sharedMaterial = yaziMat != null ? yaziMat : yazi.material;
        mr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
        for (int i = 0; i < 16; i++) f.hedef[i] = f.yumusak[i] = Quaternion.identity;
        return f;
    }

    // ---------------- hareket ----------------
    static Quaternion E(float x, float y, float z)
    {
        return Quaternion.AngleAxis(x * Mathf.Rad2Deg, Vector3.right) * Quaternion.AngleAxis(y * Mathf.Rad2Deg, Vector3.up) * Quaternion.AngleAxis(z * Mathf.Rad2Deg, Vector3.forward);
    }

    void Sifirla() { for (int i = 0; i < 16; i++) hedef[i] = Quaternion.identity; kokY = 0; }

    // her karede: motor oyuncusunun durumundan duruş; dt gerçek kare süresi
    public void Poz(Mac M, float dt)
    {
        var p = oy;
        float hiz = p.hiz.magnitude;
        // yön: hareket ya da topa bakış
        Vector2 bak = p.bakis;
        if (bak.sqrMagnitude > .0001f)
        {
            float hedefYaw = Mathf.Atan2(bak.x, bak.y);
            float don = Mathf.DeltaAngle(yaw * Mathf.Rad2Deg, hedefYaw * Mathf.Rad2Deg) * Mathf.Deg2Rad;
            float onceki = yaw;
            yaw += don * Mathf.Min(1, dt * (p.vurus > 0 ? 30 : 13));
            float yhiz = Mathf.DeltaAngle(onceki * Mathf.Rad2Deg, yaw * Mathf.Rad2Deg) * Mathf.Deg2Rad / Mathf.Max(dt, 1e-3f);
            egim = Mathf.Lerp(egim, Mathf.Clamp(-yhiz * hiz * .03f, -.3f, .3f), Mathf.Min(1, dt * 10));
        }
        Sifirla();
        bool vuruyor = p.vurus > 0;
        bool kaleciHazir = p.kaleci && hiz < 3 && (M.top.yer2 - p.yer).magnitude < 22 && M.durum == Mac.Durum.Oyun;
        Klip yuru, kos, depar, vurus;
        Veri.Klipler.TryGetValue("yuru", out yuru); Veri.Klipler.TryGetValue("kos", out kos);
        Veri.Klipler.TryGetValue("depar", out depar); Veri.Klipler.TryGetValue("vurus", out vurus);
        bool klipVar = yuru != null && kos != null && depar != null && vurus != null;

        if (p.sevinc > 0 && hiz < .6f) Sevinc();
        else if (p.kayma > 0 || p.sersem > 0) Dusme(p.kayma > 0);
        else if (p.kaleci && p.ucus > 0) Ucus(p);
        else if (p.kafa > 0) Kafa(p);
        else if (kaleciHazir && !vuruyor) KaleciHazir();
        else if (!klipVar || (hiz < .45f && !vuruyor)) Dur(hiz);
        else if (vuruyor)
        {
            float k = 1 - Mathf.Clamp01(p.vurus / .35f);
            float ev = Mathf.Lerp(vurus.temas - .22f, Mathf.Min(1, vurus.temas + .38f), k);
            vurus.Ornek(ev, false, hedef); kokY = vurus.Kok(ev, false);
            hedef[0] = Quaternion.identity;
        }
        else
        {
            Klip a, b; float w;
            if (hiz < kos.hiz) { a = yuru; b = kos; w = Mathf.Clamp01((hiz - yuru.hiz) / (kos.hiz - yuru.hiz)); }
            else { a = kos; b = depar; w = Mathf.Clamp01((hiz - kos.hiz) / (depar.hiz - kos.hiz)); }
            float adim = Mathf.Lerp(a.adim, b.adim, w);
            if (hiz > depar.hiz) adim *= Mathf.Lerp(1, 1.25f, Mathf.Clamp01((hiz - depar.hiz) / 3));
            if (sonYol < 0) sonYol = p.yol;
            evre = Mathf.Repeat(evre + Mathf.Max(0, p.yol - sonYol) / adim, 1);
            a.Ornek(evre, true, qa); b.Ornek(evre, true, qb);
            for (int i = 0; i < 16; i++) hedef[i] = Quaternion.Slerp(qa[i], qb[i], w);
            hedef[0] = Quaternion.identity;
            kokY = Mathf.Lerp(a.Kok(evre, true), b.Kok(evre, true), w);
            if (p.sevinc > 0) { hedef[K("omuzL")] = E(-2.8f, 0, -.35f); hedef[K("omuzR")] = E(-2.8f, 0, .35f); }
        }
        sonYol = p.yol;
        // kök: yön + virajda gövde eğimi
        hedef[0] = Quaternion.AngleAxis(yaw * Mathf.Rad2Deg, Vector3.up) * Quaternion.AngleAxis(egim * Mathf.Rad2Deg, Vector3.back) * hedef[0];
        // duruşlar arası yumuşak geçiş (vuruş ve uçuşta hızlı)
        float f = ilk ? 1 : 1 - Mathf.Exp(-dt * ((p.ucus > 0 || vuruyor) ? 30 : 16));
        ilk = false;
        for (int i = 0; i < 16; i++) { yumusak[i] = Quaternion.Slerp(yumusak[i], hedef[i], f); kemik[i].localRotation = yumusak[i]; }
        yumusakKokY = Mathf.Lerp(yumusakKokY, kokY, f);
        kemik[0].localPosition = new Vector3(0, yumusakKokY, 0);
    }

    void Dur(float hiz)
    {
        float t = Time.time + oy.no * .37f;
        hedef[K("omuzL")] = E(.05f, 0, -.12f); hedef[K("omuzR")] = E(.05f, 0, .12f);
        hedef[K("dirsekL")] = E(-.25f, 0, 0); hedef[K("dirsekR")] = E(-.25f, 0, 0);
        hedef[K("bacakL")] = E(-.08f, 0, -.04f); hedef[K("bacakR")] = E(-.08f, 0, .04f);
        hedef[K("dizL")] = E(.16f, 0, 0); hedef[K("dizR")] = E(.16f, 0, 0);
        hedef[K("gogus")] = E(.04f + Mathf.Sin(t * 2.2f) * .02f, 0, 0);
        hedef[K("bas")] = E(-.05f, Mathf.Sin(t * .7f) * .15f, 0);
        kokY = -.03f;
    }

    void KaleciHazir()
    {
        hedef[K("bel")] = E(.35f, 0, 0); hedef[K("gogus")] = E(.1f, 0, 0); hedef[K("bas")] = E(-.45f, 0, 0);
        hedef[K("bacakL")] = E(-.55f, 0, -.22f); hedef[K("bacakR")] = E(-.55f, 0, .22f);
        hedef[K("dizL")] = E(.95f, 0, 0); hedef[K("dizR")] = E(.95f, 0, 0);
        hedef[K("bilekL")] = E(-.35f, 0, 0); hedef[K("bilekR")] = E(-.35f, 0, 0);
        hedef[K("omuzL")] = E(-.9f, 0, -.45f); hedef[K("omuzR")] = E(-.9f, 0, .45f);
        hedef[K("dirsekL")] = E(-.6f, 0, 0); hedef[K("dirsekR")] = E(-.6f, 0, 0);
        kokY = -.2f;
    }

    void Ucus(Oyuncu p)
    {
        // yan yatış: uçuş yönüne doğru gövde ve kollar uzanır
        float yon = p.ucusYon; float k = Mathf.Clamp01(1 - p.ucus / .9f);
        float yatis = Mathf.Sin(Mathf.Min(1, k * 1.6f) * Mathf.PI / 2) * 1.35f;
        hedef[0] = Quaternion.AngleAxis(-yon * yatis * Mathf.Rad2Deg, Vector3.forward);
        hedef[K("omuzL")] = E(-.2f, 0, -2.6f); hedef[K("omuzR")] = E(-.2f, 0, 2.6f);
        hedef[K("bacakL")] = E(-.2f, 0, -.25f); hedef[K("bacakR")] = E(.1f, 0, .2f);
        hedef[K("dizL")] = E(.4f, 0, 0); hedef[K("dizR")] = E(.2f, 0, 0);
        kokY = .35f * Mathf.Sin(k * Mathf.PI) + .15f * k;
    }

    void Kafa(Oyuncu p)
    {
        float k = Mathf.Clamp01(1 - p.kafa / .5f), h = Mathf.Sin(k * Mathf.PI);
        kokY = .4f * h;
        hedef[K("bacakL")] = E(-.55f * h, 0, 0); hedef[K("bacakR")] = E(-.15f * h, 0, 0); hedef[K("dizL")] = E(1.05f * h, 0, 0); hedef[K("dizR")] = E(.6f * h, 0, 0);
        hedef[K("omuzL")] = E(-.35f, 0, -.12f - 1.25f * h); hedef[K("omuzR")] = E(-.35f, 0, .12f + 1.25f * h);
        float vur = Mathf.Clamp01((k - .3f) / .25f);
        hedef[K("gogus")] = E(-.25f + .45f * vur, 0, 0); hedef[K("bas")] = E(-.4f + .95f * vur, 0, 0);
    }

    void Dusme(bool kayma)
    {
        kokY = kayma ? .16f : .12f;
        hedef[K("kalca")] = E(kayma ? -1.25f : -1.5f, 0, 0);
        hedef[K("bacakR")] = E(kayma ? -.25f : .1f, 0, 0); hedef[K("dizR")] = E(kayma ? .08f : .4f, 0, 0);
        hedef[K("bacakL")] = E(kayma ? .35f : .2f, 0, 0); hedef[K("dizL")] = E(kayma ? 1.1f : .5f, 0, 0);
        hedef[K("omuzL")] = E(-.6f, 0, -1f); hedef[K("omuzR")] = E(-.2f, 0, 1.1f); hedef[K("dirsekL")] = E(-.5f, 0, 0);
        hedef[K("bas")] = E(kayma ? .6f : .3f, 0, 0);
    }

    void Sevinc()
    {
        float t = Time.time * 7 + oy.no;
        hedef[K("omuzL")] = E(-2.8f, 0, -.35f); hedef[K("omuzR")] = E(-2.8f, 0, .35f);
        hedef[K("dirsekL")] = E(-.2f, 0, 0); hedef[K("dirsekR")] = E(-.2f, 0, 0);
        hedef[K("bas")] = E(-.35f, 0, 0);
        kokY = Mathf.Abs(Mathf.Sin(t)) * .18f;
        hedef[K("dizL")] = E(.3f * Mathf.Abs(Mathf.Sin(t)), 0, 0); hedef[K("dizR")] = E(.3f * Mathf.Abs(Mathf.Sin(t)), 0, 0);
    }
}
