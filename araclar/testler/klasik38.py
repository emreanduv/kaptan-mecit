#!/usr/bin/env python3
"""Klasik lig kilidi, 38 kuralı (G146): ilk 38 lig haftası ücretsiz, sayım Modern'le aynı (km3/motor/lig.gd sinir38).
Oyun gerçek düğmeleriyle oynanır (SİMÜLE ET, YENİ SEZON). Kullanım: python3 araclar/testler/klasik38.py [www klasörü]; sorun varsa çıkış 1."""
import json, os, sys
from playwright.sync_api import sync_playwright
KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WWW = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(KOK, 'www')
hata, bakilan = [], 0


def bak(dogru, ad):
    global bakilan
    bakilan += 1
    if not dogru: hata.append(ad); print('HATA', ad)


def ac(b, dil='tr', kayit=None, hak=None, magaza=True):
    """kayit: retrolig.v1 (yalnız ilk açılışta yazılır, yenilemede oyunun kaydı kalır); hak: tamSurum kaydı"""
    p = b.new_context(viewport={'width': 390, 'height': 844}).new_page()
    p.hatalar = []; p.on('pageerror', lambda e: p.hatalar.append(str(e)))
    p.add_init_script("if(%s)window.__TAM_TEST=true;try{if(!localStorage.getItem('dene')){localStorage.setItem('dene','1');localStorage.setItem('km.dil','%s');const k=%s,h=%s;"
                      "if(k)localStorage.setItem('retrolig.v1',JSON.stringify(k));if(h)localStorage.setItem('tamSurum.kaptanmecit',JSON.stringify(h))}}catch(e){}"
                      % (json.dumps(magaza), dil, json.dumps(kayit), json.dumps(hak)))
    p.goto('file://' + WWW + '/klasik/index.html?dil=' + dil); p.wait_for_function("typeof kmLigKilit==='function'"); return p


def ekran(p): p.evaluate("UI.screen='career';render()")
def yeni(p, lig, takim=0): p.evaluate("([l,i])=>newCareer(l,LEAGUES[l].t[i][0])", [lig, takim]); ekran(p)
def var_mi(p, act): return p.evaluate("a=>!!document.querySelector('.screen [data-act=\"'+a+'\"]')", act)
def bas(p, act): p.evaluate("a=>document.querySelector('.screen [data-act=\"'+a+'\"]').click()", act)


def oyna(p, en_cok=200):
    """Kilide ya da en_cok haftaya kadar oynar; oynanan hafta sayısı"""
    n = 0
    while n < en_cok:
        if var_mi(p, 'newseason'): bas(p, 'newseason'); ekran(p); continue
        if not var_mi(p, 'csim'): break
        bas(p, 'csim'); n += 1
    return n


def eski(p, lig, yil, hafta):
    """38 kuralından önceki kayıt: th0 ve sinir38 alanları yok"""
    yeni(p, lig); oyna(p, 0)
    return p.evaluate("([y,h])=>{const c=JSON.parse(JSON.stringify(S.car));delete c.th0;delete c.sinir38;c.year=y;c.week=h;return {...S,car:c}}", [yil, hafta])


with sync_playwright() as pw:
    b = pw.chromium.launch()
    p = ac(b)
    ligler = p.evaluate("Object.keys(LEAGUES).map(l=>{newCareer(l,LEAGUES[l].t[0][0]);return [l,S.car.fx.length]})")
    boylar = sorted({n for _, n in ligler}); print('lig uzunlukları', boylar)
    bak(boylar[0] < 38 <= boylar[-1], 'hem kısa hem 38 ve üstü lig sınanmalı')
    ornek = [next(l for l, n in ligler if n == boy) for boy in boylar]
    # 1) yeni oyuncu: her lig uzunluğunda tam 38 hafta
    for lig, boy in zip(ornek, boylar):
        yeni(p, lig); n = oyna(p)
        d = p.evaluate("({y:S.car.year,w:S.car.week,s:S.car.sinir38,m:document.querySelector('.screen').innerText})")
        bak(n == 38, f'{lig} ({boy} hafta): {n} hafta oynandı, 38 olmalı')
        bak(d['y'] == 2026 + 38 // boy and d['w'] == 38 % boy + 1, f'{lig}: kilit yeri {d["y"]}/{d["w"]}')
        bak(var_mi(p, 'tamAl') and var_mi(p, 'tamGeri') and not var_mi(p, 'cplay'), f'{lig}: kilit düğmeleri')
        bak('İlk 38 hafta ücretsizdi' in d['m'], f'{lig}: kilit yazısı')
    # 2) kilit yenilemede durur, satın alınca kaldığı yerden sürer
    once = p.evaluate("[S.car.year,S.car.week]"); p.reload(); p.wait_for_function("typeof kmLigKilit==='function'"); ekran(p)
    bak(not var_mi(p, 'csim') and p.evaluate("S.car.sinir38") == 38, 'yenileyince kilit değişti')
    bas(p, 'tamAl'); p.wait_for_function("!kmLigKilit()"); ekran(p)
    bak(p.evaluate("[S.car.year,S.car.week]") == once and oyna(p, 90) == 90, 'satın alınca kaldığı yerden sürmedi')
    bak(not p.hatalar, f'sayfa hatası {p.hatalar[:2]}')
    # 3) aynı kulüple yeniden başlamak sayacı sıfırlamaz, başka kulüp yeni kariyerdir
    p = ac(b); lig = ornek[0]; yeni(p, lig); oyna(p, 10); yeni(p, lig); bak(oyna(p) == 28, 'aynı kulüpte sayaç taşınmadı')
    yeni(p, lig, 1); bak(oyna(p) == 38, 'başka kulüpte 38 hafta yok')
    # 4) eski kayıtlar bulunduğu haftada kilitlenmez; bir sonraki 38 katında durur
    for lig, boy in zip(ornek, boylar):
        for yil, hafta in [(2026, 1), (2026, boy // 2 + 1), (2026, boy), (2027, 1), (2027, 5), (2028, boy // 2)]:
            th = (yil - 2026) * boy + hafta - 1; sinir = 38 * max(1, -(-(th + 1) // 38))
            q = ac(b, kayit=eski(p, lig, yil, hafta), hak={'goc': 1}); ekran(q)
            bak(var_mi(q, 'csim'), f'eski kayıt {lig} {yil}/{hafta} kilitli açıldı')
            q.reload(); q.wait_for_function("typeof kmLigKilit==='function'"); ekran(q); n = oyna(q)
            bak(n == sinir - th, f'eski kayıt {lig} {yil}/{hafta}: {n} hafta, {sinir - th} olmalı'); q.context.close()
    # 5) Tam Sürüm sahibi ve mağazasız derleme (web, CBM) hiç kilitlenmez
    for ad, k in [('sahip', {'hak': {'goc': 1, 'tam': True}}), ('mağazasız', {'magaza': False})]:
        q = ac(b, **k); yeni(q, ornek[0]); bak(oyna(q, 120) == 120 and not q.evaluate("kmKilit()"), f'{ad}: kilitlendi'); q.context.close()
    # 6) Tam Sürüm'den önceki oyuncunun hediyesi durur
    q = ac(b, kayit=eski(p, ornek[0], 2027, 3)); bak(not q.evaluate("kmKilit()"), 'eski oyuncunun hediyesi kayboldu'); q.context.close()
    # 7) İngilizce kilit yazısı bütünüyle çevrilir
    q = ac(b, 'en'); yeni(q, ornek[0]); oyna(q); q.wait_for_timeout(200)
    m = q.evaluate("document.querySelector('.screen [data-act=tamAl]').closest('.card').innerText")
    bak('The first 38 weeks were free, and you played them all.' in m and 'hafta' not in m and 'Tam S' not in m, 'İngilizce kilit yazısı: ' + m)
    if os.environ.get('KARE'):
        q.screenshot(path=os.environ['KARE'] + '/klasik38-en.png'); yeni(p, ornek[0]); oyna(p); p.screenshot(path=os.environ['KARE'] + '/klasik38-tr.png')
    b.close()
print(f'{bakilan} denetim, {len(hata)} hata'); sys.exit(1 if hata else 0)
