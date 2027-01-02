#!/usr/bin/env python3
"""KM ↔ CBM eşleme denetimi (Emre'nin kuralı, 7 Aralık 2026).

Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzüdür; ortak küme ikisine aynı anda işlenir.
Bu betik "unutulmuş mu?" sorusunu insana bırakmaz: iki tarafı karşılaştırır, ESLEME-RAPORU.md yazar,
KRİTİK bir fark varsa 1 döner (iş akışı kırmızı olur, GitHub e-postayla haber verir).

Kullanım:
  python3 araclar/esleme-denetimi.py --km . --cbm-www <champion-4>/www --cbm-src <cbm4 kaynak> \
      --km3-web <emreanduv.github.io>/kaptan-mecit-3 --gelisim <emreanduv-tamga-yolu>/evren/GELISIM.md \
      [--km3-web-tarih YYYY-MM-DD --cbm-tarih YYYY-MM-DD] [--rapor ESLEME-RAPORU.md]
"""
import argparse, hashlib, json, os, re, subprocess, sys, datetime as dt

a = argparse.ArgumentParser()
a.add_argument('--km', default='.')
a.add_argument('--cbm-www', required=True)
a.add_argument('--cbm-src', required=True)
a.add_argument('--km3-web', required=True)
a.add_argument('--gelisim', required=True)
a.add_argument('--km3-web-tarih', default='')   # Kaptan Mecit 3 web derlemesinin son tarihi (vitrin)
a.add_argument('--cbm-tarih', default='')       # CBM'in son derlemesinin tarihi (champion-4)
a.add_argument('--rapor', default='ESLEME-RAPORU.md')
A = a.parse_args()

kritik, uyari, tamam = [], [], []
def oku(p, ikili=False):
    try:
        with open(p, 'rb' if ikili else 'r', **({} if ikili else {'encoding': 'utf-8'})) as f: return f.read()
    except Exception: return None
def ozet(p):
    b = oku(p, True); return hashlib.md5(b).hexdigest()[:8] if b else None

# 1) Modern maç görünümü güncel mi? CBM'in maç görünümü Kaptan Mecit 3 web derlemesidir; ancak CBM yeniden derlenince oyuncuya ulaşır.
if A.km3_web_tarih and A.cbm_tarih:
    km3 = dt.date.fromisoformat(A.km3_web_tarih); cbm = dt.date.fromisoformat(A.cbm_tarih); fark = (km3 - cbm).days
    if fark > 14: kritik.append(f'CBM {fark} gündür derlenmedi; Kaptan Mecit 3\'ün {A.km3_web_tarih} tarihli maç görünümü CBM oyuncusuna ulaşmadı → CBM yeni sürüm.')
    elif fark > 0: uyari.append(f'Kaptan Mecit 3 web derlemesi ({A.km3_web_tarih}) CBM\'in son derlemesinden ({A.cbm_tarih}) yeni; bir sonraki CBM sürümüyle girecek.')
    else: tamam.append('CBM\'in maç görünümü Kaptan Mecit 3\'ün son web derlemesini içeriyor.')

# 2) CBM izleme modu Kaptan Mecit 3'te duruyor mu?
pck = oku(os.path.join(A.km3_web, 'index.pck'), True)
if not pck: kritik.append('Kaptan Mecit 3 web derlemesi (index.pck) bulunamadı.')
elif b'dis_mac' not in pck: kritik.append('Kaptan Mecit 3 web derlemesinde CBM izleme modu (dis_mac) yok → CBM\'in Modern görünümü bozulur.')
else: tamam.append('Kaptan Mecit 3\'te CBM izleme modu (dis_mac) var.')
html = oku(os.path.join(A.km3_web, 'index.html')) or ''
if '�' in html: kritik.append('Kaptan Mecit 3 web sayfasında bozuk karakter (�) var (export_presets.cfg kaçışları).')

# 3) CBM'in yayındaki derlemesindeki her betik kaynağında da var mı? (yoksa kaynaktan derlenince kaybolur — G109'da oldu)
yayin = oku(os.path.join(A.cbm_www, 'index.html')) or ''
kaynak = oku(os.path.join(A.cbm_src, 'index.html')) or ''
# ?v=6 gibi önbellek ekleri dosya adının parçası değildir
yb = {x.split('?')[0] for x in re.findall(r'<script src="([^"]+)"', yayin)}; kb = {x.split('?')[0] for x in re.findall(r'<script src="([^"]+)"', kaynak)}
eksik = sorted(yb - kb)
if eksik: kritik.append('CBM derlemesinde olup kaynağında olmayan betik(ler): ' + ', '.join(eksik) + ' → bir sonraki derlemede kaybolur; önce cbm4 kaynağına alın.')
else: tamam.append(f'CBM derlemesindeki {len(yb)} betiğin hepsi kaynağında da var.')
for b in sorted(kb):
    if b.startswith(('http', '/', 'assets/')): continue
    if not os.path.exists(os.path.join(A.cbm_src, 'public', b)) and not os.path.exists(os.path.join(A.cbm_www, b)):
        kritik.append(f'CBM kaynağı {b} betiğini çağırıyor ama dosya ne public/ ne www/ içinde var.')

# 4) Ortak çekirdek dosyalar iki tarafta aynı mı (birebir kopya kuralı)?
for ad in ('ses-kurtarici.js', 'titresim.js', 'bildirim-ortak.js', 'vitrin.js', 'ses-ayar.js', 'grafik-ayar.js'):  # ses-ayar G150, grafik-ayar G152 (22 Ara 2026)
    km = [p for p in (os.path.join(A.km, 'www', ad), os.path.join(A.km, 'www', 'klasik', ad)) if os.path.exists(p)]
    cb = [p for p in (os.path.join(A.cbm_www, ad), os.path.join(A.cbm_src, 'public', ad)) if os.path.exists(p)]
    if not km or not cb:
        (kritik if ad not in ('bildirim-ortak.js', 'vitrin.js', 'grafik-ayar.js') or not cb else uyari).append(f'{ad}: ' + ('KM\'de yok' if not km else 'CBM\'de yok') + ' (ortak çekirdek, iki tarafta da olmalı).')
        continue
    o = {p: ozet(p) for p in km + cb}
    if len(set(o.values())) > 1: uyari.append(f'{ad} iki tarafta farklı sürüm: ' + ', '.join(f'{os.path.relpath(p, A.km) if p.startswith(A.km) else p}={h}' for p, h in o.items()) + ' → kaynaktaki son sürüm (vitrin.js, ses-ayar.js, grafik-ayar.js: emreanduv-tamga-yolu ortak/; ötekiler: kervan-yolu) ikisine de kopyalanmalı.')
    else: tamam.append(f'{ad} iki tarafta birebir aynı.')
    # G155 (21 Ara 2026): Ayarlar satırını tazeleyen ortak çekirdek yazı değişmediyse dokunmaz; yoksa kendi gözcüsünü tetikleyip boşta döner.
    if ad in ('ses-ayar.js', 'grafik-ayar.js', 'bildirim-ortak.js'):
        korumasiz = [os.path.relpath(p, A.km) if p.startswith(A.km) else p for p in km + cb if 'x.d.textContent =' in (oku(p) or '')]
        if korumasiz: uyari.append(f'{ad}: Ayarlar yazısı korumasız yazılıyor (G155 gözcü döngüsü): ' + ', '.join(korumasiz) + ' → emreanduv-tamga-yolu ortak/gozcu-duzelt.py.')

# 5) Reklam panoları: tek kaynak km3/veri/takimlar.json → "panolar"; CBM aynı metin + renk + 7 sn dönüş.
try: panolar = [tuple(x) for x in json.load(open(os.path.join(A.km, 'km3', 'veri', 'takimlar.json'), encoding='utf-8'))['panolar']]
except Exception: panolar = []
egik = oku(os.path.join(A.cbm_src, 'src', 'mac', 'egik.js')) or ''
# CBM 4.31'den beri liste iki parça: PANO_ANA (Mr. Anduv!) ve PANO_URUN (ürünler)
cbm_pano = []
try: cbm_pano = [tuple(json.loads(re.search(r'const PANO_ANA = (\[.*?\]);', egik).group(1).replace("'", '"')))] + [tuple(x) for x in json.loads(re.search(r'const PANO_URUN = (\[.*?\]\]);', egik, re.S).group(1).replace("'", '"'))]
except Exception: pass
if not panolar or not cbm_pano: uyari.append('Pano listesi okunamadı (takimlar.json ya da CBM egik.js PANO_URUN).')
elif panolar != cbm_pano:
    fazla = [p[0] for p in cbm_pano if p not in panolar]; yok = [p[0] for p in panolar if p not in cbm_pano]
    kritik.append('Reklam panoları farklı. CBM\'de eksik: ' + (', '.join(yok) or '—') + ' · CBM\'de fazla/farklı: ' + (', '.join(fazla) or '—') + ' → kaynak takimlar.json, CBM egik.js PANO_URUN güncellenmeli.')
else: tamam.append(f'Reklam panoları ({len(panolar)}) iki tarafta aynı.')
# Klasik (www/klasik ADS) da aynı kaynaktan: her panosu takimlar.json'da aynı metin + renkle bulunur
m = re.search(r'const ADS=(\[.*?\]);', oku(os.path.join(A.km, 'www', 'klasik', 'index.html')) or '', re.S)
try: kl_pano = [tuple(x) for x in json.loads(m.group(1).replace("'", '"'))] if m else []
except Exception: kl_pano = []
if not panolar or not kl_pano: uyari.append('Pano listesi okunamadı (takimlar.json ya da Klasik ADS).')
elif any(p not in panolar for p in kl_pano):
    kritik.append('Klasik reklam panoları kaynaktan farklı: ' + ', '.join(p[0] for p in kl_pano if p not in panolar) + ' → kaynak takimlar.json, www/klasik ADS güncellenmeli.')
else:
    yok = [p[0] for p in panolar if p not in kl_pano]
    (uyari.append('Klasik\'te olmayan pano: ' + ', '.join(yok)) if yok else tamam.append(f'Klasik reklam panoları ({len(kl_pano)}) kaynakla aynı.'))
stad = oku(os.path.join(A.cbm_src, 'src', 'mac', 'stadyum.js')) or ''
t = re.search(r'\bT:\s*(\d+)\s*\}', stad)
if t and t.group(1) != '7': kritik.append(f'CBM stadyum panoları {t.group(1)} sn\'de bir dönüyor; kural 7 sn (src/mac/stadyum.js ledKur T).')

# 6) Gelişim Defteri: bir tarafta ✓, ötekinde ⏳/? olan satırlar
g = oku(A.gelisim) or ''
mat = g.split('## Durum matrisi', 1)[-1]
fark_s = []
for satir in mat.splitlines():
    h = [c.strip() for c in satir.split('|')]
    if len(h) < 4 or not h[1] or h[1].startswith(('---', ':')) or h[2] in ('KM', ''): continue
    km_, cbm_ = h[2], h[3]
    if '✓' in km_ and ('⏳' in cbm_) or '✓' in cbm_ and ('⏳' in km_):
        fark_s.append(f'{h[1]} (KM {km_} · CBM {cbm_})')
if fark_s: uyari.append(f'Gelişim Defteri\'nde bir tarafta yapılıp ötekinde bekleyen {len(fark_s)} iş:\n' + '\n'.join('    - ' + s for s in fark_s))
else: tamam.append('Gelişim Defteri\'nde bir tarafta yapılıp ötekinde bekleyen iş yok.')

# 7) Türkçe yazı ve iOS işaretleri iki tarafta
for ad, yol in (('KM', os.path.join(A.km, 'www')), ('CBM', A.cbm_www)):
    r = subprocess.run([sys.executable, os.path.join(A.km, 'araclar', 'turkce-yazi-kontrol.py'), yol], capture_output=True, text=True)
    if r.returncode: kritik.append(f'{ad} Türkçe yazı / iOS işareti: ' + r.stdout.strip().replace('\n', ' · '))
    else: tamam.append(f'{ad}: Türkçe yazı ve iOS işaretleri doğru.')

# Rapor
simdi = dt.datetime.now(dt.timezone(dt.timedelta(hours=3))).strftime('%d.%m.%Y %H:%M')
# ---------- ortak özellikler (araclar/ortak-ozellikler.json): bir tarafa giren özellik ötekinde de var mı ----------
try:
    OZ = json.load(open(os.path.join(A.km, 'araclar', 'ortak-ozellikler.json'), encoding='utf-8'))['ozellikler']
except Exception as e:
    OZ = []; uyari.append(f'Ortak özellik listesi okunamadı: {e}')
bugun = dt.date.today().isoformat()
def iz(kok, x):
    try: return bool(re.search(x[1], open(os.path.join(kok, x[0]), encoding='utf-8').read()))
    except Exception: return False
esit_say = 0
for o in OZ:
    if o.get('durum') == 'uymaz': continue
    k, c = iz(A.km, o['km']), iz(A.cbm_src, o['cbm'])
    if k and c:
        esit_say += 1
        if o.get('durum') == 'bekliyor': uyari.append(f'Ortak özellik "{o["ad"]}" artık iki tarafta da var → ortak-ozellikler.json\'da durumunu "esit" yap.')
        continue
    eksik = 'Kaptan Mecit' if not k else 'CBM'
    if o.get('durum') == 'esit' or (o.get('son') and o['son'] < bugun):
        kritik.append(f'Ortak özellik "{o["ad"]}" {eksik}\'te yok' + (f' (son tarih {o["son"]} geçti)' if o.get('son') else '') + ' → karşı tarafa derç edilmeden yayın yok.')
    else:
        uyari.append(f'Ortak özellik "{o["ad"]}" henüz {eksik}\'te yok · son tarih {o.get("son", "—")}' + (f' · {o["not"]}' if o.get('not') else ''))
if OZ: tamam.append(f'Ortak özelliklerden {esit_say}/{len([o for o in OZ if o.get("durum") != "uymaz"])} tanesi iki tarafta da var.')

d = 'KIRMIZI' if kritik else ('SARI' if uyari else 'YEŞİL')
r = [f'# KM ↔ CBM eşleme raporu', '', f'{simdi} (İstanbul) · durum: **{d}**', '',
     'Kaptan Mecit ile Champion Battle Manager tek oyunun iki yüzü; bu rapor ortak kümenin iki tarafa da yansıyıp yansımadığını denetler. '
     'Kaynak: `araclar/esleme-denetimi.py`, iş akışı `esleme-denetimi.yml` (her gün, her main/champion-4 gönderiminde).', '']
for bas, L, im in (('Kritik (düzeltilmeden yayın yok)', kritik, '✗'), ('Uyarı', uyari, '!'), ('Tamam', tamam, '✓')):
    if L: r += [f'## {bas}', ''] + [f'- {im} {x}' for x in L] + ['']
open(A.rapor, 'w', encoding='utf-8').write('\n'.join(r))
print('\n'.join(r))
sys.exit(1 if kritik else 0)
