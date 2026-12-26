#!/usr/bin/env python3
"""Okunurluk denetimi (G154), Kaptan Mecit: menülerde ve MAÇ EKRANINDA her yazı, gerçekte üstünde durduğu zemine göre ölçülür.
Web: açılış (dil, oyun seçimi; Türkçe ve İngilizce) ve Klasik (bütün ekranlar, maç, mola, değişiklik, maç sonu; Klasik yalnız Türkçedir);
390x844, 844x390 ve masaüstü 1280x720. Her ekranın hedefi (seçici) ve EN_AZ alt sınırı var: görünmeyen ya da boş ekran hatadır.
KM3 (Modern): km3/dene/okunurluk_dene.gd Godot ile çalıştırılır (GODOT=<ikili>); bütün ekranlar ve maç.
Bu üründe açık/koyu tema seçimi yok; her katmanın tek görünümü ölçülür. Normal yazı en az 4,5:1, büyük/kalın en az 3:1.
Efsane Kafalar (www/kafatopu) legend-heads deposunun birebir kopyasıdır (araclar/kafatopu-al.sh): orada ölçülür, burada değil.
Kullanım: python3 araclar/testler/kontrast.py [web|km3] [--boz] [www klasörü]   (seçim yoksa ikisi de). Sorun varsa ya da bir ekran
ölçülemezse çıkış 1. --boz: her ekranın içi boşaltılır, sınıra takılmayan ekran hatadır (denetimin denetimi). KARE=<klasör> verilirse web ekranlarının görüntüsü yazılır (tuvaldeki yazılar gözle bakılsın diye)."""
import os, re, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor
KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
# Gövde Kervan Yolu'ndakiyle aynı; burada kaçan dört durum eklendi: üst üste zemin katmanları ayrı okunur (saydam ışıma + çim deseni
# tek liste sayılıp yazı atlanıyordu), gövdenin (body) dolgusu da zemindir, tuvalin üstündeki yazı arkadaki atanın dolgusuyla ölçülmez,
# opaklık (opacity) yazının rengine katılır; giriş kutularının içi de ölçülür.
OLC = r"""kok => {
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
  const sorun = [], sahnede = [], gor = new Set(), hedef = document.querySelector(kok); let olculen = 0, hedefte = 0;
  const bak = (el, t) => {
    const r = el.getBoundingClientRect(); if (r.width < 1 || r.height < 1) return;
    let gizli = false, pasif = false; for (let e = el; e; e = e.parentElement) { const s = getComputedStyle(e); if (s.display === 'none' || s.visibility === 'hidden' || +s.opacity === 0) gizli = true; if (e.disabled) pasif = true; }
    // simge yazılar (★, ‹, ▶︎) da ölçülür; yalnız renkli emoji (⚽, 🏟️) atlanır, onu CSS rengi değil kendi resmi çizer
    if (gizli || pasif || !/\S/u.test(t.replace(/\p{Emoji_Presentation}|\p{Extended_Pictographic}\uFE0F|[\uFE0F\u200D\u{1F3FB}-\u{1F3FF}]/gu, ''))) return;
    let k = el; while (k && !k.id) k = k.parentElement;
    const yer = `#${k ? k.id : '?'} .${(''+el.className).slice(0,20)}  "${t.slice(0,40)}"`;
    const cs = getComputedStyle(el), y = renkler(cs.color)[0], q = zeminler(el, r); if (!y || y[3] === 0) return;
    if (hedef && hedef.contains(el)) hedefte++;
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
  // yandan taşma ve üst ortadaki FM düğmesinin altında kalan yazı (Klasik menü ekranları, sayfa başındayken)
  if (document.documentElement.scrollWidth > innerWidth + 1) sorun.push(`ekran yandan taşıyor: ${document.documentElement.scrollWidth} / ${innerWidth}`);
  const fm = document.getElementById('kmFM'), f = fm && fm.style.display !== 'none' && scrollY < 1 && kok === '#app' && fm.getBoundingClientRect();
  if (f) for (const el of gor) { if (fm.contains(el) || !hedef.contains(el)) continue; const a = document.createRange(); a.selectNodeContents(el);
    for (const r of a.getClientRects()) if (r.width && r.left < f.right && r.right > f.left && r.top < f.bottom && r.bottom > f.top) { sorun.push(`FM düğmesinin altında: "${el.textContent.trim().slice(0,40)}"`); break } }
  const hr = hedef && hedef.getBoundingClientRect(), gorunur = !!hedef && hr.width > 1 && hr.height > 1 && hr.top < innerHeight && hr.left < innerWidth && hr.right > 0 && getComputedStyle(hedef).visibility !== 'hidden';
  return { olculen, sorun, sahnede, hedefte, gorunur };
}"""

# ekran başına en az yazı (hedefin içinde): küçük ekranlarda (en çok 7) hepsi, ötekilerde görülen en azın %80'i (AYRINTI=1 yazar)
EN_AZ = {
    "açılış dil": 5, "açılış oyun seçimi": 11, "açılış uyarı ve Tam Sürüm": 13, "açılış yükleniyor": 1, "klasik ana menü": 18, "klasik quick": 54,
    "klasik career-new": 48, "klasik howto": 42, "klasik settings": 32, "klasik duzen": 69, "klasik kupa": 39, "klasik verileri sil sorusu": 33,
    "klasik düzenleme uyarısı": 72, "klasik kulüp seçili": 50, "klasik kariyer": 141, "klasik kariyer tablo": 141, "klasik kariyer fikstur": 82,
    "klasik kariyer kral": 68, "klasik ana menü kariyerli": 20, "klasik Tam Sürüm, puan, bildirim": 30, "klasik puan sorusu": 5,
    "klasik bildirim": 1, "klasik kupa seçimi": 39, "klasik kupa elendi": 7, "klasik kupa şampiyon": 8, "klasik maç tanıtımı": 31, "klasik maç": 9,
    "klasik maç tabelası": 4, "klasik maç duyurusu": 2, "klasik tekrar düğmesi": 2, "klasik maç klavye": 11, "klasik mola": 32,
    "klasik mola ayrıntı": 32, "klasik değişiklik": 40, "klasik değişiklik seçili": 41, "klasik maçta yardım": 36, "klasik maç sonu": 74,
    "klasik oyuncu kartı": 16, "klasik kupa turu": 6}
BOZ = False

def tarayici(p):
    yol = "/opt/pw-browsers/chromium"
    return p.chromium.launch(executable_path=yol if os.path.isfile(yol) else None, args=["--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist"])

def web_kos(ayar):
    www, boy = ayar; cikti = []; sayac = 0; en_dusuk = {}; masa = boy['width'] >= 1280
    from playwright.sync_api import sync_playwright
    with sync_playwright() as p:
        b = tarayici(p)
        bag = b.new_context(viewport=boy, locale="tr-TR", has_touch=not masa, is_mobile=not masa)
        bag.route(re.compile(r"^https?://"), lambda r: r.abort())
        pg = bag.new_page()
        def olc(ad, kok, sinir=None):
            nonlocal sayac
            az = EN_AZ.get(sinir or ad)
            if BOZ and pg.query_selector(kok):   # ekran boş çizilmiş gibi
                pg.evaluate("k => { const e = document.querySelector(k); window.__boz = document.createDocumentFragment(); while (e.firstChild) window.__boz.append(e.firstChild) }", kok)
                s = pg.evaluate(OLC, kok); pg.evaluate("k => { document.querySelector(k).append(window.__boz) }", kok)
                cikti.append((ad, 0, [] if s["hedefte"] < az else [f"{ad}: boş çizilince yakalanmadı"], [])); return 0
            s = pg.evaluate(OLC, kok); cikti.append((ad, s["olculen"], list(s["sorun"]), s["sahnede"])); sorun = cikti[-1][2]
            en_dusuk[sinir or ad] = min(s["hedefte"], en_dusuk.get(sinir or ad, 9999))
            if az is None: sorun.append(f"{ad}: alt sınır tanımlı değil")
            elif s["hedefte"] < az: sorun.append(f"{ad} ölçülemedi ({s['hedefte']} yazı, en az {az})")
            if not s["gorunur"]: sorun.append(f"{ad}: ekranda görünmüyor")
            if os.environ.get("KARE"): sayac += 1; pg.screenshot(path=os.path.join(os.environ["KARE"], f"web-{boy['width']}-{sayac:02d}-{re.sub(r'[^0-9A-Za-zçğıöşüÇĞİÖŞÜ]+', '_', ad)}.png"))
            return s["hedefte"]
        def js(k, bekle=250):
            pg.evaluate("k => { (0, eval)(k) }", k); pg.wait_for_timeout(bekle)
            if pg.evaluate("/uyumsuzdu|Bir sorun oldu/.test(document.body.innerText)"): raise SystemExit("HATA: ekran çizilemedi, ölçüm geçersiz: " + k)
        kok = "file://" + www
        for d in ("tr", "en"):
            pg.goto(kok + "/index.html"); pg.wait_for_timeout(500); olc(f"açılış dil {d}", "#dilEkran", "açılış dil")
            js(f"document.querySelector('.dil[data-dil={d}]').click()"); olc(f"açılış oyun seçimi {d}", "#oyunEkran", "açılış oyun seçimi")
            js("$('#hata').hidden=false;$('#hata').textContent=M.%s.kapandi;for(const i of ['tamAl','tamGeri']){const e=document.getElementById(i);e.hidden=false;e.textContent='Tam Sürüm'}" % d); olc(f"açılış uyarı ve Tam Sürüm {d}", "#oyunEkran", "açılış uyarı ve Tam Sürüm")
            js("$('#yukle').textContent=M.%s.yukle;$('#yukle').hidden=false" % d); olc(f"açılış yükleniyor {d}", "#yukle", "açılış yükleniyor")
            pg.evaluate("localStorage.clear()")
        pg.goto(kok + "/klasik/index.html?dil=tr"); pg.wait_for_timeout(1200); olc("klasik ana menü", "#app")
        for s in ("quick", "career-new", "howto", "settings", "duzen", "kupa"): js(f"go('{s}')"); olc("klasik " + s, "#app")
        js("UI.silOnay=true;go('settings')"); olc("klasik verileri sil sorusu", "#app")
        js("UI.silOnay=false;UI.kmdMsg='Deneme';UI.kmdOnay=true;go('duzen')"); olc("klasik düzenleme uyarısı", "#app")
        js("UI.kmdOnay=false;UI.clg='tr';UI.cteam=LEAGUES.tr.t[0][0];go('career-new')"); olc("klasik kulüp seçili", "#app")
        js("newCareer('tr',LEAGUES.tr.t[0][0]);UI.tab='tablo';for(let i=0;i<9;i++){const m=myMatch(S.car),[x,y]=simScore(team('tr',m.h),team('tr',m.a));finishWeek(x,y,null)}go('career')"); olc("klasik kariyer", "#app")
        for t in pg.evaluate("[...document.querySelectorAll('[data-act=ctab]')].map(e => e.dataset.v)"): js(f"UI.tab='{t}';render()"); olc("klasik kariyer " + t, "#app")
        js("UI.screen='home';render()"); olc("klasik ana menü kariyerli", "#app")
        js("$('#app').insertAdjacentHTML('beforeend','<section class=\"screen\">'+kmTamKart(false)+kmTamKart(true)+'</section>'+kmPuanKutusu());kmTost('Deneme')"); olc("klasik Tam Sürüm, puan, bildirim", "#app"); olc("klasik puan sorusu", "#puanKutu"); olc("klasik bildirim", ".km-tost")
        js("go('kupa');document.querySelector('[data-act=kteam]').click()"); olc("klasik kupa seçimi", "#app")
        js("document.querySelector('[data-act=kbasla]').click()"); olc("klasik kupa turu", "#app")
        js("for(let i=0;i<9&&!S.kupa.bitti&&!S.kupa.elendi;i++)kupaSimMac();S.kupa.elendi=true;render()"); olc("klasik kupa elendi", "#app")
        js("kupaKazandi=()=>true;S.kupa.elendi=false;S.kupa.bitti=true;render()"); olc("klasik kupa şampiyon", "#app")
        js("S.kupa=null;persist()")
        # maç
        js("go('quick');document.querySelector('[data-act=qplay]').click()", 700); olc("klasik maç tanıtımı", "#pmenu")
        js("document.querySelector('#pmenu [data-g=go]').click()", 2600)
        js("banner('GOL!','Deneme golü','#1d3f7a');document.getElementById('tekrarR').hidden=false"); olc("klasik maç", "#game"); olc("klasik maç tabelası", "#sb"); olc("klasik maç duyurusu", "#banner"); olc("klasik tekrar düğmesi", "#tekrarR")
        if not pg.evaluate("!document.getElementById('game').hidden && !!M && !M.paused && document.getElementById('cv').width > 0"): cikti.append(("klasik maç", 0, ["maç başlamadı"], []))
        js("document.getElementById('kbhint').style.display='block';document.querySelectorAll('.bt .kb').forEach(e=>e.style.display='block')"); olc("klasik maç klavye", "#game")
        js("togglePause()"); olc("klasik mola", "#pmenu")
        js("document.querySelectorAll('#pmenu details').forEach(d => d.open=true)"); olc("klasik mola ayrıntı", "#pmenu")
        js("document.querySelector('#pmenu [data-g=subs]').click()"); olc("klasik değişiklik", "#pmenu")
        js("M.sel={out:3,in:1};M.P.filter(p=>p.team===0)[2].inj=true;showSubs()"); olc("klasik değişiklik seçili", "#pmenu")
        js("showSubs();document.getElementById('pmenu').innerHTML='';M.paused=false;togglePause();document.querySelector('#pmenu [data-g=howto]').click()"); olc("klasik maçta yardım", "#pmenu")
        js("document.querySelector('#pmenu [data-g=pback]').click();M.T[0].score=0;scoreGoal(0,null,true);scoreGoal(1,null,true);scoreGoal(0,null,true);endMatch(false)", 900); olc("klasik maç sonu", "#app")
        js("(()=>{const e=document.querySelector('[data-act=okart]');if(e)e.click()})()")
        try: pg.wait_for_selector("#okart", timeout=15000)   # kariyer verisi sonradan yüklenir
        except Exception: pass   # açılmadıysa olc hata yazar
        olc("klasik oyuncu kartı", "#okart")
        b.close()
    if os.environ.get("AYRINTI"): print("en az:", boy, en_dusuk)
    return boy, cikti

def web(www):
    hata = 0; gorulen = set(); sahne = {}
    with ThreadPoolExecutor(2) as h:
        for boy, cikti in h.map(web_kos, [(www, {"width": w, "height": y}) for w, y in ((390, 844), (844, 390), (1280, 720))]):
            print(f"== web {boy['width']}x{boy['height']} (tek görünüm): {sum(c[1] for c in cikti)} yazı ölçüldü, {len(cikti)} ölçüm")
            for ad, _, s, z in cikti:
                for x in s:
                    hata += 1
                    if (boy["width"], x) not in gorulen: gorulen.add((boy["width"], x)); print(f"  {ad}: {x}")
                for x in z: sahne.setdefault(x, ad)
    print(f"sahne / tuval üstünde, gözle bakılacak: {len(sahne)}")
    for x, ad in sahne.items(): print(f"  ~ {ad}: {x}")
    if BOZ: print(f"boş ekran denemesi: web, 3 boy, yakalanmayan {hata}")
    print("web hata =", hata, " tekil =", len(gorulen)); return hata

def km3():
    g = os.environ.get("GODOT")
    if not g: print("HATA: KM3 ölçülemedi (GODOT=<Godot 4.7.2 ikilisi> verilmedi)"); return 1
    proje = os.path.join(KOK, "km3")
    subprocess.run([g, "--headless", "--path", proje, "--import"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=600)
    def kos(dil):   # her tur kendi kayıt klasöründe
        with tempfile.TemporaryDirectory() as t:
            r = subprocess.run([g, "--headless", "--path", proje, "-s", "dene/okunurluk_dene.gd", "--", "--dil=" + dil] + (["--boz"] if BOZ else []), env=dict(os.environ, XDG_DATA_HOME=t),
                stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace", timeout=2400)
        # Godot'nun başsız çıkışta bilinen çökmesi (134) var; sonuç satırı belirler: satır yoksa ölçüm bitmemiştir
        s = re.search(r"^okunurluk_dene .* hata=(\d+)", r.stdout, re.M)
        ek = "" if s else f"HATA: KM3 ölçümü bitmedi ({dil}), çıkış {r.returncode}"
        return "\n".join(x for x in r.stdout.splitlines() if re.match(r"==|  |sahne|boş ekran|okunurluk|SCRIPT ERROR", x)) + ek, int(s[1]) + (1 if "SCRIPT ERROR" in r.stdout else 0) if s else 1
    with ThreadPoolExecutor(2) as h:
        S = list(h.map(kos, ("tr", "en")))
    for m, _ in S: print(m)
    return sum(n for _, n in S)

if __name__ == "__main__":
    BOZ = "--boz" in sys.argv; sys.argv = [x for x in sys.argv if x != "--boz"]
    sec = [x for x in sys.argv[1:] if x in ("web", "km3")] or ["web", "km3"]
    kl = [x for x in sys.argv[1:] if x not in ("web", "km3")]
    hata = 0
    if "web" in sec: hata += web(os.path.abspath(kl[0]) if kl else os.path.join(KOK, "www"))
    if "km3" in sec: hata += km3()
    print("hata =", hata); sys.exit(1 if hata else 0)
