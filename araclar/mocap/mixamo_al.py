#!/usr/bin/env python3
"""Kaptan Mecit 3 — Mixamo hareketleri (Futbol Oyun Paketi) → bizim 16 kemikli iskelet, veri/hareket.json'a eklenir.

Ham FBX'ler public repoya konmaz (Mixamo şartları): gizli mranduv-studio/assets/mixamo/futbol. Önce her FBX
mixamo_cikar.py ile eklem konumlarına (npz) çevrilir; bu betik donustur.py'nin yön hizalamalı aktarımını kullanır.

Klipler (hepsi kaydın kendi zamanıyla; oyun kendi süresine göre örnekler):
  plonjon_sol  kaleci, karakterin soluna (+X) plonjon ve kalkış        (goalkeeper diving save)
  plonjon_sag  kaleci, karakterin sağına (-X) plonjon ve kalkış        (goalkeeper diving save (2))
  tutma        kaleci, orta yükseklikte topu göğse alma                  (goalkeeper catch (2))
  kayma        kayarak müdahale, ayaklar önde                            (soccer tackle (2))
  sevinc       gol sevinci: iki yumruk havada, döngü                     (Cheering)
  sevinc2      gol sevinci: kollar havada zafer, döngü                   (Victory, 40-180. kareler)
  dusme        faulle çelme yiyip öne düşme                              (soccer trip)
  tac          taç atışı: top başın arkasında, adım, iki elle atış       (throw in)
  gk_hazir     kaleci hazır bekleyiş, topsuz, döngü                      (goalkeeper idle)
  gk_tutus     kaleci topu göğsünde tutarak bekler, döngü               (goalkeeper idle (2))
  gk_yuvarla   kaleci topu yerden yuvarlar (bırakış özgün 33. kare)     (goalkeeper pass)
  gk_atis      kaleci elle uzağa atar (bırakış 44. kare)                 (goalkeeper overhand throw)
  gk_vole      kaleci topu bırakıp havadan vurur (temas 64. kare)        (goalkeeper drop kick)
  makas        makas / rövaşata vuruşu (temas 25. kare)                  (scissor kick)
Her klipte: kare (16 dördey), kok_y (kalça yüksekliği - ayakta yükseklik, bizim ölçekte), yan (yanal yolun 0→1 oranı),
ileri (ileri yolun 0→1 oranı), fps.
Kullanım: python3 mixamo_al.py <npz klasörü> <hareket.json>
"""
import json, sys, numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from donustur import aktar

def klip(yol, ad, a=0, b=None, adim=1):
    d = np.load(yol); P = d['P']; adlar = [str(x) for x in d['adlar']]; fps = float(d['fps'])
    P = P[a:b:adim]
    j = adlar.index
    h = P[:, j('Hips')]
    ayakta = float(h[0, 1])
    olcek = .92 / ayakta          # bizim mankenin kalça yüksekliği ≈ 0,92 m (dizler bükükken bacak boyu ölçek vermez)
    def oran(v):
        v = v - v[0]; s = v[np.argmax(np.abs(v))]
        return [round(float(x), 3) for x in (v / s if abs(s) > 1e-3 else v * 0)]
    return {'ad': ad, 'kare': aktar(adlar, P, j), 'kok_y': [round(float(v), 4) for v in (h[:, 1] - ayakta) * olcek],
            'yan': oran(h[:, 0]), 'ileri': oran(h[:, 2]), 'fps': fps / adim, 'sure': round(len(P) * adim / fps, 3),
            'kaynak': 'Mixamo (Adobe), Futbol Oyun Paketi'}

def main():
    kok, cikti = sys.argv[1], sys.argv[2]
    j = json.load(open(cikti))
    yeni = {
        'plonjon_sol': klip(f'{kok}/goalkeeper diving save.npz', 'plonjon_sol', 0, 94, 2),
        'plonjon_sag': klip(f'{kok}/goalkeeper diving save (2).npz', 'plonjon_sag', 0, 96, 2),
        'tutma': klip(f'{kok}/goalkeeper catch (2).npz', 'tutma'),
        'kayma': klip(f'{kok}/soccer tackle (2).npz', 'kayma', 0, 54, 2),
        'sevinc': klip(f'{kok}/Cheering.npz', 'sevinc', 0, 88, 2),
        'sevinc2': klip(f'{kok}/Victory.npz', 'sevinc2', 40, 180, 2),
        'dusme': klip(f'{kok}/soccer trip.npz', 'dusme', 0, 47, 1),
        'tac': klip(f'{kok}/throw in.npz', 'tac', 0, 84, 2),
        'gk_hazir': klip(f'{kok}/goalkeeper idle.npz', 'gk_hazir', 0, 140, 2),
        'gk_tutus': klip(f'{kok}/goalkeeper idle (2).npz', 'gk_tutus', 0, 100, 2),
        'gk_yuvarla': klip(f'{kok}/goalkeeper pass.npz', 'gk_yuvarla', 0, 94, 2),
        'gk_atis': klip(f'{kok}/goalkeeper overhand throw.npz', 'gk_atis', 0, 86, 2),
        'gk_vole': klip(f'{kok}/goalkeeper drop kick.npz', 'gk_vole', 0, 118, 2),
        'makas': klip(f'{kok}/scissor kick.npz', 'makas', 0, 84, 2),
    }
    for ad, k in yeni.items():
        j['klipler'][ad] = k
        print(ad, len(k['kare']), 'kare', k['sure'], 's', 'kök', min(k['kok_y']), max(k['kok_y']))
    j['kaynak_mixamo'] = 'Mixamo (Adobe): plonjon, tutma, kayma. Ham dosyalar dağıtılmaz; yalnız oyun içinde.'
    json.dump(j, open(cikti, 'w'), separators=(',', ':'))

if __name__ == '__main__':
    main()
