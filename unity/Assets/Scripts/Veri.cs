// Kaptan Mecit (Unity karşılaştırma prototipi) — veri: Kaptan Mecit 3'ün kadroları ve CMU hareket kayıtları.
// Kaynak dosyalar km3/veri/takimlar.json ve km3/veri/hareket.json'dan üretilir (unity/OKU.md).
using System;
using System.Collections.Generic;
using UnityEngine;

[Serializable] public class OyuncuVeri { public string n; public int no; public string rol; public float fx, fy; public string ten, sac; }
[Serializable] public class TakimVeri { public string ad, kisa, c1, c2; public List<OyuncuVeri> oy; }
[Serializable] public class PanoVeri { public string t, z, y; }
[Serializable] public class TakimlarVeri { public List<TakimVeri> takimlar; public List<PanoVeri> panolar; }

[Serializable] public class KlipVeri { public string ad; public float hiz, adim, temas; public int kare; public float[] kok_y; public float[] q; }
[Serializable] public class HareketVeri { public string kaynak; public List<KlipVeri> klipler; }

// Bir hareket klibi: kare × kemik dörtlükleri (kemik sırası Futbolcu.KEMIK ile aynı)
public class Klip
{
    public string ad; public float hiz, adim, temas; public int n;
    public Quaternion[][] Q; public float[] kokY;

    public Klip(KlipVeri v, int kemikSay)
    {
        ad = v.ad; hiz = v.hiz; adim = v.adim; temas = v.temas; n = v.kare; kokY = v.kok_y;
        Q = new Quaternion[n][];
        for (int f = 0; f < n; f++)
        {
            Q[f] = new Quaternion[kemikSay];
            for (int b = 0; b < kemikSay; b++)
            {
                int i = (f * kemikSay + b) * 4;
                Q[f][b] = new Quaternion(v.q[i], v.q[i + 1], v.q[i + 2], v.q[i + 3]);
            }
        }
    }

    static int Mod(int a, int n) { int r = a % n; return r < 0 ? r + n : r; }

    // evre 0..1; döngülü kliplerde son kareden ilk kareye sarar
    public void Ornek(float evre, bool dongu, Quaternion[] cikis)
    {
        float x = evre * (dongu ? n : n - 1);
        int i0 = Mathf.FloorToInt(x); float t = x - i0;
        int a = dongu ? Mod(i0, n) : Mathf.Clamp(i0, 0, n - 1);
        int b = dongu ? Mod(i0 + 1, n) : Mathf.Clamp(i0 + 1, 0, n - 1);
        for (int k = 0; k < cikis.Length; k++) cikis[k] = Quaternion.Slerp(Q[a][k], Q[b][k], t);
    }

    public float Kok(float evre, bool dongu)
    {
        float x = evre * (dongu ? n : n - 1);
        int i0 = Mathf.FloorToInt(x); float t = x - i0;
        int a = dongu ? Mod(i0, n) : Mathf.Clamp(i0, 0, n - 1);
        int b = dongu ? Mod(i0 + 1, n) : Mathf.Clamp(i0 + 1, 0, n - 1);
        return Mathf.Lerp(kokY[a], kokY[b], t);
    }
}

public static class Veri
{
    public static TakimlarVeri Takimlar;
    public static Dictionary<string, Klip> Klipler = new Dictionary<string, Klip>();

    public static void Yukle(TextAsset takim, TextAsset hareket)
    {
        Takimlar = JsonUtility.FromJson<TakimlarVeri>(takim.text);
        var h = JsonUtility.FromJson<HareketVeri>(hareket.text);
        foreach (var k in h.klipler) Klipler[k.ad] = new Klip(k, Futbolcu.KEMIK.Length);
    }

    public static Color Renk(string hex, Color yedek)
    {
        Color c;
        return ColorUtility.TryParseHtmlString(hex, out c) ? c : yedek;
    }
}
