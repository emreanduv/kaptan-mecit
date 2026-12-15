#!/usr/bin/env python3
"""Kaptan Mecit 3 — yere düşme / kalkış zinciri için Mixamo klipleri (Futbol Oyun Paketi) veri/hareket.json'a eklenir.

Emre (15 Ara 2026): "kayarak müdahalede oyuncu komik ve keskin düşüyor… daha kaliteli, gerçekçi olsun".
Eklenenler (hepsi kaydın kendi zamanıyla, 30 fps özgün):
  kalk    yüzüstü yerden kalkış                         (standing up)
  yerde   yüzüstü yerde kalış, döngü                     (fallen idle)
"dusme" (soccer trip) yüzüstü biter; "kalk" ve "yerde" yüzüstü başlar ama kayıtlarda gövde başka yöne dönük.
Bu yüzden ikisi, başlangıçtaki gövde yönü düşüşün son karesine oturacak biçimde dikey eksen çevresinde döndürülür
(yoksa yerde yatan oyuncu kalkarken kendi çevresinde dönerdi).
Ham FBX'ler gizli mranduv-studio/assets/mixamo/futbol'da; önce mixamo_cikar.py ile npz'ye çevrilir.
Kullanım: python3 mixamo_ekle.py <npz klasörü> <hareket.json>
"""
import json, math, sys, numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from donustur import aktar

AYAKTA = .97     # Mixamo X Bot'un ayaktaki kalça yüksekliği (düşüş kaydının ilk karesi)

def yukle(kok, ad):
    d = np.load(f'{kok}/{ad}.npz')
    return d['P'].copy(), [str(x) for x in d['adlar']], float(d['fps'])

def govde_yonu(P, adlar, f):
    j = adlar.index
    v = P[f, j('Head')] - P[f, j('Hips')]
    return math.atan2(v[0], v[2])

def dondur(P, adlar, aci):
    """Bütün klibi ilk karedeki kalça çevresinde dikey eksende döndürür."""
    j = adlar.index
    c, s = math.cos(aci), math.sin(aci)
    m = P[0, j('Hips')].copy(); m[1] = 0
    Q = P - m
    x = Q[..., 0] * c + Q[..., 2] * s
    z = -Q[..., 0] * s + Q[..., 2] * c
    Q[..., 0] = x; Q[..., 2] = z
    return Q + m


def kalca_yonu(P, adlar, f):
    """Bizim iskelette (aktarımdan sonra) kalça kemiğinin 'yukarı' ekseninin yataydaki açısı (derece)."""
    from donustur import KEMIK
    x, y, z, w = aktar(adlar, P[f:f + 1], adlar.index)[0][KEMIK.index('kalca')]
    qv = np.array([x, y, z]); v = np.array([0., 1., 0.]); t = 2 * np.cross(qv, v); u = v + w * t + np.cross(qv, t)
    return math.degrees(math.atan2(u[0], u[2]))

def hizala(P, adlar, hedef_derece):
    """Klibi, ilk karesindeki kalça yönü hedefe oturacak biçimde döndürür (aktarım sonrası açı ölçülerek)."""
    for _ in range(3):
        fark = (hedef_derece - kalca_yonu(P, adlar, 0) + 180) % 360 - 180
        if abs(fark) < .5: break
        P = dondur(P, adlar, math.radians(fark))
    return P

def klip(P, adlar, fps, ad, a=0, b=None, adim=1, ayakta=None):
    P = P[a:b:adim]
    j = adlar.index
    h = P[:, j('Hips')]
    ay = float(h[0, 1]) if ayakta is None else ayakta
    olcek = .92 / ay
    def oran(v):
        v = v - v[0]; s = v[np.argmax(np.abs(v))]
        return [round(float(x), 3) for x in (v / s if abs(s) > 1e-3 else v * 0)]
    return {'ad': ad, 'kare': aktar(adlar, P, j), 'kok_y': [round(float(v), 4) for v in (h[:, 1] - ay) * olcek],
            'yan': oran(h[:, 0]), 'ileri': oran(h[:, 2]), 'fps': fps / adim, 'sure': round(len(P) * adim / fps, 3),
            'kaynak': 'Mixamo (Adobe), Futbol Oyun Paketi'}

def main():
    kok, cikti = sys.argv[1], sys.argv[2]
    j = json.load(open(cikti))
    Pd, ad_d, _ = yukle(kok, 'soccer trip')
    hedef = kalca_yonu(Pd, ad_d, len(Pd) - 1)     # düşüşün son karesinde gövdenin yerdeki yönü (bizim iskelette)
    yeni = {}
    for ad, dosya, a, b, adim in [('kalk', 'standing up', 0, 51, 1), ('yerde', 'fallen idle', 0, 40, 2)]:
        P, adlar, fps = yukle(kok, dosya)
        P = hizala(P, adlar, hedef)
        print(ad, 'kalça yönü', round(kalca_yonu(P, adlar, 0)), 'hedef', round(hedef))
        yeni[ad] = klip(P, adlar, fps, ad, a, b, adim, AYAKTA)
    # 'soccer tackle' (yandan, uçarak kayma) denendi: ilk karelerde gövde ters dönüyor, komik duruyordu; alınmadı (15 Ara 2026).
    for ad, k in yeni.items():
        j['klipler'][ad] = k
        print(ad, len(k['kare']), 'kare', k['sure'], 's', 'kök', min(k['kok_y']), max(k['kok_y']))
    j['kaynak_mixamo'] = 'Mixamo (Adobe): kaleci, kayma, düşme ve kalkış, sevinç, taç. Ham dosyalar dağıtılmaz; yalnız oyun içinde.'
    json.dump(j, open(cikti, 'w'), separators=(',', ':'))

if __name__ == '__main__':
    main()
