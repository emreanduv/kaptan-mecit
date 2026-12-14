#!/usr/bin/env python3
"""Kaptan Mecit 3 — oynanabilir 2. ligler (Gelişim Defteri G40; Champion Battle Manager 4.10.0'ın karşılığı).

CBM'deki gibi: her ülkenin 2. ligi o ülkenin gerçek şehirlerinden (üst ligde kulübü olmayanlar) kurulan 18 kulüpten oluşur;
kulüp adı "<Şehir> <Renk>-<Renk>", kısaltma şehrin ilk iki harfi + rengin ilk harfi. Şehir listesi ve lig adları CBM'nin
kendi verisinden (sehirler.json, CBM 4.10 paketinden çıkarıldı). Kulüp gücü CBM ölçüsünde (2-6, sıra ilerledikçe azalır).
Oyuncular kurmacadır (2. ligler için gerçek kadro verisi yok; kural: veri yoksa kurmaca isim, uydurma "gerçek" isim yok):
adlar o ülkenin üst lig havuzundaki türetilmiş soyadlarının hecelerinden kurulur, yetenek üst ligin en zayıf kulüplerinin
~%78'i (CBM: 2. lig itibarı üst ligin ~%78'i).

Çıktı: km3/veri/altlig.json → {"ligler": [...], "havuz": {"tr2:tr2-1": [[no, ad, mevki, yan, ca], ...]}}.
Haftalık kadro güncellemesi (km28.mjs → takimlar.json, taktik.json) bu dosyaya dokunmaz; oyun açılışta ikisini birleştirir.
Kullanım: python3 araclar/alt-lig/alt_lig_yap.py km3/veri
"""
import json, random, sys, os, hashlib

V = sys.argv[1] if len(sys.argv) > 1 else 'km3/veri'
K = os.path.dirname(os.path.abspath(__file__))
S = json.load(open(os.path.join(K, 'sehirler.json'), encoding='utf-8'))
T = json.load(open(os.path.join(V, 'takimlar.json'), encoding='utf-8'))
H = json.load(open(os.path.join(V, 'taktik.json'), encoding='utf-8'))['havuz']
RENK = [["Kırmızı", "#C8102E"], ["Beyaz", "#F2F2F2"], ["Mavi", "#1F5FB4"], ["Siyah", "#141414"], ["Sarı", "#F5C400"], ["Yeşil", "#0B7A3B"],
        ["Lacivert", "#0B2A6B"], ["Gök Mavi", "#6CADDF"], ["Bordo", "#7A1F3D"], ["Turuncu", "#E35205"], ["Mor", "#5B2A86"]]
KADRO = [("KL", 1), ("KL", 12), ("SĞB", 2), ("STP", 4), ("STP", 5), ("SLB", 3), ("DOS", 6), ("MOS", 8), ("MOS", 14), ("OOS", 10),
         ("SĞK", 7), ("SLK", 11), ("SF", 9), ("SF", 19), ("STP", 15), ("SĞB", 22), ("SLB", 13), ("DOS", 16), ("MOS", 18), ("OOS", 20),
         ("SĞK", 17), ("SF", 21)]   # 22 kişi: ilk 13 asıl kadro, gerisi yedek

def tohum(s): return int(hashlib.md5(s.encode()).hexdigest()[:8], 16)
def buyuk(s): return s.replace('i', 'İ').replace('ı', 'I').upper()

def heceler(adlar):
    H2 = []
    for a in adlar:
        sn = a.split('. ', 1)[-1]
        if len(sn) >= 4: H2.append(sn)
    return H2

def ad_uret(r, soyadlar, kullanilan):
    for _ in range(200):
        a, b = r.choice(soyadlar), r.choice(soyadlar)
        k1 = r.randint(2, max(2, len(a) // 2 + 1)); k2 = r.randint(max(1, len(b) // 2 - 1), len(b) - 2)
        s = (a[:k1] + b[k2:]).capitalize() if not a[:1].isupper() else a[:k1] + b[k2:]
        if 4 <= len(s) <= 11 and s not in kullanilan:
            ad = r.choice("ABCDEFGHİKLMNOPRSTUVYZ") + ". " + s
            if ad not in kullanilan: kullanilan.add(ad); return ad
    ad = "%s. %s%d" % (r.choice("ABCDEFG"), r.choice(soyadlar), len(kullanilan)); kullanilan.add(ad); return ad

ligler, havuz = [], {}
tum_kisa = {t['kisa'] for L in T['ligler'] for t in L['takimlar']}
for L in T['ligler']:
    c = L['id']
    if c not in S['sehir']: continue
    r = random.Random(tohum('km-alt-' + c))
    ust_sehir = {t['ad'].split(' ')[0] for t in L['takimlar']}
    sehir = [x for x in S['sehir'][c] if x.split(' ')[0] not in ust_sehir]
    r.shuffle(sehir)
    sehir = sehir[:18]
    if len(sehir) < 10: continue
    if len(sehir) % 2: sehir = sehir[:-1]
    # yetenek tabanı: üst ligin en zayıf üç kulübünün ilk 13'ünün ortalaması × 0,78
    ort = []
    for t in L['takimlar']:
        h = sorted((float(x[4]) for x in H.get(c + ':' + t['id'], [])), reverse=True)[:13]
        if h: ort.append((sum(h) / len(h), t))
    ort.sort(key=lambda x: x[0])
    taban = sum(o for o, _ in ort[:3]) / max(1, len(ort[:3])) * .78
    soyad = heceler([x[1] for t in L['takimlar'] for x in H.get(c + ':' + t['id'], [])]) or ["Demir", "Kaya", "Yıldız"]
    kul = set()
    lid = c + '2'
    TK = []
    for s, sh in enumerate(sehir):
        a, b = r.sample(RENK, 2)
        guc = max(2, min(6, round(r.gauss(4.2 - s * .12, .8))))
        kisa = buyuk(sh[:2] + a[0][0])
        n = 0
        while kisa in tum_kisa:
            n += 1
            kisa = buyuk(sh[:2] + "ABCDEFGHKLMNPRSTUVYZ"[r.randint(0, 19)]) if n < 40 else buyuk(sh[:1]) + "%02d" % n
        tum_kisa.add(kisa)
        tid = '%s-%d' % (lid, s + 1)
        TK.append({"id": tid, "ad": "%s %s-%s" % (sh, a[0], b[0]), "kisa": kisa, "c1": a[1], "c2": b[1], "str": guc, "dzAd": "4-4-2", "oy": [], "sehir": sh})
        kb = taban * (1 + .045 * (guc - 4))
        P = []
        for j, (m, no) in enumerate(KADRO):
            ca = kb * (1.04 if j < 13 else .9) * r.uniform(.9, 1.1)
            P.append([no, ad_uret(r, soyad, kul), m, "", int(round(ca))])
        havuz[lid + ':' + tid] = P
    ligler.append({"id": lid, "ad": S['ad'].get(c, L['ad'] + " 2"), "ulke": L['ulke'], "kita": L.get('kita', ''), "it": round(float(L.get('it', .7)) * .78, 3),
                   "ust": c, "takimlar": TK})
json.dump({"kaynak": "araclar/alt-lig/alt_lig_yap.py (CBM 4.10 2. lig şehirleri; oyuncular kurmaca)", "ligler": ligler, "havuz": havuz},
          open(os.path.join(V, 'altlig.json'), 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print(len(ligler), 'lig', sum(len(l['takimlar']) for l in ligler), 'kulüp')
for l in ligler[:3]: print(l['id'], l['ad'], [t['ad'] + ' ' + str(t['str']) for t in l['takimlar'][:4]], havuz[l['id'] + ':' + l['takimlar'][0]['id']][:3])
