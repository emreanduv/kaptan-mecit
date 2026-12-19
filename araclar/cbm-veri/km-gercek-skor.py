#!/usr/bin/env python3
"""Kaptan Mecit · gerçek sonuçlar (Challenge modu, G145; 19 Ara 2026).

km3/veri/fikstur.json'daki gerçek fikstürün biten maçlarına gerçek skoru ekler: [ev, dep] -> [ev, dep, ev golü, dep golü].
Kaynak: emreanduv.github.io veri/gercek-dunya/v1/maclar-<lig>.json (openfootball, kamu malı). Fikstür bu dosyalardan aynı
sırayla kurulduğu için maçlar hafta içi sırayla eşlenir; eşleşme tutarsızsa (aynı gerçek kulüp iki ayrı oyun kulübüne denk
gelirse) o lig atlanır. Kulüpler oyunda türetilmiş adlarıyla kalır; yalnız skor girer.

    python3 km-gercek-skor.py <gercek-dunya/v1 dizini> <kaptan-mecit>
"""
import collections, json, os, sys
gd, kok = sys.argv[1], sys.argv[2]
fp = f'{kok}/km3/veri/fikstur.json'
FX = json.load(open(fp))
for lg, haftalar in FX['ligler'].items():
    p = f'{gd}/maclar-{lg}.json'
    if not os.path.exists(p): continue
    M = json.load(open(p))['maclar']
    H = collections.defaultdict(list)
    for x in M.values(): H[x['hafta']].append(x)
    hs = sorted(H)
    if len(hs) != len(haftalar): print('atlandı (hafta sayısı)', lg); continue
    es, ok = {}, True
    for wi, h in enumerate(hs):
        if len(H[h]) != len(haftalar[wi]): ok = False; break
        for j, x in enumerate(H[h]):
            a, b = haftalar[wi][j][:2]
            for t, k in ((x['evk'], a), (x['depk'], b)):
                if es.setdefault(t, k) != k: ok = False
    if not ok: print('atlandı (eşleşme)', lg); continue
    n = 0
    for wi, h in enumerate(hs):
        for j, x in enumerate(H[h]):
            mc = haftalar[wi][j][:2]
            if x.get('durum') == 'bitti' and isinstance(x.get('s'), list) and len(x['s']) == 2:
                mc += [int(x['s'][0]), int(x['s'][1])]; n += 1
            haftalar[wi][j] = mc
    print(lg, 'gerçek skor', n)
json.dump(FX, open(fp, 'w'), ensure_ascii=False, separators=(',', ':'))
