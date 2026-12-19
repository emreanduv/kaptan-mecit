#!/usr/bin/env python3
"""Kontrast denetimi (Emre, Ara 2026: "beyaz zemine beyaz yazı gibi acemilikleri hayatımızdan çıkaralım").
Sayfadaki her görünür yazının rengini, arkasındaki gerçek zemin rengiyle (yarı saydam katmanlar üst üste bindirilerek)
karşılaştırır; WCAG oranı 3:1'in altındaki her yazıyı listeler ve hata koduyla biter.
Zemini bir resim, tuval (3B maç) ya da iframe olan yazılar atlanır (renk ölçülemez).
Kullanım: python3 araclar/kontrast-denetimi.py <adres> [--boyut 390x844] [--tema acik|koyu] [--tikla "seçici,seçici"] [--bekle ms]
Bütün ürünlere kopyalanabilir; tek bağımlılık Playwright (Chrome)."""
import asyncio, sys, argparse, json
from playwright.async_api import async_playwright

JS = r"""
() => {
  const rgba = s => { const m = s.match(/rgba?\(([^)]+)\)/); if (!m) return null; const p = m[1].split(/[ ,\/]+/).filter(Boolean).map(Number); return [p[0], p[1], p[2], p.length > 3 ? p[3] : 1]; };
  const ust = (a, b) => { const al = a[3] + b[3] * (1 - a[3]); if (al <= 0) return [0,0,0,0]; return [0,1,2].map(i => (a[i]*a[3] + b[i]*b[3]*(1-a[3])) / al).concat([al]); };
  const lum = c => { const f = v => { v /= 255; return v <= .03928 ? v / 12.92 : ((v + .055) / 1.055) ** 2.4; }; return .2126*f(c[0]) + .7152*f(c[1]) + .0722*f(c[2]); };
  const oran = (a, b) => { const x = lum(a), y = lum(b); return (Math.max(x,y) + .05) / (Math.min(x,y) + .05); };
  function zemin(el) {
    let c = [0,0,0,0];
    for (let e = el; e && e.nodeType === 1; e = e.parentElement) {
      const s = getComputedStyle(e);
      if (s.backgroundImage && s.backgroundImage !== 'none' && !/gradient/.test(s.backgroundImage)) return null;
      if (/gradient/.test(s.backgroundImage)) { const g = (s.backgroundImage.match(/rgba?\([^)]+\)/g) || []).map(rgba); if (g.length) { const k = [0,1,2,3].map(i => g.reduce((t, x) => t + x[i], 0) / g.length); c = ust(c, k); } }   // geçişli zemin: duraklarının ortalaması
      const b = rgba(s.backgroundColor); if (b && b[3] > 0) c = ust(c, [...b.slice(0,3), b[3] * (+s.opacity || 1)]);
      if (c[3] >= .98) { c.kaynak = (e.className && String(e.className).slice(0, 40)) || e.tagName; return c; }
    }
    return null;
  }
  const pe = document.createElement('style'); pe.textContent = '*{pointer-events:auto!important}'; document.head.appendChild(pe);   // tıklanmayan katmanlar da görülsün
  const sorun = [], gorulen = new Set();
  const w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let n; (n = w.nextNode());) {
    const t = n.textContent.trim(); if (!t || !/[\p{L}\p{N}]/u.test(t)) continue;   // yalnız simge (boş yıldız ☆ gibi süs) sayılmaz
    const el = n.parentElement; if (!el || gorulen.has(el)) continue; gorulen.add(el);
    const r = el.getBoundingClientRect(); if (r.width < 2 || r.height < 2 || r.bottom < 0 || r.top > innerHeight || r.right < 0 || r.left > innerWidth) continue;
    const s = getComputedStyle(el); if (s.visibility === 'hidden' || +s.opacity === 0) continue;
    let gizli = false; for (let e = el; e; e = e.parentElement) { const z = getComputedStyle(e); if (z.display === 'none' || +z.opacity < .15) { gizli = true; break; } } if (gizli) continue;
    // yazının üstünde başka bir şey (ör. maç sonu katmanı) varsa okunan o değil
    const ust_el = document.elementFromPoint(Math.min(innerWidth-1, r.left + r.width/2), Math.min(innerHeight-1, r.top + r.height/2));
    if (ust_el && ust_el !== el && !el.contains(ust_el) && !ust_el.contains(el)) continue;
    const z = zemin(el); if (!z) continue;
    const y = rgba(s.color); if (!y) continue;
    const yz = ust([...y.slice(0,3), y[3]], z);
    const o = oran(yz, z);
    if (o < 3) sorun.push({ yazi: t.slice(0, 40), oran: +o.toFixed(2), renk: s.color, zemin: `rgb(${z.slice(0,3).map(Math.round)})`, yer: ((el.className && String(el.className).slice(0, 40)) || el.tagName) + ' ← zemin ' + z.kaynak });
  }
  pe.remove();
  return sorun;
}
"""

async def main():
    a = argparse.ArgumentParser(); a.add_argument('adres'); a.add_argument('--boyut', default='390x844'); a.add_argument('--tema', default='')
    a.add_argument('--tikla', default=''); a.add_argument('--bekle', type=int, default=1500); a.add_argument('--chrome', default='/usr/bin/google-chrome')
    g = a.parse_args(); W, H = map(int, g.boyut.split('x'))
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path=g.chrome, args=['--no-sandbox'])
        pg = await b.new_page(viewport={'width': W, 'height': H}, has_touch=True)
        await pg.goto(g.adres); await pg.wait_for_timeout(g.bekle)
        if g.tema: await pg.evaluate(f"document.documentElement.dataset.tema = '{g.tema}'")
        for s in [x for x in g.tikla.split(',') if x]:
            await pg.evaluate(f"document.querySelector({json.dumps(s)})?.click()"); await pg.wait_for_timeout(g.bekle)
        sorun = await pg.evaluate(JS); await b.close()
    for x in sorun: print(f"  ✗ {x['oran']:>4}:1  \"{x['yazi']}\"  yazı {x['renk']}  zemin {x['zemin']}  ({x['yer']})")
    print(f"{'✓ Kontrast tamam' if not sorun else f'✗ {len(sorun)} okunmayan yazı'} · {g.adres} · {g.boyut}{' · ' + g.tema if g.tema else ''}")
    sys.exit(1 if sorun else 0)
asyncio.run(main())
