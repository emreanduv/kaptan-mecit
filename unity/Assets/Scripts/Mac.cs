// Kaptan Mecit (Unity prototipi) — maç motoru. Sabit 60 Hz adım; çizim iki adım arasında harmanlanır (G46 dersi).
// Koordinat: yer.x enine (-34..34), yer.y boyuna (-52.5..52.5), top.z yükseklik. Ev sahibi (takım 0) +y kalesine hücum eder.
// Kaptan Mecit 3'ün kurallarının sadeleştirilmiş hâli: dizilişe göre yer tutma, en yakın baskı, pas/şut/çalım kararları,
// kaleci yerleşmesi ve uçuşu, top sürme, taç / kale vuruşu / korner, gol ve santra.
using System.Collections.Generic;
using UnityEngine;

public class Oyuncu
{
    public string ad, ten, sac; public int no, takim, sira; public bool kaleci; public string rol;
    public Vector2 ev;          // dizilişteki yeri (fx, fy) 0..1
    public Vector2 yer, hiz, bakis = Vector2.up;
    public Vector2 oncekiYer;   // çizim harmanı için
    public float yol;           // toplam koşu (adım evresi için)
    public float vurus, kafa, kayma, sersem, ucus, ucusYon, sevinc, bekle; // zamanlayıcılar (sn)
    public float guc = .7f;
}

public class Top
{
    public Vector3 yer, hiz;          // x, y düzlem; z yükseklik
    public Vector3 oncekiYer;
    public Oyuncu sahip, sonDokunan, alici;   // alici: pasın gönderildiği oyuncu (topa koşar)
    public float sahipsiz;            // son vuruştan beri (aynı oyuncu hemen geri almasın)
    public Vector2 yer2 { get { return new Vector2(yer.x, yer.y); } }
}

public class Mac
{
    public const float W = 68f, L = 105f, KALE_YARI = 3.66f, KALE_Y = 2.44f, ADIM = 1f / 60f;
    public enum Durum { Santra, Oyun, Gol, DuranTop, Bitti }

    public List<Oyuncu> O = new List<Oyuncu>();
    public Top top = new Top();
    public TakimVeri[] tv = new TakimVeri[2];
    public int[] skor = new int[2];
    public Durum durum = Durum.Santra;
    public float sure, durumSure, macDakika;  // sure: oyun saniyesi
    public float macUzunluk = 240f;            // gerçek 4 dk = 90 dk
    public bool gosteri;                       // menü arkasındaki gösteri maçı: iki takım da yapay zekâ
    public Oyuncu kontrol;                     // insanın yönettiği oyuncu (takım 0)
    public Vector2 girdi; public bool depar;   // insan girdisi
    public int santraTakim = 0, golAtan = -1;
    public System.Action<string, Vector3> olay; // ses/görüntü için: "vurus", "gol", "duduk", "kurtaris", "dis"
    System.Random rnd = new System.Random(1923);
    float Rnd(float a, float b) { return a + (float)rnd.NextDouble() * (b - a); }
    Durum duranSonra; int duranTakim; Vector2 duranYer;

    public Mac(TakimVeri a, TakimVeri b)
    {
        tv[0] = a; tv[1] = b;
        for (int t = 0; t < 2; t++)
            for (int i = 0; i < tv[t].oy.Count; i++)
            {
                var v = tv[t].oy[i];
                var o = new Oyuncu { ad = v.n, ten = v.ten, sac = v.sac, no = v.no, takim = t, sira = i, rol = v.rol, kaleci = v.rol == "G", ev = new Vector2(v.fx, v.fy) };
                o.guc = .62f + .2f * Mathf.Abs(Mathf.Sin(v.n.GetHashCode() * .001f));
                O.Add(o);
            }
        Santra(0);
    }

    // takımın hücum yönü (+1 / -1)
    public static float Yon(int t) { return t == 0 ? 1 : -1; }
    public Vector2 KaleMerkezi(int hucumEdenTakim) { return new Vector2(0, Yon(hucumEdenTakim) * L / 2); }

    // dizilişteki ev yeri dünyada: fy 0 = kendi kalesi, 1 = rakip kale; top ilerledikçe blok kayar
    Vector2 EvYeri(Oyuncu o, bool santra = false)
    {
        float yon = Yon(o.takim);
        float x = (o.ev.x - .5f) * W * .86f * yon;
        if (o.kaleci) return new Vector2(0, -yon * (L / 2 - 1.2f));
        float derin;
        if (santra) derin = Mathf.Min(Mathf.Lerp(-L / 2 + 6, -1.5f, o.ev.y / .62f), -1.2f);
        else
        {
            float by = top.yer.y * yon;                       // topun bizim gözümüzden ilerlemesi (-52.5 kendi kalemiz)
            bool hucum = top.sahip != null ? top.sahip.takim == o.takim : (top.sonDokunan != null && top.sonDokunan.takim == o.takim);
            if (hucum) derin = Mathf.Clamp(by + (o.ev.y - .42f) * 52, -42, 41);
            else derin = Mathf.Clamp(Mathf.Lerp(-L / 2 + 7, by - 2.5f, Mathf.Clamp01(o.ev.y * 1.15f)), -46, 36);
        }
        // topun yanına kay
        if (!santra) x = Mathf.Lerp(x, top.yer.x, .28f);
        return new Vector2(Mathf.Clamp(x, -W / 2 + 1.5f, W / 2 - 1.5f), derin * yon);
    }

    public void Santra(int takim)
    {
        santraTakim = takim; durum = Durum.Santra; durumSure = 0; golAtan = -1;
        top.yer = Vector3.zero; top.hiz = Vector3.zero; top.sahip = null; top.oncekiYer = top.yer;
        foreach (var o in O)
        {
            o.yer = EvYeri(o, true); o.hiz = Vector2.zero; o.oncekiYer = o.yer;
            o.vurus = o.kafa = o.kayma = o.sersem = o.ucus = o.sevinc = 0;
            o.bakis = new Vector2(0, Yon(o.takim));
        }
        // santrayı kullanacak iki oyuncu ortada
        var on = EnIleri(takim);
        on.yer = new Vector2(.4f * Yon(takim), -.6f * Yon(takim)); on.oncekiYer = on.yer;
        top.sahip = on; top.sonDokunan = on;
        if (takim == 0) kontrol = on;
        olay?.Invoke("duduk", Vector3.zero);
    }

    Oyuncu EnIleri(int t)
    {
        Oyuncu en = null;
        foreach (var o in O) if (o.takim == t && !o.kaleci && (en == null || o.ev.y > en.ev.y)) en = o;
        return en;
    }

    // ---------------- adım ----------------
    public void Adim()
    {
        foreach (var o in O) o.oncekiYer = o.yer;
        top.oncekiYer = top.yer;
        float dt = ADIM;
        durumSure += dt; kaleciKacti = Mathf.Max(0, kaleciKacti - dt);
        foreach (var o in O)
        {
            o.vurus = Mathf.Max(0, o.vurus - dt); o.kafa = Mathf.Max(0, o.kafa - dt); o.kayma = Mathf.Max(0, o.kayma - dt);
            o.sersem = Mathf.Max(0, o.sersem - dt); o.ucus = Mathf.Max(0, o.ucus - dt); o.sevinc = Mathf.Max(0, o.sevinc - dt);
            o.bekle = Mathf.Max(0, o.bekle - dt);
        }
        switch (durum)
        {
            case Durum.Santra:
                OyuncularYerine(dt, true);
                if (durumSure > 1.6f) { durum = Durum.Oyun; durumSure = 0; var s = top.sahip; if (s != null) Pas(s, Takimdas(s, true)); }
                break;
            case Durum.DuranTop:
                OyuncularYerine(dt, false);
                if (durumSure > 1.4f) { durum = Durum.Oyun; durumSure = 0; var s = top.sahip; if (s != null) { if (s.takim == 0 && s == kontrol && !gosteri) { } else Pas(s, Takimdas(s, false)); } }
                break;
            case Durum.Gol:
                foreach (var o in O)
                {
                    if (o.takim == golAtan && !o.kaleci) { Kos(o, KoseBayragi(o), o.sevinc > 0 ? 7.5f : 3, dt); }
                    else { o.hiz *= .9f; Hareket(o, dt); }
                }
                TopFizik(dt);
                if (durumSure > 4.2f) Santra(1 - golAtan);
                break;
            case Durum.Bitti:
                foreach (var o in O) { o.hiz *= .92f; Hareket(o, dt); }
                TopFizik(dt);
                break;
            default:
                sure += dt;
                macDakika = Mathf.Min(90, sure / macUzunluk * 90);
                if (sure >= macUzunluk) { durum = Durum.Bitti; durumSure = 0; olay?.Invoke("bitis", Vector3.zero); break; }
                Oyna(dt);
                break;
        }
    }

    Vector2 KoseBayragi(Oyuncu o)
    {
        float yon = Yon(o.takim);
        return new Vector2((o.sira % 2 == 0 ? -1 : 1) * (W / 2 - 2), yon * (L / 2 - 3));
    }

    void OyuncularYerine(float dt, bool santra)
    {
        foreach (var o in O)
        {
            if (o == top.sahip) { o.hiz = Vector2.zero; o.bakis = Vector2.Lerp(o.bakis, new Vector2(0, Yon(o.takim)), .1f); continue; }
            Kos(o, EvYeri(o, santra), 5.5f, dt);
        }
        if (top.sahip != null) TopAyakta(top.sahip, dt, true);
    }

    // ---------------- oyun ----------------
    void Oyna(float dt)
    {
        // en yakın oyuncular: her takımdan topa ilk ulaşacak olan
        Oyuncu[] kovalayan = new Oyuncu[2];
        for (int t = 0; t < 2; t++)
        {
            float en = 1e9f;
            foreach (var o in O)
            {
                if (o.takim != t || o.kaleci || o.sersem > 0 || o.kayma > 0) continue;
                float d = (o.yer - top.yer2).sqrMagnitude;
                if (d < en) { en = d; kovalayan[t] = o; }
            }
        }
        // insan: top bizdeyse sahip, değilse en yakın (çok sık değiştirme)
        if (top.sahip != null && top.sahip.takim == 0) kontrol = top.sahip;
        else if (kontrol == null || kontrol.kaleci || (kovalayan[0] != null && kovalayan[0] != kontrol && (kontrol.yer - top.yer2).magnitude > (kovalayan[0].yer - top.yer2).magnitude + 4)) kontrol = kovalayan[0];

        foreach (var o in O)
        {
            if (o.sersem > 0 || o.kayma > 0) { o.hiz *= .9f; Hareket(o, dt); continue; }
            if (o.kaleci) { Kaleci(o, dt); continue; }
            if (o == kontrol && !gosteri) { Insan(o, dt); continue; }
            if (top.sahip == o) { TopluYZ(o, dt); continue; }
            if (top.sahip == null && top.alici == o) { Kos(o, TopaKesis(o), 7.8f, dt); continue; }
            bool baski = (kovalayan[o.takim] == o && !(top.sahip == null && top.alici != null && top.alici.takim == o.takim)) || (top.sahip != null && top.sahip.takim != o.takim && IkinciBaski(o));
            if (baski) { Kos(o, TopaKesis(o), 7.3f * (.85f + o.guc * .2f), dt); MudahaleYZ(o); }
            else Kos(o, Destek(o), 6.2f, dt);
        }
        TopFizik(dt);
        if (top.sahip != null) TopAyakta(top.sahip, dt, false);
        else TopAl();
        Sinirlar();
    }

    bool IkinciBaski(Oyuncu o)
    {
        // savunmada topa ikinci en yakın da kısa mesafede yardıma gelir
        float d = (o.yer - top.yer2).magnitude;
        return d < 9 && o.ev.y < .55f;
    }

    Vector2 TopaKesis(Oyuncu o)
    {
        // topun gideceği yere doğru (kısa öngörü)
        float d = (o.yer - top.yer2).magnitude;
        float t = Mathf.Clamp(d / 8f, 0, 1.2f);
        Vector2 hedef = top.yer2 + new Vector2(top.hiz.x, top.hiz.y) * t * .7f;
        return hedef;
    }

    Vector2 Destek(Oyuncu o)
    {
        Vector2 e = EvYeri(o);
        // hücumda ileri koşu, açığa çıkma
        if (top.sahip != null && top.sahip.takim == o.takim)
        {
            float yon = Yon(o.takim);
            e.y += yon * (o.ev.y > .6f ? 7 : 3);
            // pas açısı: topa çok yakın olma
            Vector2 fark = e - top.yer2;
            if (fark.magnitude < 9) e = top.yer2 + fark.normalized * 9;
            e.x += Mathf.Sin(sure * .7f + o.sira) * 2.5f;
        }
        return e;
    }

    void Kos(Oyuncu o, Vector2 hedef, float azami, float dt)
    {
        Vector2 d = hedef - o.yer; float m = d.magnitude;
        Vector2 istek = m > .35f ? d / m * Mathf.Min(azami, m * 1.8f) : Vector2.zero;
        o.hiz = Vector2.MoveTowards(o.hiz, istek, 11 * dt);
        if (o.hiz.sqrMagnitude > .2f) o.bakis = o.hiz.normalized;
        else { var tb = top.yer2 - o.yer; if (tb.sqrMagnitude > .01f) o.bakis = Vector2.Lerp(o.bakis, tb.normalized, .08f); }
        Hareket(o, dt);
    }

    void Hareket(Oyuncu o, float dt)
    {
        o.yer += o.hiz * dt; o.yol += o.hiz.magnitude * dt;
        o.yer.x = Mathf.Clamp(o.yer.x, -W / 2 - 3, W / 2 + 3); o.yer.y = Mathf.Clamp(o.yer.y, -L / 2 - 3, L / 2 + 3);
    }

    // ---------------- insan ----------------
    public bool pasIstek, sutIstek; public float sutGuc;
    void Insan(Oyuncu o, float dt)
    {
        float azami = depar ? 8.6f : 6.8f;
        Vector2 istek = girdi.sqrMagnitude > .01f ? Vector2.ClampMagnitude(girdi, 1) * azami : Vector2.zero;
        o.hiz = Vector2.MoveTowards(o.hiz, istek, (top.sahip == o ? 13 : 15) * dt);
        if (girdi.sqrMagnitude > .01f)
        {
            Vector2 yeni = girdi.normalized;
            float aci = Vector2.Angle(o.bakis, yeni);
            o.bakis = Vector3.RotateTowards(o.bakis, yeni, dt * 13, 1);
            // ani dönüşte çalım: rakip yakınsa top ayakta kısa süre korunur
            if (top.sahip == o && aci > 63 && o.hiz.magnitude > 3) o.bekle = .35f;
        }
        Hareket(o, dt);
        if (pasIstek)
        {
            pasIstek = false;
            if (top.sahip == o) Pas(o, PasHedefi(o, girdi.sqrMagnitude > .01f ? girdi.normalized : o.bakis));
            else { var yakin = EnYakinTakimdas(o); if (yakin != null) kontrol = yakin; }
        }
        if (sutIstek)
        {
            sutIstek = false;
            if (top.sahip == o) Sut(o, sutGuc, girdi.x);
            else if ((top.yer2 - o.yer).magnitude < 3.2f && top.sahip != null) { o.kayma = .55f; o.hiz = (top.yer2 - o.yer).normalized * 9; olay?.Invoke("kayma", Vec3(o.yer)); }
        }
        if (o.kayma > 0 && top.sahip != null && top.sahip.takim != o.takim && (top.yer2 - o.yer).magnitude < 1.4f)
        {
            // kayarak müdahale: top ya da faul
            var s = top.sahip;
            if (Rnd(0, 1) < .72f) { TopuSerbestBirak(); top.hiz = new Vector3(o.hiz.x * .6f, o.hiz.y * .6f, 0); top.sonDokunan = o; s.sersem = .8f; }
            else { s.sersem = 1.1f; DuranTopVer(s.takim, s.yer, "faul"); }
        }
    }

    Vector3 Vec3(Vector2 v) { return new Vector3(v.x, 0, v.y); }

    Oyuncu EnYakinTakimdas(Oyuncu o)
    {
        Oyuncu en = null; float ed = 1e9f;
        foreach (var q in O) if (q.takim == o.takim && q != o && !q.kaleci) { float d = (q.yer - top.yer2).sqrMagnitude; if (d < ed) { ed = d; en = q; } }
        return en;
    }

    // ---------------- yapay zekâ ----------------
    void TopluYZ(Oyuncu o, float dt)
    {
        float yon = Yon(o.takim);
        Vector2 kale = KaleMerkezi(o.takim);
        float kaleUzak = (kale - o.yer).magnitude;
        Oyuncu rakip = EnYakinRakip(o); float rd = rakip != null ? (rakip.yer - o.yer).magnitude : 99;
        // şut
        float aci = Mathf.Abs(o.yer.x) / Mathf.Max(1, Mathf.Abs(kale.y - o.yer.y));
        if (o.bekle <= 0 && kaleUzak < 28 && aci < 1.2f && (rd < 3 || kaleUzak < 18 || Rnd(0, 1) < dt * 1.2f)) { Sut(o, Rnd(.65f, 1f), Rnd(-1, 1)); return; }
        // baskı altında ya da arada bir pas
        if (o.bekle <= 0 && ((rd < 1.9f && Rnd(0, 1) < dt * 6) || Rnd(0, 1) < dt * .35f))
        {
            var h = Takimdas(o, false);
            if (h != null) { Pas(o, h); return; }
        }
        // sür: kaleye doğru, rakipten sıyrılarak
        Vector2 yonV = (kale - o.yer).normalized;
        if (rakip != null && rd < 6)
        {
            Vector2 kac = (o.yer - rakip.yer).normalized;
            yonV = (yonV * 1.2f + kac * (6 - rd) / 6 * 1.1f).normalized;
        }
        if (Mathf.Abs(o.yer.x) > W / 2 - 5) yonV.x -= Mathf.Sign(o.yer.x) * .6f;
        Kos(o, o.yer + yonV.normalized * 6, 7.2f * (.9f + o.guc * .15f), dt);
    }

    Oyuncu EnYakinRakip(Oyuncu o)
    {
        Oyuncu en = null; float ed = 1e9f;
        foreach (var q in O) if (q.takim != o.takim) { float d = (q.yer - o.yer).sqrMagnitude; if (d < ed) { ed = d; en = q; } }
        return en;
    }

    void MudahaleYZ(Oyuncu o)
    {
        var s = top.sahip;
        if (s == null || s.takim == o.takim || s.bekle > 0) return;
        float d = (s.yer - o.yer).magnitude;
        if (d < 1.15f && Rnd(0, 1) < ADIM * (s == kontrol ? 1.25f : 1.9f))
        {
            if (Rnd(0, 1) < .12f) { s.sersem = .9f; DuranTopVer(s.takim, s.yer, "faul"); return; }
            top.sahip = o; top.sonDokunan = o; o.bekle = .3f;
            olay?.Invoke("kapma", Vec3(o.yer));
        }
    }

    // pas için en iyi takım arkadaşı: ileride, açıkta, yakın
    public Oyuncu Takimdas(Oyuncu o, bool geri)
    {
        float yon = Yon(o.takim); Oyuncu en = null; float eb = -1e9f;
        foreach (var q in O)
        {
            if (q.takim != o.takim || q == o || q.kaleci) continue;
            Vector2 d = q.yer - o.yer; float m = d.magnitude;
            if (m < 6 || m > 38) continue;
            float ileri = d.y * yon;
            if (geri) ileri = -Mathf.Abs(ileri);
            float bos = 99; foreach (var r in O) if (r.takim != o.takim) bos = Mathf.Min(bos, HattaUzaklik(o.yer, q.yer, r.yer));
            float puan = ileri * .9f + Mathf.Min(bos, 6) * 3.2f - m * .25f + Rnd(0, 4);
            if (puan > eb) { eb = puan; en = q; }
        }
        return en;
    }

    Oyuncu PasHedefi(Oyuncu o, Vector2 yon)
    {
        Oyuncu en = null; float eb = -1e9f;
        foreach (var q in O)
        {
            if (q.takim != o.takim || q == o || q.kaleci) continue;
            Vector2 d = q.yer - o.yer; float m = d.magnitude; if (m < 3 || m > 45) continue;
            float hiza = Vector2.Dot(d / m, yon);
            float puan = hiza * 30 - m * .35f;
            if (puan > eb) { eb = puan; en = q; }
        }
        return en;
    }

    static float HattaUzaklik(Vector2 a, Vector2 b, Vector2 p)
    {
        Vector2 ab = b - a; float t = Mathf.Clamp01(Vector2.Dot(p - a, ab) / Mathf.Max(.01f, ab.sqrMagnitude));
        return (a + ab * t - p).magnitude;
    }

    // ---------------- vuruşlar ----------------
    public void Pas(Oyuncu o, Oyuncu hedef)
    {
        if (hedef == null) { Vector2 ileri = o.bakis * 14; TopuVur(o, new Vector3(ileri.x, ileri.y, 0).normalized * 12, "pas"); return; }
        Vector2 hedefYer = hedef.yer + hedef.hiz * .45f;
        Vector2 d = hedefYer - o.yer; float m = d.magnitude;
        bool havadan = m > 24 || Engelli(o, hedefYer);
        Vector3 v;
        if (havadan)
        {
            float vy = Mathf.Clamp(m * .38f, 6, 13);          // dikey hız
            float t = 2 * vy / 9.81f * .92f;
            v = new Vector3(d.x / m, d.y / m, 0) * (m / t * 1.05f); v.z = vy;
        }
        else v = new Vector3(d.x / m, d.y / m, 0) * Mathf.Clamp(m * .85f + 6, 8, 20);
        o.bakis = d / m;
        TopuVur(o, v, "pas");
        top.alici = hedef;
        if (o.takim == 0) kontrol = hedef;
    }

    bool Engelli(Oyuncu o, Vector2 hedef)
    {
        foreach (var r in O) if (r.takim != o.takim && HattaUzaklik(o.yer, hedef, r.yer) < 1.4f && (r.yer - o.yer).magnitude > 2) return true;
        return false;
    }

    public void Sut(Oyuncu o, float guc, float nisanX)
    {
        Vector2 kale = KaleMerkezi(o.takim);
        float x = Mathf.Clamp(nisanX * 2.6f + Rnd(-1.4f, 1.4f) * (1.2f - o.guc), -KALE_YARI - .8f, KALE_YARI + .8f);
        if (Mathf.Abs(nisanX) < .1f) x = Rnd(-3f, 3f);
        float h = Mathf.Lerp(.2f, 2.2f, Mathf.Clamp01(guc * .8f + Rnd(-.25f, .35f)));
        Vector2 hedef = new Vector2(x, kale.y);
        Vector2 d = hedef - o.yer; float m = d.magnitude;
        float hiz = Mathf.Lerp(17, 31, guc);
        float t = m / hiz;
        float vz = (h + .5f * 9.81f * t * t * .55f) / t;   // havada sürtünme payı
        o.bakis = d / m;
        TopuVur(o, new Vector3(d.x / m * hiz, d.y / m * hiz, vz), "sut");
    }

    void TopuVur(Oyuncu o, Vector3 v, string tur)
    {
        o.vurus = .35f;
        top.sahip = null; top.sonDokunan = o; top.sahipsiz = 0; top.alici = null;
        top.yer = new Vector3(o.yer.x + o.bakis.x * .5f, o.yer.y + o.bakis.y * .5f, Mathf.Max(top.yer.z, .11f));
        top.hiz = v;
        olay?.Invoke(tur, top.yer);
    }

    void TopuSerbestBirak() { top.sahip = null; top.sahipsiz = 0; }

    // ---------------- top ----------------
    void TopAyakta(Oyuncu o, float dt, bool sabit)
    {
        // top ayağın önünde, adım ritminde hafifçe ileri gidip gelir
        float ileri = sabit ? .35f : .55f + .18f * Mathf.Abs(Mathf.Sin(o.yol * 1.25f));
        Vector3 hedef = new Vector3(o.yer.x + o.bakis.x * ileri, o.yer.y + o.bakis.y * ileri, .11f);
        float d = (hedef - top.yer).magnitude;
        if (d > 2.5f || sabit) top.yer = hedef;
        else top.yer = Vector3.Lerp(top.yer, hedef, Mathf.Min(1, dt * 15));
        top.hiz = new Vector3(o.hiz.x, o.hiz.y, 0);
    }

    void TopFizik(float dt)
    {
        if (top.sahip != null) return;
        top.sahipsiz += dt;
        top.hiz.z -= 9.81f * dt;
        // hava sürtünmesi
        top.hiz *= Mathf.Exp(-.12f * dt);
        top.yer += top.hiz * dt;
        if (top.yer.z < .11f)
        {
            top.yer.z = .11f;
            if (top.hiz.z < -1.2f) { top.hiz.z = -top.hiz.z * .52f; top.hiz.x *= .86f; top.hiz.y *= .86f; olay?.Invoke("sekme", top.yer); }
            else top.hiz.z = 0;
            // çim sürtünmesi
            float yh = new Vector2(top.hiz.x, top.hiz.y).magnitude;
            if (yh > 0) { float yeni = Mathf.Max(0, yh - (1.6f + yh * .32f) * dt); top.hiz.x *= yeni / yh; top.hiz.y *= yeni / yh; }
        }
    }

    void TopAl()
    {
        if (durum != Durum.Oyun) return;
        Oyuncu en = null; float ed = 1e9f;
        foreach (var o in O)
        {
            if (o.sersem > 0 || o.vurus > .15f) continue;
            if (o == top.sonDokunan && top.sahipsiz < .3f) continue;
            if (o.kaleci && kaleciKacti > 0) continue;
            float d = (o.yer - top.yer2).magnitude;
            float erim = o.kaleci ? 1.3f : (o == top.alici ? 1.4f : 1.1f);
            if (d < erim && top.yer.z < (o.kaleci ? 2.4f : 1.4f) && d < ed) { ed = d; en = o; }
            // kafa: havadan gelen topa yetişen sıçrar
            if (!o.kaleci && d < 1.1f && top.yer.z > 1.25f && top.yer.z < 2.4f && o.kafa <= 0 && top.hiz.z < 0) { Kafa(o); return; }
        }
        if (en == null) return;
        float hiz = top.hiz.magnitude;
        if (en.kaleci && hiz > 8) { olay?.Invoke("kurtaris", top.yer); }
        top.sahip = en; top.sonDokunan = en; top.alici = null;
        if (en.takim == 0 && !gosteri) kontrol = en;
    }

    void Kafa(Oyuncu o)
    {
        o.kafa = .5f;
        Vector2 kale = KaleMerkezi(o.takim); Vector2 d = kale - o.yer; float m = d.magnitude;
        if (m < 20) { var v = new Vector3(d.x / m + Rnd(-.15f, .15f), d.y / m, 0) * Rnd(11, 16); v.z = Rnd(-1, 2.5f); top.sahip = null; top.sonDokunan = o; top.sahipsiz = 0; top.hiz = v; olay?.Invoke("kafa", top.yer); }
        else { var h = Takimdas(o, false); Vector2 dd = h != null ? h.yer - o.yer : o.bakis * 10; float mm = Mathf.Max(1, dd.magnitude); top.hiz = new Vector3(dd.x / mm * 12, dd.y / mm * 12, 3); top.sahip = null; top.sonDokunan = o; top.sahipsiz = 0; olay?.Invoke("kafa", top.yer); }
    }

    // ---------------- kaleci ----------------
    void Kaleci(Oyuncu o, float dt)
    {
        float yon = Yon(o.takim);
        Vector2 kale = new Vector2(0, -yon * L / 2);
        if (top.sahip == o)
        {
            // topu tut, kısa süre sonra oyuna sok
            o.hiz = Vector2.zero; o.bakis = new Vector2(0, yon);
            if (o.bekle <= 0 && top.sahipsiz >= 0) o.bekle = 1.2f;
            if (o.bekle < .05f) { var h = Takimdas(o, false); Pas(o, h); }
            return;
        }
        // şut geliyor mu: topun kale çizgisine varış noktası
        if (top.sahip == null && top.hiz.y * -yon > 6)
        {
            float t = (kale.y - top.yer.y) / top.hiz.y;
            if (t > 0 && t < 1.6f)
            {
                float vx = top.yer.x + top.hiz.x * t;
                float vz = top.yer.z + top.hiz.z * t - 4.9f * t * t;
                if (Mathf.Abs(vx) < KALE_YARI + 1 && vz < KALE_Y + .6f)
                {
                    Vector2 nokta = new Vector2(vx, kale.y + yon * .6f);
                    float uzak = Mathf.Abs(vx - o.yer.x);
                    if (uzak > 1.2f && o.ucus <= 0 && t < .55f) { o.ucus = .9f; o.ucusYon = Mathf.Sign(vx - o.yer.x) * yon; o.hiz = new Vector2(Mathf.Sign(vx - o.yer.x) * Mathf.Min(7.5f, uzak / Mathf.Max(.15f, t)), 0); }
                    if (o.ucus > 0) { Hareket(o, dt); KaleciYakala(o, dt); return; }
                    Kos(o, nokta, 6.5f, dt); KaleciYakala(o, dt); return;
                }
            }
        }
        if (o.ucus > 0) { o.hiz *= .9f; Hareket(o, dt); KaleciYakala(o, dt); return; }
        // açıyı kapat: top ile kale ortası arasında, kaleden 1–5 m
        Vector2 tb = top.yer2 - kale; float tm = tb.magnitude;
        float derin = Mathf.Clamp(tm * .12f, 1, 5.5f);
        Vector2 hedef = kale + tb.normalized * derin;
        // ceza sahasında top serbestse çık
        if (top.sahip == null && tm < 15 && Mathf.Abs(top.yer.x) < 18 && top.hiz.magnitude < 9) hedef = top.yer2;
        Kos(o, hedef, 6.2f, dt);
        o.bakis = Vector2.Lerp(o.bakis, (top.yer2 - o.yer).normalized, .15f);
    }

    float kaleciKacti;   // kaleci bu şuta yetişemedi: aynı top için yeniden denemez
    void KaleciYakala(Oyuncu o, float dt)
    {
        if (top.sahip != null || kaleciKacti > 0) return;
        Vector3 el = new Vector3(o.yer.x, o.yer.y, o.ucus > 0 ? .7f : 1.1f);
        float d = (top.yer - el).magnitude;
        float erim = o.ucus > 0 ? 1.6f : 1.2f;
        if (d >= erim) return;
        float hiz = top.hiz.magnitude;
        // kurtarış olasılığı: hızlı, köşeye yakın ve yüksek şut zor
        float olas = Mathf.Clamp(1.15f - hiz / 32f - d / erim * .55f - Mathf.Max(0, top.yer.z - 1.6f) * .3f, .12f, .93f);
        if (Rnd(0, 1) > olas) { kaleciKacti = .6f; return; }
        if (hiz > 20 && Rnd(0, 1) < .5f)
        {   // çeler: top kenara/öne seker, korner olabilir
            top.hiz = new Vector3(Mathf.Sign(top.yer.x - o.yer.x + .01f) * Rnd(4, 9), -top.hiz.y * Rnd(.15f, .3f), Rnd(1.5f, 4.5f));
            top.sonDokunan = o; top.sahipsiz = 0; top.alici = null; kaleciKacti = .4f; olay?.Invoke("kurtaris", top.yer); return;
        }
        top.sahip = o; top.sonDokunan = o; top.alici = null; o.bekle = 1.2f; olay?.Invoke("kurtaris", top.yer);
    }

    // ---------------- çizgiler, gol ----------------
    void Sinirlar()
    {
        if (top.sahip != null && top.sahip.kaleci) return;
        var y = top.yer;
        if (Mathf.Abs(y.y) > L / 2)
        {
            int kaleTakim = y.y > 0 ? 1 : 0; // +y kalesi takım 1'in
            if (Mathf.Abs(y.x) < KALE_YARI && y.z < KALE_Y)
            {
                int atan = 1 - kaleTakim;
                skor[atan]++; golAtan = atan; durum = Durum.Gol; durumSure = 0;
                top.hiz *= .25f; top.sahip = null;
                var golcu = top.sonDokunan;
                foreach (var o in O) if (o.takim == atan) o.sevinc = 4;
                olay?.Invoke("gol", top.yer);
                return;
            }
            // kale vuruşu ya da korner
            int son = top.sonDokunan != null ? top.sonDokunan.takim : 0;
            if (son == kaleTakim) DuranTopVer(1 - kaleTakim, new Vector2(Mathf.Sign(y.x) * (W / 2 - .5f), Mathf.Sign(y.y) * (L / 2 - .5f)), "korner");
            else DuranTopVer(kaleTakim, new Vector2(Mathf.Sign(y.x) * 6, Mathf.Sign(y.y) * (L / 2 - 5.5f)), "kale");
            return;
        }
        if (Mathf.Abs(y.x) > W / 2)
        {
            int son = top.sonDokunan != null ? top.sonDokunan.takim : 0;
            DuranTopVer(1 - son, new Vector2(Mathf.Sign(y.x) * (W / 2 - .3f), Mathf.Clamp(y.y, -L / 2 + 2, L / 2 - 2)), "tac");
        }
    }

    void DuranTopVer(int takim, Vector2 yer, string tur)
    {
        durum = Durum.DuranTop; durumSure = 0;
        Oyuncu en = null; float ed = 1e9f;
        foreach (var o in O) if (o.takim == takim && (tur == "kale" ? o.kaleci : !o.kaleci)) { float d = (o.yer - yer).sqrMagnitude; if (d < ed) { ed = d; en = o; } }
        top.sahip = en; top.sonDokunan = en; top.hiz = Vector3.zero;
        en.yer = yer - new Vector2(0, Yon(takim)) * .5f; en.oncekiYer = en.yer;
        en.bakis = (Vector2.zero - yer).normalized;
        top.yer = new Vector3(yer.x, yer.y, .11f);
        if (takim == 0) kontrol = en;
        olay?.Invoke("duduk", top.yer);
        olay?.Invoke("duran:" + tur, top.yer);
    }
}
