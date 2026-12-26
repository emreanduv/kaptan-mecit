#!/usr/bin/env python3
"""Okunurluk denetimi (G154), Kaptan Mecit: menülerde ve MAÇ EKRANINDA her yazı, gerçekte üstünde durduğu zemine göre ölçülür.
Web: açılış (dil, oyun seçimi) ve Klasik (bütün ekranlar, maç, mola, değişiklik, devre arası, maç sonu); Türkçe, 390x844 ve 844x390.
KM3 (Modern): km3/dene/okunurluk_dene.gd Godot ile çalıştırılır (GODOT=<ikili>); bütün ekranlar ve maç.
Bu üründe açık/koyu tema seçimi yok; her katmanın tek görünümü ölçülür. Normal yazı en az 4,5:1, büyük/kalın en az 3:1.
Efsane Kafalar (www/kafatopu) legend-heads deposunun birebir kopyasıdır (araclar/kafatopu-al.sh): orada ölçülür, burada değil.
Kullanım: python3 araclar/testler/kontrast.py [web|km3] [www klasörü]   (seçim yoksa ikisi de). Sorun varsa ya da maç ekranı
ölçülemezse çıkış 1. KARE=<klasör> verilirse web ekranlarının görüntüsü yazılır (tuvaldeki yazılar gözle bakılsın diye)."""
import os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
# Gövde Kervan Yolu'ndakiyle aynı; burada kaçan dört durum eklendi: üst üste zemin katmanları ayrı okunur (saydam ışıma + çim deseni
# tek liste sayılıp yazı atlanıyordu), gövdenin (body) dolgusu da zemindir, tuvalin üstündeki yazı arkadaki atanın dolgusuyla ölçülmez,
# opaklık (opacity) yazının rengine katılır; giriş kutularının içi de ölçülür.
OLC = r"""() => {
  const lum = c => { const f = v => { v /= 255; return v <= .03928 ? v/12.92 : ((v+.055)/1.055)**2.4 }; return .2126*f(c[0])+.7152*f(c[1])+.0722*f(c[2]) };
  const renkler = s => [...s.matchAll(/rgba?\(([^)]+)\)/g)].map(m => { const p = m[1].split(/[ ,\/]+/).filter(Boolean).map(Number); return [p[0],p[1],p[2],p.length>3?p[3]:1] });
  const kar = (u,a) => [0,1,2].map(i => u[i]*u[3]+a[i]*(1-u[3]));
  const katmanlar = s => { const k = []; let d = 0, b = 0; for (let i = 0; i <= s.length; i++) { if (s[i] === '(') d++; else if (s[i] === ')') d--; if (i === s.length || (s[i] === ',' && !d)) { k.push(s.slice(b, i)); b = i+1 } } return k };
  const tuvaller = [...document.querySelectorAll('canvas,video,img,iframe')].filter(c => { const r = c.getBoundingClientRect(); return r.width > 40 && r.height > 40 });
  function zeminler(el, r) {   // {z: olası zeminler, op: yazıya binen opaklık}; altında yeterli dolgu yoksa z = null (yazı doğrudan sahnede)
    const kat = []; let ort = 0, op = 1; const x = r.left+r.width/2, y = r.top+r.height/2;
    const sahne = tuvaller.filter(c => { const q = c.getBoundingClientRect(); return x >= q.left && x <= q.right && y >= q.top && y <= q.bottom && !c.contains(el) && (c.compareDocumentPosition(el) & 4) });
    for (let e = el; e; e = e.parentElement) {
      const cs = getComputedStyle(e);
      if (sahne.some(c => e.contains(c))) break;
      const kend = [];
      if (cs.backgroundImage !== 'none') for (const k of katmanlar(cs.backgroundImage)) { if (/url\(/.test(k)) return { z: null, op }; const l = renkler(k); if (l.length) kend.push(l) }
      const c = renkler(cs.backgroundColor)[0]; if (c && c[3] > 0) kend.push([c]);
      for (const k of kend) { kat.push(k); ort = 1-(1-ort)*(1-Math.min(...k.map(x => x[3]))) }
      if (ort > .985) break;
      op *= +cs.opacity;
    }
    if (ort < .5) return { z: null, op };
    let z = [[255,255,255],[0,0,0]];
    for (const k of kat.reverse()) z = z.flatMap(a => k.map(u => kar(u,a))).filter((v,i,l) => l.findIndex(o => o.join() === v.join()) === i).slice(0,64);
    return { z, op };
  }
  const sorun = [], sahnede = [], gor = new Set(); let olculen = 0;
  const bak = (el, t) => {
    const r = el.getBoundingClientRect(); if (r.width < 1 || r.height < 1) return;
    let gizli = false, pasif = false; for (let e = el; e; e = e.parentElement) { const s = getComputedStyle(e); if (s.display === 'none' || s.visibility === 'hidden' || +s.opacity === 0) gizli = true; if (e.disabled) pasif = true; }
    // simge yazılar (★, ‹, ▶︎) da ölçülür; yalnız renkli emoji (⚽, 🏟️) atlanır, onu CSS rengi değil kendi resmi çizer
    if (gizli || pasif || !/\S/u.test(t.replace(/\p{Emoji_Presentation}|\p{Extended_Pictographic}\uFE0F|[\uFE0F\u200D\u{1F3FB}-\u{1F3FF}]/gu, ''))) return;
    let k = el; while (k && !k.id) k = k.parentElement;
    const yer = `#${k ? k.id : '?'} .${(''+el.className).slice(0,20)}  "${t.slice(0,40)}"`;
    const cs = getComputedStyle(el), y = renkler(cs.color)[0], q = zeminler(el, r); if (!y || y[3] === 0) return;
    if (!q.z) { sahnede.push(yer); return }
    olculen++; y[3] *= q.op;
    const oran = Math.min(...q.z.map(b => { const a = lum(kar(y,b)), c = lum(b); return (Math.max(a,c)+.05)/(Math.min(a,c)+.05) }));
    const px = parseFloat(cs.fontSize), esik = px >= 24 || (+cs.fontWeight >= 700 && px >= 18.66) ? 3 : 4.5;
    if (oran < esik) sorun.push(`${oran.toFixed(2)} < ${esik}  ${yer}  ${cs.color} ${px}px`);
  };
  const w = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let n; (n = w.nextNode());) {
    const t = n.textContent.trim(), el = n.parentElement; if (!t || !el || gor.has(el) || /^(SCRIPT|STYLE|OPTION|TEXTAREA)$/.test(el.tagName)) continue; gor.add(el); bak(el, t);
  }
  for (const el of document.querySelectorAll('input:not([type=checkbox]):not([type=range]):not([type=color]),textarea,select')) bak(el, el.tagName === 'SELECT' ? (el.selectedOptions[0]||{}).text || '' : el.value || '');
  return { olculen, sorun, sahnede };
}"""

def tarayici(p):
    yol = "/opt/pw-browsers/chromium"
    return p.chromium.launch(executable_path=yol if os.path.isfile(yol) else None, args=["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"])

def web_kos(ayar):
    www, boy = ayar; cikti = []; mac = 0; sayac = 0
    from playwright.sync_api import sync_playwright
    with sync_playwright() as p:
        b = tarayici(p)
        bag = b.new_context(viewport=boy, locale="tr-TR", has_touch=True, is_mobile=True)
        bag.route(re.compile(r"^https?://"), lambda r: r.abort())
        pg = bag.new_page()
        def olc(ad, en_az=1):
            nonlocal sayac
            s = pg.evaluate(OLC); cikti.append((ad, s["olculen"], s["sorun"], s["sahnede"]))
            if s["olculen"] < en_az: cikti.append((ad, 0, [f"{ad} ölçülemedi ({s['olculen']} yazı)"], []))
            if os.environ.get("KARE"): sayac += 1; pg.screenshot(path=os.path.join(os.environ["KARE"], f"web-{boy['width']}-{sayac:02d}-{re.sub(r'[^0-9A-Za-zçğıöşüÇĞİÖŞÜ]+', '_', ad)}.png"))
            return s["olculen"]
        def js(k, bekle=250):
            pg.evaluate("k => { (0, eval)(k) }", k); pg.wait_for_timeout(bekle)
            if pg.evaluate("/uyumsuzdu|Bir sorun oldu/.test(document.body.innerText)"): raise SystemExit("HATA: ekran çizilemedi, ölçüm geçersiz: " + k)
        kok = "file://" + www
        pg.goto(kok + "/index.html"); pg.wait_for_timeout(500); olc("açılış dil", 4)
        js("document.querySelector('.dil[data-dil=tr]').click()"); olc("açılış oyun seçimi", 10)
        js("$('#hata').hidden=false;$('#hata').textContent=M.tr.kapandi;for(const i of ['tamAl','tamGeri']){const e=document.getElementById(i);e.hidden=false;e.textContent='Tam Sürüm'}"); olc("açılış uyarı ve Tam Sürüm", 12)
        js("$('#yukle').textContent=M.tr.yukle;$('#yukle').hidden=false"); olc("açılış yükleniyor")
        pg.goto(kok + "/klasik/index.html?dil=tr"); pg.wait_for_timeout(1200); olc("klasik ana menü", 8)
        for s in ("quick", "career-new", "howto", "settings", "duzen", "kupa"): js(f"go('{s}')"); olc("klasik " + s, 5)
        js("UI.silOnay=true;go('settings')"); olc("klasik verileri sil sorusu", 5)
        js("UI.silOnay=false;UI.kmdMsg='Deneme';UI.kmdOnay=true;go('duzen')"); olc("klasik düzenleme uyarısı", 5)
        js("UI.kmdOnay=false;UI.clg='tr';UI.cteam=LEAGUES.tr.t[0][0];go('career-new')"); olc("klasik kulüp seçili", 5)
        js("newCareer('tr',LEAGUES.tr.t[0][0]);UI.tab='tablo';for(let i=0;i<9;i++){const m=myMatch(S.car),[x,y]=simScore(team('tr',m.h),team('tr',m.a));finishWeek(x,y,null)}go('career')"); olc("klasik kariyer", 40)
        for t in pg.evaluate("[...document.querySelectorAll('[data-act=ctab]')].map(e => e.dataset.v)"): js(f"UI.tab='{t}';render()"); olc("klasik kariyer " + t, 10)
        js("UI.screen='home';render()"); olc("klasik ana menü kariyerli", 8)
        js("$('#app').insertAdjacentHTML('beforeend','<section class=\"screen\">'+kmTamKart(false)+kmTamKart(true)+'</section>'+kmPuanKutusu());kmTost('Deneme')"); olc("klasik Tam Sürüm, puan, bildirim", 10)
        js("go('kupa');document.querySelector('[data-act=kteam]').click()"); olc("klasik kupa seçimi", 5)
        js("document.querySelector('[data-act=kbasla]').click()"); olc("klasik kupa", 5)
        js("for(let i=0;i<9&&!S.kupa.bitti&&!S.kupa.elendi;i++)kupaSimMac();S.kupa.elendi=true;render()"); olc("klasik kupa elendi", 5)
        js("kupaKazandi=()=>true;S.kupa.elendi=false;S.kupa.bitti=true;render()"); olc("klasik kupa şampiyon", 5)
        js("S.kupa=null;persist()")
        # maç
        js("go('quick');document.querySelector('[data-act=qplay]').click()", 700); olc("klasik maç tanıtımı", 5)
        js("document.querySelector('#pmenu [data-g=go]').click()", 2600)
        js("banner('GOL!','Deneme golü','#1d3f7a');document.getElementById('tekrarR').hidden=false"); mac = olc("klasik maç", 5)
        if not pg.evaluate("!document.getElementById('game').hidden && !!M && !M.paused && document.getElementById('cv').width > 0"): mac = 0
        js("document.getElementById('kbhint').style.display='block';document.querySelectorAll('.bt .kb').forEach(e=>e.style.display='block')"); olc("klasik maç klavye", 5)
        js("togglePause()"); olc("klasik mola", 6)
        js("document.querySelectorAll('#pmenu details').forEach(d => d.open=true)"); olc("klasik mola ayrıntı", 6)
        js("document.querySelector('#pmenu [data-g=subs]').click()"); olc("klasik değişiklik", 15)
        js("M.sel={out:3,in:1};M.P.filter(p=>p.team===0)[2].inj=true;showSubs()"); olc("klasik değişiklik seçili", 15)
        js("showSubs();document.getElementById('pmenu').innerHTML='';M.paused=false;togglePause();document.querySelector('#pmenu [data-g=howto]').click()"); olc("klasik maçta yardım", 6)
        js("document.querySelector('#pmenu [data-g=pback]').click();M.T[0].score=0;scoreGoal(0,null,true);scoreGoal(1,null,true);scoreGoal(0,null,true);endMatch(false)", 900); olc("klasik maç sonu", 25)
        js("(()=>{const e=document.querySelector('[data-act=okart]');if(e)e.click()})()", 400); olc("klasik oyuncu kartı", 25)
        b.close()
    return boy, mac, cikti

def web(www):
    hata = 0; gorulen = set(); sahne = {}
    with ThreadPoolExecutor(2) as h:
        for boy, mac, cikti in h.map(web_kos, [(www, {"width": w, "height": y}) for w, y in ((390, 844), (844, 390))]):
            print(f"== web {boy['width']}x{boy['height']} (tek görünüm): {sum(c[1] for c in cikti)} yazı ölçüldü, maç ekranında {mac}")
            if mac < 5: hata += 1; print("  HATA: maç ekranı ölçülemedi")
            for ad, _, s, z in cikti:
                for x in s:
                    hata += 1
                    if (boy["width"], x) not in gorulen: gorulen.add((boy["width"], x)); print(f"  {ad}: {x}")
                for x in z: sahne.setdefault(x, ad)
    print(f"sahne / tuval üstünde, gözle bakılacak: {len(sahne)}")
    for x, ad in sahne.items(): print(f"  ~ {ad}: {x}")
    print("web hata =", hata, " tekil =", len(gorulen)); return hata

def km3():
    g = os.environ.get("GODOT")
    if not g: print("HATA: KM3 ölçülemedi (GODOT=<Godot 4.7.2 ikilisi> verilmedi)"); return 1
    proje = os.path.join(KOK, "km3")
    subprocess.run([g, "--headless", "--path", proje, "--import"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)
    with tempfile.TemporaryDirectory() as t:   # denemenin kendi kayıt klasörü
        r = subprocess.run([g, "--headless", "--path", proje, "-s", "dene/okunurluk_dene.gd"], env=dict(os.environ, XDG_DATA_HOME=t), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace", timeout=900)
    print("\n".join(x for x in r.stdout.splitlines() if re.match(r"==|  |sahne|okunurluk|SCRIPT ERROR", x)))
    # Godot'nun başsız çıkışta bilinen çökmesi (134) var; sonuç satırı belirler: satır yoksa ölçüm bitmemiştir
    s = re.search(r"^okunurluk_dene .* hata=(\d+)", r.stdout, re.M)
    if not s: print("HATA: KM3 ölçümü bitmedi, çıkış", r.returncode); return 1
    return int(s[1]) + (1 if "SCRIPT ERROR" in r.stdout else 0)

if __name__ == "__main__":
    sec = [x for x in sys.argv[1:] if x in ("web", "km3")] or ["web", "km3"]
    kl = [x for x in sys.argv[1:] if x not in ("web", "km3")]
    hata = 0
    if "web" in sec: hata += web(os.path.abspath(kl[0]) if kl else os.path.join(KOK, "www"))
    if "km3" in sec: hata += km3()
    print("hata =", hata); sys.exit(1 if hata else 0)
