// Kaptan Mecit (Unity prototipi) — saha ve stadyum: çizgili çim (yordamsal doku), kaleler ve ağlar, dört tribün ve seyirci,
// çatı, ışık kuleleri, Mr. Anduv! ortak pano seti (7 sn'de bir dönen; (i*5 + tur*3) % n).
using System.Collections.Generic;
using UnityEngine;

public class Saha : MonoBehaviour
{
    public Material opak, kesik, isik, yaziMat; public Font yazi;
    readonly List<TextMesh> panoYazi = new List<TextMesh>();
    readonly List<Renderer> panoZemin = new List<Renderer>();
    float panoSaat; int panoTur;
    const float W = Mac.W, L = Mac.L, PAY = 7f;

    Material Boya(Material taban, Color c, Texture t = null, float parlak = .1f)
    {
        var m = new Material(taban); m.color = c; if (t != null) m.mainTexture = t;
        if (m.HasProperty("_Glossiness")) m.SetFloat("_Glossiness", parlak);
        return m;
    }

    GameObject Kutu(string ad, Vector3 yer, Vector3 olcek, Material m, Transform ebeveyn = null, bool golge = true)
    {
        var g = GameObject.CreatePrimitive(PrimitiveType.Cube); g.name = ad;
        Destroy(g.GetComponent<Collider>());
        g.transform.SetParent(ebeveyn != null ? ebeveyn : transform, false);
        g.transform.localPosition = yer; g.transform.localScale = olcek;
        var r = g.GetComponent<Renderer>(); r.sharedMaterial = m;
        r.shadowCastingMode = golge ? UnityEngine.Rendering.ShadowCastingMode.On : UnityEngine.Rendering.ShadowCastingMode.Off;
        return g;
    }

    GameObject Silindir(Vector3 a, Vector3 b, float r, Material m)
    {
        var g = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
        Destroy(g.GetComponent<Collider>());
        g.transform.SetParent(transform, false);
        g.transform.localPosition = (a + b) / 2;
        g.transform.localRotation = Quaternion.FromToRotation(Vector3.up, (b - a).normalized);
        g.transform.localScale = new Vector3(r * 2, (b - a).magnitude / 2, r * 2);
        g.GetComponent<Renderer>().sharedMaterial = m;
        return g;
    }

    public void Kur(TakimlarVeri veri, TakimVeri ev, TakimVeri dep)
    {
        CimKur();
        var beyaz = Boya(opak, new Color(.97f, .97f, .97f), null, .5f);
        Kale(1, beyaz); Kale(-1, beyaz);
        // köşe bayrakları
        var bayrak = Boya(opak, new Color(.95f, .8f, .1f), null, .2f);
        foreach (var sx in new[] { -1, 1 }) foreach (var sy in new[] { -1, 1 })
            {
                var a = new Vector3(sx * W / 2, 0, sy * L / 2);
                Silindir(a, a + Vector3.up * 1.5f, .02f, beyaz);
                Kutu("bayrak", a + new Vector3(sx * .2f, 1.38f, 0), new Vector3(.4f, .26f, .02f), bayrak);
            }
        Panolar(veri);
        Tribunler(ev, dep);
        IsikKuleleri();
    }

    // ---------- çim ----------
    void CimKur()
    {
        const int PPM = 16; // metre başına piksel
        int tw = Mathf.RoundToInt((W + 2 * PAY) * PPM), th = Mathf.RoundToInt((L + 2 * PAY) * PPM);
        var tex = new Texture2D(tw, th, TextureFormat.RGB24, true) { wrapMode = TextureWrapMode.Clamp, anisoLevel = 8 };
        var px = new Color32[tw * th];
        Color32 a = new Color32(54, 128, 52, 255), b = new Color32(63, 142, 58, 255);
        var rnd = new System.Random(7);
        float serit = L / 14f;
        for (int y = 0; y < th; y++)
        {
            float my = y / (float)PPM - PAY - L / 2;
            bool cizgili = Mathf.FloorToInt((my + L / 2) / serit) % 2 == 0;
            var c0 = cizgili ? a : b;
            for (int x = 0; x < tw; x++)
            {
                int n = rnd.Next(-7, 8);
                px[y * tw + x] = new Color32((byte)Mathf.Clamp(c0.r + n, 0, 255), (byte)Mathf.Clamp(c0.g + n * 2, 0, 255), (byte)Mathf.Clamp(c0.b + n, 0, 255), 255);
            }
        }
        System.Action<float, float, float, float> cizgi = (x0, y0, x1, y1) =>
        {
            float uz = Mathf.Max(Mathf.Abs(x1 - x0), Mathf.Abs(y1 - y0));
            int adim = Mathf.Max(1, Mathf.CeilToInt(uz * PPM * 2));
            for (int i = 0; i <= adim; i++)
            {
                float t = i / (float)adim;
                float mx = Mathf.Lerp(x0, x1, t), my = Mathf.Lerp(y0, y1, t);
                int cx = Mathf.RoundToInt((mx + W / 2 + PAY) * PPM), cy = Mathf.RoundToInt((my + L / 2 + PAY) * PPM);
                for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++)
                    {
                        int X = cx + dx, Y = cy + dy; if (X < 0 || Y < 0 || X >= tw || Y >= th) continue;
                        px[Y * tw + X] = new Color32(236, 240, 232, 255);
                    }
            }
        };
        System.Action<float, float, float, float, float> yay = (cx, cy, r, a0, a1) =>
        {
            int n = 160; float onceX = 0, onceY = 0;
            for (int i = 0; i <= n; i++)
            {
                float t = Mathf.Lerp(a0, a1, i / (float)n);
                float x = cx + Mathf.Cos(t) * r, y = cy + Mathf.Sin(t) * r;
                if (i > 0) cizgi(onceX, onceY, x, y);
                onceX = x; onceY = y;
            }
        };
        float hw = W / 2, hl = L / 2;
        cizgi(-hw, -hl, hw, -hl); cizgi(-hw, hl, hw, hl); cizgi(-hw, -hl, -hw, hl); cizgi(hw, -hl, hw, hl);
        cizgi(-hw, 0, hw, 0); yay(0, 0, 9.15f, 0, Mathf.PI * 2);
        foreach (var s in new[] { -1f, 1f })
        {
            float g = s * hl;
            cizgi(-20.16f, g, -20.16f, g - s * 16.5f); cizgi(20.16f, g, 20.16f, g - s * 16.5f); cizgi(-20.16f, g - s * 16.5f, 20.16f, g - s * 16.5f);
            cizgi(-9.16f, g, -9.16f, g - s * 5.5f); cizgi(9.16f, g, 9.16f, g - s * 5.5f); cizgi(-9.16f, g - s * 5.5f, 9.16f, g - s * 5.5f);
            float py = g - s * 11; yay(0, py, .2f, 0, Mathf.PI * 2);
            // ceza yayı: ceza sahası dışında kalan kısım
            float aci = Mathf.Acos(5.5f / 9.15f);
            if (s > 0) yay(0, py, 9.15f, -Mathf.PI / 2 - aci, -Mathf.PI / 2 + aci);
            else yay(0, py, 9.15f, Mathf.PI / 2 - aci, Mathf.PI / 2 + aci);
            foreach (var k in new[] { -1f, 1f }) yay(k * hw, g, 1, s > 0 ? (k > 0 ? Mathf.PI : -Mathf.PI / 2) : (k > 0 ? Mathf.PI / 2 : 0), s > 0 ? (k > 0 ? Mathf.PI * 1.5f : 0) : (k > 0 ? Mathf.PI : Mathf.PI / 2));
        }
        yay(0, 0, .2f, 0, Mathf.PI * 2);
        tex.SetPixels32(px); tex.Apply(true);
        var cim = GameObject.CreatePrimitive(PrimitiveType.Quad); cim.name = "cim"; Destroy(cim.GetComponent<Collider>());
        cim.transform.SetParent(transform, false);
        cim.transform.localRotation = Quaternion.Euler(90, 0, 0);
        cim.transform.localScale = new Vector3(W + 2 * PAY, L + 2 * PAY, 1);
        var m = Boya(opak, Color.white, tex, .08f); cim.GetComponent<Renderer>().sharedMaterial = m;
        cim.GetComponent<Renderer>().shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
        // dış zemin (pist)
        var dis = Kutu("pist", new Vector3(0, -.06f, 0), new Vector3(W + 2 * PAY + 24, .1f, L + 2 * PAY + 24), Boya(opak, new Color(.24f, .42f, .22f), null, .05f), null, false);
        dis.GetComponent<Renderer>().receiveShadows = true;
    }

    // ---------- kale ----------
    void Kale(float s, Material beyaz)
    {
        float g = s * L / 2, hy = Mac.KALE_YARI, h = Mac.KALE_Y, d = 2.2f;
        Silindir(new Vector3(-hy, 0, g), new Vector3(-hy, h, g), .06f, beyaz);
        Silindir(new Vector3(hy, 0, g), new Vector3(hy, h, g), .06f, beyaz);
        Silindir(new Vector3(-hy - .06f, h, g), new Vector3(hy + .06f, h, g), .06f, beyaz);
        // arka çerçeve
        var gri = Boya(opak, new Color(.8f, .8f, .82f), null, .3f);
        Silindir(new Vector3(-hy, h, g), new Vector3(-hy, 0, g + s * d), .03f, gri);
        Silindir(new Vector3(hy, h, g), new Vector3(hy, 0, g + s * d), .03f, gri);
        Silindir(new Vector3(-hy, 0, g + s * d), new Vector3(hy, 0, g + s * d), .03f, gri);
        // ağ: kesik malzeme, yordamsal ağ dokusu
        var ag = AgDokusu();
        var agm = new Material(kesik); agm.mainTexture = ag; agm.mainTextureScale = new Vector2(16, 5); agm.color = new Color(.95f, .95f, .95f);
        AgYuz(new Vector3(-hy, h, g), new Vector3(hy, h, g), new Vector3(hy, 0, g + s * d), new Vector3(-hy, 0, g + s * d), agm, new Vector2(16, 6));
        AgYuz(new Vector3(-hy, h, g), new Vector3(-hy, 0, g + s * d), new Vector3(-hy, 0, g), new Vector3(-hy, 0, g), agm, new Vector2(5, 6));
        AgYuz(new Vector3(hy, h, g), new Vector3(hy, 0, g + s * d), new Vector3(hy, 0, g), new Vector3(hy, 0, g), agm, new Vector2(5, 6));
    }

    static Texture2D agDoku;
    static Texture2D AgDokusu()
    {
        if (agDoku != null) return agDoku;
        int n = 32; agDoku = new Texture2D(n, n, TextureFormat.RGBA32, true) { wrapMode = TextureWrapMode.Repeat };
        var p = new Color32[n * n];
        for (int y = 0; y < n; y++) for (int x = 0; x < n; x++) p[y * n + x] = (x < 3 || y < 3) ? new Color32(255, 255, 255, 255) : new Color32(255, 255, 255, 0);
        agDoku.SetPixels32(p); agDoku.Apply(true);
        return agDoku;
    }

    void AgYuz(Vector3 a, Vector3 b, Vector3 c, Vector3 d, Material m, Vector2 tekrar)
    {
        var g = new GameObject("ag"); g.transform.SetParent(transform, false);
        var mesh = new Mesh();
        mesh.vertices = new[] { a, b, c, d, a, b, c, d };
        mesh.uv = new[] { new Vector2(0, tekrar.y), new Vector2(tekrar.x, tekrar.y), new Vector2(tekrar.x, 0), new Vector2(0, 0), new Vector2(0, tekrar.y), new Vector2(tekrar.x, tekrar.y), new Vector2(tekrar.x, 0), new Vector2(0, 0) };
        mesh.triangles = new[] { 0, 1, 2, 0, 2, 3, 4, 6, 5, 4, 7, 6 };
        mesh.RecalculateNormals(); mesh.RecalculateBounds();
        g.AddComponent<MeshFilter>().sharedMesh = mesh;
        var r = g.AddComponent<MeshRenderer>(); var mm = new Material(m); mm.mainTextureScale = Vector2.one; r.sharedMaterial = mm;
        r.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.On;
    }

    // ---------- panolar ----------
    void Panolar(TakimlarVeri veri)
    {
        var p = veri.panolar; if (p == null || p.Count == 0) return;
        float yuk = .9f, gen = 6f;
        var konumlar = new List<(Vector3, float)>();
        for (float x = -W / 2 + 3; x <= W / 2 - 3; x += gen + .2f) { konumlar.Add((new Vector3(x, yuk / 2, L / 2 + 4.2f), 0)); konumlar.Add((new Vector3(x, yuk / 2, -L / 2 - 4.2f), 180)); }
        for (float y = -L / 2 + 3; y <= L / 2 - 3; y += gen + .2f) { konumlar.Add((new Vector3(-W / 2 - 4.5f, yuk / 2, y), -90)); konumlar.Add((new Vector3(W / 2 + 4.5f, yuk / 2, y), 90)); }
        foreach (var k in konumlar)
        {
            var g = Kutu("pano", k.Item1, new Vector3(gen, yuk, .12f), new Material(opak));
            g.transform.localRotation = Quaternion.Euler(0, k.Item2, 0);
            panoZemin.Add(g.GetComponent<Renderer>());
            var t = new GameObject("yazi"); t.transform.SetParent(g.transform, false);
            t.transform.localPosition = new Vector3(0, 0, -.52f); t.transform.localScale = new Vector3(1f / gen, 1f / yuk, 1);
            var tm = t.AddComponent<TextMesh>(); tm.font = yazi; tm.fontSize = 48; tm.characterSize = .045f; tm.anchor = TextAnchor.MiddleCenter; tm.fontStyle = FontStyle.Bold;
            var mr = t.GetComponent<MeshRenderer>(); mr.sharedMaterial = yaziMat != null ? yaziMat : yazi.material; mr.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            panoYazi.Add(tm);
        }
        PanoCevir(veri);
    }

    TakimlarVeri panoVeri;
    void PanoCevir(TakimlarVeri v)
    {
        panoVeri = v; var p = v.panolar; int n = p.Count;
        for (int i = 0; i < panoYazi.Count; i++)
        {
            var b = p[(i * 5 + panoTur * 3) % n];
            panoZemin[i].sharedMaterial.color = Veri.Renk(b.z, Color.black);
            if (panoZemin[i].sharedMaterial.IsKeywordEnabled("_EMISSION") == false && panoZemin[i].sharedMaterial.HasProperty("_EmissionColor"))
            { panoZemin[i].sharedMaterial.EnableKeyword("_EMISSION"); }
            if (panoZemin[i].sharedMaterial.HasProperty("_EmissionColor")) panoZemin[i].sharedMaterial.SetColor("_EmissionColor", Veri.Renk(b.z, Color.black) * .35f);
            panoYazi[i].text = b.t; panoYazi[i].color = Veri.Renk(b.y, Color.white);
            float olc = Mathf.Min(.045f, .045f * 18f / Mathf.Max(8, b.t.Length));
            panoYazi[i].characterSize = olc;
        }
    }

    void Update()
    {
        if (panoVeri == null) return;
        panoSaat += Time.deltaTime;
        if (panoSaat >= 7) { panoSaat = 0; panoTur++; PanoCevir(panoVeri); }
    }

    // ---------- tribünler ----------
    void Tribunler(TakimVeri ev, TakimVeri dep)
    {
        var seyirci = SeyirciDokusu(ev, dep);
        var beton = Boya(opak, new Color(.55f, .56f, .6f), null, .1f);
        var cati = Boya(opak, new Color(.82f, .84f, .88f), null, .4f);
        float bas = PAY + 3.5f;
        // dört kenar: uzun kenarlar daha büyük
        Tribun(new Vector3(0, 0, L / 2 + bas), 180, W + 30, 26, seyirci, beton, cati);
        Tribun(new Vector3(0, 0, -L / 2 - bas), 0, W + 30, 26, seyirci, beton, cati);
        Tribun(new Vector3(-W / 2 - bas, 0, 0), 90, L + 30, 34, seyirci, beton, cati);
        Tribun(new Vector3(W / 2 + bas, 0, 0), -90, L + 30, 34, seyirci, beton, cati);
    }

    void Tribun(Vector3 yer, float don, float gen, int sira, Texture2D seyirci, Material beton, Material cati)
    {
        var kok = new GameObject("tribun"); kok.transform.SetParent(transform, false);
        kok.transform.localPosition = yer; kok.transform.localRotation = Quaternion.Euler(0, don, 0);
        // basamaklar tek ağ: her sıra bir yükselti + bir oturma yüzeyi; seyirci dokusu oturma yüzeylerinde
        float d = .85f, h = .45f;
        var v = new List<Vector3>(); var uv = new List<Vector2>(); var t = new List<int>();
        for (int i = 0; i < sira; i++)
        {
            float z0 = -i * d, z1 = -(i + 1) * d, y0 = 1.2f + i * h, y1 = y0 + h;
            int b = v.Count;
            // dik yüz (seyirci gövdeleri görünsün diye dokulu)
            v.Add(new Vector3(-gen / 2, y0, z0)); v.Add(new Vector3(gen / 2, y0, z0)); v.Add(new Vector3(gen / 2, y1, z0)); v.Add(new Vector3(-gen / 2, y1, z0));
            float u = gen / 4f, vv0 = i / (float)sira, vv1 = (i + .5f) / sira;
            uv.Add(new Vector2(0, vv0)); uv.Add(new Vector2(u, vv0)); uv.Add(new Vector2(u, vv1)); uv.Add(new Vector2(0, vv1));
            t.AddRange(new[] { b, b + 1, b + 2, b, b + 2, b + 3 });
            b = v.Count;
            v.Add(new Vector3(-gen / 2, y1, z0)); v.Add(new Vector3(gen / 2, y1, z0)); v.Add(new Vector3(gen / 2, y1, z1)); v.Add(new Vector3(-gen / 2, y1, z1));
            uv.Add(new Vector2(0, vv1)); uv.Add(new Vector2(u, vv1)); uv.Add(new Vector2(u, (i + 1f) / sira)); uv.Add(new Vector2(0, (i + 1f) / sira));
            t.AddRange(new[] { b, b + 1, b + 2, b, b + 2, b + 3 });
        }
        var mesh = new Mesh(); mesh.indexFormat = UnityEngine.Rendering.IndexFormat.UInt32;
        mesh.SetVertices(v); mesh.SetUVs(0, uv); mesh.SetTriangles(t, 0); mesh.RecalculateNormals(); mesh.RecalculateBounds();
        var g = new GameObject("basamak"); g.transform.SetParent(kok.transform, false);
        g.AddComponent<MeshFilter>().sharedMesh = mesh;
        var r = g.AddComponent<MeshRenderer>(); var m = Boya(opak, Color.white, seyirci, .05f); r.sharedMaterial = m;
        // ön duvar, arka duvar, yanlar
        float derin = sira * d, tepe = 1.2f + sira * h;
        Kutu("onduvar", new Vector3(0, .6f, .1f), new Vector3(gen, 1.2f, .2f), beton, kok.transform);
        Kutu("arka", new Vector3(0, tepe / 2 + 2, -derin - .3f), new Vector3(gen + 1, tepe + 4, .6f), beton, kok.transform);
        Kutu("altyapi", new Vector3(0, tepe / 2 - .4f, -derin / 2 - .5f), new Vector3(gen, tepe - .8f, derin - .6f), beton, kok.transform, false);
        // çatı: arkadan öne eğik, ince
        var c = Kutu("cati", new Vector3(0, tepe + 5.5f, -derin * .45f), new Vector3(gen + 2, .35f, derin * 1.05f), cati, kok.transform);
        c.transform.localRotation = Quaternion.Euler(-7, 0, 0);
        for (float x = -gen / 2 + 4; x <= gen / 2 - 4; x += 16) Kutu("dikme", new Vector3(x, (tepe + 5) / 2 + .3f, -derin - .1f), new Vector3(.5f, tepe + 5, .5f), beton, kok.transform);
    }

    static Texture2D SeyirciDokusu(TakimVeri ev, TakimVeri dep)
    {
        int w = 256, h = 256; var tex = new Texture2D(w, h, TextureFormat.RGB24, true) { wrapMode = TextureWrapMode.Repeat, filterMode = FilterMode.Bilinear };
        var p = new Color32[w * h];
        Color[] renk = { Veri.Renk(ev.c1, Color.red), Veri.Renk(ev.c2, Color.yellow), Veri.Renk(dep.c1, Color.blue), new Color(.15f, .15f, .18f), new Color(.85f, .85f, .85f), new Color(.3f, .25f, .22f) };
        var rnd = new System.Random(1923);
        var zemin = new Color32(48, 50, 58, 255);
        for (int i = 0; i < p.Length; i++) p[i] = zemin;
        // her hücre bir seyirci: gövde (forma rengi) + baş (ten)
        int hx = 8, hy = 8;
        for (int cy = 0; cy < h / hy; cy++)
            for (int cx = 0; cx < w / hx; cx++)
            {
                if (rnd.NextDouble() < .06) continue; // boş koltuk
                double r = rnd.NextDouble();
                Color g = r < .55 ? renk[0] : r < .72 ? renk[1] : r < .8 ? renk[2] : renk[3 + rnd.Next(3)];
                Color ten = Color.Lerp(new Color(.95f, .78f, .62f), new Color(.45f, .3f, .2f), (float)rnd.NextDouble() * .7f);
                int ox = cx * hx + rnd.Next(0, 2), oy = cy * hy;
                for (int y = 0; y < 5; y++) for (int x = 1; x < 7; x++) Px(p, w, h, ox + x, oy + y, g);
                for (int y = 5; y < 8; y++) for (int x = 2; x < 6; x++) Px(p, w, h, ox + x, oy + y, ten);
            }
        tex.SetPixels32(p); tex.Apply(true);
        return tex;
    }

    static void Px(Color32[] p, int w, int h, int x, int y, Color c) { if (x >= 0 && y >= 0 && x < w && y < h) p[y * w + x] = c; }

    // ---------- ışık kuleleri ----------
    void IsikKuleleri()
    {
        var celik = Boya(opak, new Color(.6f, .62f, .66f), null, .5f);
        var lamba = new Material(isik);
        foreach (var sx in new[] { -1, 1 }) foreach (var sy in new[] { -1, 1 })
            {
                var a = new Vector3(sx * (W / 2 + 30), 0, sy * (L / 2 + 26));
                Silindir(a, a + Vector3.up * 44, .7f, celik);
                var kafa = Kutu("isik", a + Vector3.up * 45, new Vector3(9, 4, .6f), celik);
                kafa.transform.LookAt(transform.position + Vector3.up * 2);
                var yuz = Kutu("lamba", Vector3.zero, new Vector3(.95f, .85f, .2f), lamba, kafa.transform, false);
                yuz.transform.localPosition = new Vector3(0, 0, .55f);
            }
    }
}
