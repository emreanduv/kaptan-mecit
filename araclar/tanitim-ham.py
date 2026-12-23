# Champion Battle Manager · açıklamalı mağaza görselleri için ham kareler (P19, 23 Aralık 2026).
# Oyun değişmez: dil → Klasik görünüm → Challenge Modu → kulüp → ekranlar (data-act ile gezilir, kontrast-tur.py gibi).
# Kullanım: www içinde python3 -m http.server 8768 & ; python3 araclar/tanitim-ham.py → store/tanitim/ham/<cihaz>-<dil>-<ad>.png
# Sonra (beta dalında): python3 <emreanduv-tamga-yolu>/ortak/magaza-cerceve.py store/tanitim/tanitim.json
import asyncio, os, sys
from playwright.async_api import async_playwright
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.environ.get('CIKTI', os.path.join(ROOT, 'store/tanitim/ham')); os.makedirs(OUT, exist_ok=True)
URL = os.environ.get('URL', 'http://localhost:8768/index.html')
CIHAZ = {'iphone': (440, 956, 3), 'ipad': (774, 1032, 2.6667), 'play': (360, 640, 3)}
KULUP = os.environ.get('KULUP', 'tr-ts')  # Karadeniz Bordo-Mavi (türetilmiş ad)
async def tik(pg, sec):
    return await pg.evaluate("s=>{const e=[...document.querySelectorAll(s)].find(x=>x.offsetParent);if(!e)return false;e.click();return true}", sec)
async def kapat(pg):
    for _ in range(8):
        if not (await tik(pg, '[data-act=mdKapat]') or await tik(pg, '.modal [data-act=onay]') or await tik(pg, '[data-act=rhKapat]') or await tik(pg, '[data-act=mdOnay]')): break
        await pg.wait_for_timeout(350)
async def kur(pg, dil):
    await pg.goto(URL); await pg.wait_for_timeout(2500)
    await tik(pg, f'[data-act=dilSec][data-v={dil}]'); await pg.wait_for_timeout(500)
    await tik(pg, '[data-act=gorunumSec][data-v=klasik]'); await pg.wait_for_timeout(600); await kapat(pg)
    await tik(pg, '[data-act=yeniMod][data-v=challenge]'); await pg.wait_for_timeout(1800)
    await tik(pg, f'[data-act=yeniKulup][data-v={KULUP}]'); await pg.wait_for_timeout(1200)
    await pg.evaluate("(()=>{const i=document.querySelector('#menajerAd'); if(i){i.value='Mr. Anduv'; i.dispatchEvent(new Event('input',{bubbles:true})); i.dispatchEvent(new Event('change',{bubbles:true}))}})()")
    await tik(pg, '[data-act=baslat]'); await pg.wait_for_timeout(3000); await kapat(pg)
async def ust_kirp(pg):  # sabit üst çubuk ve ana sekmeler her ekranda aynı: kareyi sekmelerin altından başlat
    return await pg.evaluate("(()=>{const t=[...document.querySelectorAll('[data-act=nav]')].filter(x=>x.offsetParent);const r=t.map(x=>x.getBoundingClientRect()).filter(r=>r.top<300);return r.length?Math.max(...r.map(r=>r.bottom))+4:0})()")
async def foto(pg, ad, cz, dil, kirp=True):
    W, H, _ = CIHAZ[cz]; y = int(await ust_kirp(pg)) if kirp and cz != 'ipad' else 0  # iPad: tam ekran, oranı mağaza karesine uyar
    await pg.screenshot(path=os.path.join(OUT, f'{cz}-{dil}-{ad}.png'), clip={'x': 0, 'y': y, 'width': W, 'height': H - y})
    print(cz, dil, ad, flush=True)
async def mac_gunu(pg):
    for _ in range(60):
        if await pg.evaluate("!![...document.querySelectorAll('[data-act=mac]')].find(x=>x.offsetParent&&x.dataset.v.startsWith('izle'))"): return True
        await kapat(pg)
        if not await tik(pg, '[data-act=macaKadar]'): await tik(pg, '[data-act=devam]')
        await pg.wait_for_timeout(900)
    return False
async def main():
    SEC = set(os.environ.get('YALNIZ', '').split(',')) - {''}
    async with async_playwright() as p:
        b = await p.chromium.launch()
        for dil in [d for d in ('tr', 'en') if not os.environ.get('DIL') or d == os.environ['DIL']]:
            for cz, (W, H, DSF) in CIHAZ.items():
                if os.environ.get('CIH') and cz != os.environ['CIH']: continue
                c = await b.new_context(viewport={'width': W, 'height': H}, device_scale_factor=DSF, has_touch=True); pg = await c.new_page()
                pg.on('pageerror', lambda e: print('HATA', str(e)[:200]))
                await kur(pg, dil)
                for ad, nav, kaydir in [('taktik', 'taktik', 0), ('lig', 'lig', 0), ('sd', 'sd', 0), ('genel', 'genel', 0)]:
                    if SEC and ad not in SEC: continue
                    await tik(pg, f'[data-act=nav][data-v={nav}]'); await pg.wait_for_timeout(900); await kapat(pg); await pg.wait_for_timeout(2500)
                    if kaydir: await pg.mouse.wheel(0, kaydir); await pg.wait_for_timeout(400)
                    await foto(pg, ad, cz, dil)
                if not SEC or 'mac' in SEC or 'macsonu' in SEC:
                    await tik(pg, '[data-act=nav][data-v=genel]'); await pg.wait_for_timeout(600)
                    if await mac_gunu(pg):
                        await tik(pg, '[data-act=mac]'); await pg.wait_for_timeout(1500); await kapat(pg); await tik(pg, '[data-m=basla]'); await pg.wait_for_timeout(500)
                        await tik(pg, '[data-m=hiz]'); await tik(pg, '[data-m=hiz]')
                        await pg.wait_for_timeout(int(os.environ.get('MAC_SN', '22')) * 1000)
                        await foto(pg, 'mac', cz, dil, kirp=False)
                        await tik(pg, '[data-m=sonuc]'); await pg.wait_for_timeout(3500); await kapat(pg)
                        await foto(pg, 'macsonu', cz, dil, kirp=False)
                    else: print('maç günü bulunamadı', cz, dil)
                await c.close()
        await b.close()
asyncio.run(main())
