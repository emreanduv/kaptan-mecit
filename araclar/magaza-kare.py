#!/usr/bin/env python3
"""Mağaza kareleri için kurgu adlar ve Klasik (Nostaljik Futbol) çekimi. Oyunun kendi verisine dokunmaz, mağazaya bir şey göndermez.
Karelerde görünen oyuncu adları aşağıdaki listeden gelir: hiçbiri gerçek bir oyuncunun adına benzetilmemiştir.
  python3 araclar/magaza-kare.py klasik              15 kare × iki dil: store/screenshots-ios, store/screenshots; İngilizceler en/ altında
  python3 araclar/magaza-kare.py km3-veri <klasör>   km3/veri/takimlar.json ve taktik.json'un kurgu adlı kopyaları; Modern karelerini çekerken
                                                     oyunun geçici kopyasında km3/veri içine konur (depodaki dosyaların üstüne yazılmaz)
  python3 araclar/magaza-kare.py km3-kapak <kare.png> <Poppins-Bold.ttf>   2560×1440 stadyum karesinden store/km3-meta/kapak-*.png"""
import json, os, sys
KOK = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOYAD = ['Topaç', 'Uçurtma', 'Karpuzcu', 'Misket', 'Bulutçu', 'Simitçi', 'Yağmurcu', 'Kumbara', 'Fenerci', 'Çıngırak', 'Pusulacı', 'Rüzgârcı',
         'Kestaneci', 'Salıncak', 'Dürbüncü', 'Gazozcu', 'Kaldırımcı', 'Yelkovan', 'Limonatacı', 'Düdükçü', 'Şemsiyeci', 'Kutupyıldızı', 'Tırtıl', 'Balıkadam']
HARF = 'BCDFGHKLMNPRSTVYZ'
def ad(i, t=0): return f'{HARF[(i * 5 + t) % len(HARF)]}. {SOYAD[(i + t * 7) % len(SOYAD)]}'

def km3_veri(klasor):
    """Kadro adları iki dosyada durur: takimlar.json (ilk 11'ler) ve taktik.json (geniş kadro havuzu; maçtaki anlatım ve forma adı buradan gelir)."""
    kaynak = os.path.join(KOK, 'km3/veri')
    if os.path.realpath(klasor) == os.path.realpath(kaynak): sys.exit('çıktı oyunun kendi veri klasörü olamaz')
    oku = lambda f: json.load(open(os.path.join(kaynak, f), encoding='utf-8')); T, H = oku('takimlar.json'), oku('taktik.json'); n = 0; no = {}
    for t, (k, l) in enumerate(H['havuz'].items()):
        for i, o in enumerate(l): o[1] = ad(i, t); no[k, o[0]] = o[1]; n += 1
    for l in T['ligler']:
        for t, k in enumerate(l['takimlar']):
            i = 40
            for alan in k.values():
                if isinstance(alan, list):
                    for o in alan:
                        if isinstance(o, dict) and 'n' in o: o['n'] = no.get((f"{l['id']}:{k['id']}", o.get('no'))) or ad(i, t); i += 1; n += 1
    # mağaza karesinde başka marka adı olmaz: hesap panoları ('YOUTUBE / MR. ANDUV!') ve site adresi çıkar, imza ve yayındaki ürünler kalır. Oyunun kendi panoları değişmez
    T['panolar'] = [p for p in T['panolar'] if '/' not in p[0] and '.GITHUB.' not in p[0]]; print('pano:', ', '.join(p[0] for p in T['panolar']))
    os.makedirs(klasor, exist_ok=True)
    for f, d in (('takimlar.json', T), ('taktik.json', H)): json.dump(d, open(os.path.join(klasor, f), 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
    print(n, 'ad değişti:', klasor)

def km3_kapak(kare, yazi):
    from PIL import Image, ImageDraw, ImageFont, ImageEnhance
    im = Image.open(kare).convert('RGB')
    if im.size != (2560, 1440): sys.exit('kare 2560×1440 olmalı')
    # ad: çıktı ölçüsü, kareden alınan parça, başlık boyu, başlığın orta yüksekliği
    for a, wh, kes, boy, y in (('yatay', (2560, 1440), (0, 0, 2560, 1440), 210, .74), ('hero', (3000, 900), (0, 520, 2560, 1288), 165, .66),
                               ('kare', (1440, 1440), (560, 0, 2000, 1440), 145, .74), ('portre', (1008, 1440), (776, 0, 1784, 1440), 102, .74)):
        k = ImageEnhance.Brightness(im.crop(kes).resize(wh, Image.LANCZOS)).enhance(.82); d = ImageDraw.Draw(k); x, o = wh[0] / 2, wh[1] * y
        for t, b, yy, renk in (('KAPTAN MECİT 3', boy, o, '#f5d04e'), ('Mr. Anduv!', boy * .38, o + boy * .95, '#ffffff')):
            f = ImageFont.truetype(yazi, int(b)); g = max(2, int(b * .035)); d.text((x + g, yy + g), t, font=f, fill='#101010', anchor='mm'); d.text((x, yy), t, font=f, fill=renk, anchor='mm')
        k.save(os.path.join(KOK, f'store/km3-meta/kapak-{a}.png'), optimize=True); print(a, wh)

# ad, css ölçüsü, büyütme, klasör, önek
CIHAZ = [('iphone', 440, 956, 3, 'store/screenshots-ios'), ('ipad', 1032, 1376, 2, 'store/screenshots-ios'), ('android', 540, 960, 2, 'store/screenshots')]
ADLAR = """([s,h])=>{const f=(i,t)=>h[(i*5+t)%h.length]+'. '+s[(i+t*7)%s.length];Object.keys(HAVUZ).forEach((k,t)=>HAVUZ[k].forEach((o,i)=>o[1]=f(i,t)))}"""
# ekranın altında ya da sabit düğmenin arkasında yarım kalan satır görünmesin
KESIK = """()=>{const sabit=[...document.querySelectorAll('#app *')].filter(e=>['sticky','fixed'].includes(getComputedStyle(e).position)&&e.id!=='kmFM').map(e=>e.getBoundingClientRect()).filter(r=>r.height>30&&r.top>innerHeight/2);
 const alt=Math.min(innerHeight,...sabit.map(r=>r.top))-4;const sabitEl=e=>{for(;e&&e.id!=='app';e=e.parentElement)if(['sticky','fixed'].includes(getComputedStyle(e).position))return true;return false};let n=0;for(const e of document.querySelectorAll('#app .card button,#app tr,#app .card .row')){const r=e.getBoundingClientRect();if(r.height&&r.bottom>alt&&!e.closest('[data-act=qplay],[data-act=cplay]')&&!sabitEl(e)){e.style.visibility='hidden';n++}}return n}"""
MAC = """gol=>{M.paused=false;document.querySelector('#pmenu').hidden=true;M.camMode=0;M.state='play';M.clock=M.dur*(gol?.3:.16);
 const y0=goalYOf(0),d=y0===0?1:-1,y=m=>y0+d*m;const yer={0:[[34,96],[12,46],[27,52],[42,54],[57,45],[24,33],[44,31],[15,19],[34,22],[55,18],[37,11]],1:[[33.5,2.5],[17,15],[29,13],[40,14],[53,16],[21,27],[29,29],[47,27],[25,42],[43,44],[34,55]]};
 for(const t of [0,1])M.P.filter(p=>p.team===t).forEach((p,i)=>{p.x=yer[t][i][0];p.y=y(yer[t][i][1]);p.vx=p.vy=0;p.dy=t?d:-d;p.dx=0});
 const s=M.P.filter(p=>p.team===0)[8];take(s);M.ctrl=s;M.setPiece=null;M.cam.x=PW/2;M.cam.y=y(24);if(gol){M.T[0].score=0;scoreGoal(0,s,false,null);M.ball.owner=null;M.ball.x=35.5;M.ball.y=y0-d*1.2;M.ball.z=0;M.ball.vx=M.ball.vy=0;M.cam.y=y(20)}}"""

KARIYER = """()=>{const zar=Math.random;for(let t=1;t<200;t++){let a=t*7919;Math.random=()=>{a=(a*1103515245+12345)%2147483648;return a/2147483648};S.car=null;newCareer('tr',LEAGUES.tr.t[4][0]);for(let i=0;i<6;i++){const c=S.car,m=myMatch(c);if(!m)break;const[x,y]=simScore(team(c.lg,m.h),team(c.lg,m.a));finishWeek(x,y,null)}if(table(S.car).findIndex(r=>r.id===S.car.id)===1)break}Math.random=zar;UI.tab='tablo';go('career')}"""

def klasik():
    from playwright.sync_api import sync_playwright
    with sync_playwright() as p:
        b = p.chromium.launch()
        for dil in ('tr', 'en'):
            for c, w, h, k, kl in CIHAZ:
                hedef = os.path.join(KOK, kl, *(['en'] if dil == 'en' else [])); os.makedirs(hedef, exist_ok=True)
                s = b.new_context(viewport={'width': w, 'height': h}, device_scale_factor=k, has_touch=True, is_mobile=True, locale='tr-TR').new_page()
                s.on('pageerror', lambda e: sys.exit('sayfa hatası: ' + str(e)))
                s.add_init_script("localStorage.setItem('km.rehber','{\"gor\":{},\"kapali\":true}')")
                s.goto('file://' + os.path.join(KOK, 'www/klasik/index.html') + '?dil=' + dil); s.wait_for_timeout(1500); s.evaluate(ADLAR, [SOYAD, list(HARF)])
                s.evaluate("S.set.dur=4;S.set.diff=0")
                def cek(ad): s.evaluate(KESIK) if ad[:2] in ('04', '05') else 0; s.wait_for_timeout(300); s.screenshot(path=os.path.join(hedef, f'{c}-{ad}.png')); print(dil, c, ad)
                s.evaluate("go('home')"); s.wait_for_timeout(500); cek('01-menu')
                s.evaluate("go('quick')"); s.wait_for_timeout(500); cek('05-takim-sec')
                s.evaluate(KARIYER); s.wait_for_timeout(500); cek('04-lig')
                for gol, ad_ in ((False, '02-mac'), (True, '03-gol')):
                    s.evaluate("startMatch(team('tr','gs'),team('tr','fb'),null)"); s.wait_for_timeout(700); s.evaluate(MAC, gol); s.wait_for_timeout(450 if gol else 250); cek(ad_)
                s.context.close()
        b.close()

if __name__ == '__main__':
    if sys.argv[1:2] == ['klasik']: klasik()
    elif sys.argv[1:2] == ['km3-veri'] and len(sys.argv) == 3: km3_veri(sys.argv[2])
    elif sys.argv[1:2] == ['km3-kapak'] and len(sys.argv) == 4: km3_kapak(*sys.argv[2:])
    else: sys.exit(__doc__)
