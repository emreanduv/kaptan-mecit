#!/usr/bin/env python3
"""Bütün ekranlarda kontrast turu: dil → görünüm → yeni kariyer → her menü ekranı; açık ve koyu temada, telefon dik/yatay.
Her ekranda kontrast-denetimi.py'deki ölçümü çalıştırır. Kullanım: python3 araclar/kontrast-tur.py <adres>"""
import asyncio, sys, importlib.util, os
from playwright.async_api import async_playwright
spec = importlib.util.spec_from_file_location('kd', os.path.join(os.path.dirname(__file__), 'kontrast-denetimi.py'))
src = open(spec.origin).read(); JS = src.split('JS = r"""')[1].split('"""')[0]
EKRANLAR = "antrenman ara arsiv camia duzen finans gercek hakkinda isler kadro kayitlar kupalar lig menu milliler millitakim posta rehber sd sezonsonu taktik tarihce transferler ayarlar".split()
async def tikla(pg, sec):
    return await pg.evaluate(f"(()=>{{const e=document.querySelector({sec!r}); if(!e) return false; e.click(); return true}})()")
async def main():
    adres = sys.argv[1]; toplam = 0; gezilen = set()
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
        for W, H in [(390, 844), (844, 390)]:
            for tema in ['', 'koyu']:
                pg = await b.new_page(viewport={'width': W, 'height': H}, has_touch=True)
                await pg.goto(adres); await pg.wait_for_timeout(2500)
                async def denetle(ad):
                    nonlocal toplam
                    if tema: await pg.evaluate(f"document.documentElement.dataset.tema='{tema}'")
                    await pg.wait_for_timeout(250)
                    s = await pg.evaluate(JS)
                    for x in s: print(f"  ✗ [{W}x{H} {tema or 'açık'} · {ad}] {x['oran']}:1 \"{x['yazi']}\" yazı {x['renk']} zemin {x['zemin']} ({x['yer']})")
                    toplam += len(s); gezilen.add(ad)
                await denetle('dil')
                for s in ['[data-act=dilSec][data-v=tr]', '[data-act=gorunumSec][data-v=klasik]']:
                    await tikla(pg, s); await pg.wait_for_timeout(600)
                await denetle('karşılama'); await tikla(pg, '[data-act=mdKapat]'); await pg.wait_for_timeout(400)
                await denetle('ana menü')
                for s in ['[data-act=yeniMod]', '[data-act=yeniKulup]', '[data-act=baslat]']:
                    await pg.evaluate("(()=>{const i=document.querySelector('#menajerAd'); if(i){i.value='Deneme Menajer'; i.dispatchEvent(new Event('input',{bubbles:true})); i.dispatchEvent(new Event('change',{bubbles:true}))}})()")
                    await tikla(pg, s); await pg.wait_for_timeout(1500)
                    await denetle(s)
                for _ in range(6):
                    await denetle('açılış penceresi')
                    if not (await tikla(pg, '[data-act=mdKapat]') or await tikla(pg, '.modal [data-act=onay]')): break
                    await pg.wait_for_timeout(400)
                for e in EKRANLAR:
                    ok = await pg.evaluate(f"(()=>{{const x=document.querySelector('[data-act=nav][data-v={e}]'); if(x){{x.click();return true}} return false}})()")
                    if not ok: continue
                    await pg.wait_for_timeout(700); await denetle(e)
                    await tikla(pg, '[data-act=mdKapat]')
                await pg.close()
        await b.close()
    print('Gezilen ekranlar:', ' '.join(sorted(gezilen)))
    print('✓ Kontrast turu tamam' if not toplam else f'✗ {toplam} okunmayan yazı'); sys.exit(1 if toplam else 0)
asyncio.run(main())
