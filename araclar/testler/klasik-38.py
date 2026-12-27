#!/usr/bin/env python3
"""38 kuralı (G146), Nostaljik Futbol (Klasik): kariyerde ilk 38 lig maçı ücretsiz, sezonlar arası sayılır.
Yeni oyuncu 38 / 39, eski kayıtlar (5, 20, 34. hafta; 2. ve 3. sezon), eskisinden erken kilit yok, satın al / geri yükle, sahibi, iki dil,
390x844 ve 844x390, çift dokunuş, açılışta kayda yazmama. Kullanım: python3 araclar/testler/klasik-38.py [www klasörü]; sorun varsa çıkış 1."""
import functools, http.server, json, os, re, sys, threading
from playwright.sync_api import sync_playwright
KOK = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WWW = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.join(KOK, "www")
hata, bakilan = [], 0


class Sessiz(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *a): pass


def bak(ok, ad):
    global bakilan
    bakilan += 1
    if not ok: hata.append(ad); print("  HATA", ad)


# Mağaza uygulaması taklidi: gerçek tam-surum.js, sahte eklenti. __sahip: hesapta satın alım var; __iste: çağrılan mağaza işlemleri
MAGAZA = """window.__iste=[];window.__sahip=%s;window.Capacitor={getPlatform:()=>'ios',Plugins:{NativePurchases:{
 getProducts:async()=>({products:[]}),purchaseProduct:async()=>{__iste.push('al');return window.__iptal?{}:{transactionId:'1'}},
 restorePurchases:async()=>{__iste.push('geri')},getPurchases:async()=>({purchases:window.__sahip?[{productIdentifier:'com.anduv.kaptanmecit.tamsurum'}]:[]})}}};
 try{sessionStorage.setItem('tamSurum.kontrol','1')}catch(e){}
 const __s=Storage.prototype.setItem;window.__yazis=[];Storage.prototype.setItem=function(k,v){if(k==='retrolig.v1')__yazis.push(v);return __s.call(this,k,v)};"""
# eski sürümün kaydı: 38 alanları yok; sezon = kaçıncı sezon, hafta = sıradaki hafta, bitti = sezonun son haftası da oynandı
KAYIT = """([lg,sezon,hafta,bitti]) => { localStorage.removeItem('retrolig.v1'); S={set:S.set}; const id=LEAGUES[lg].t[0][0]; newCareer(lg,id); const c=S.car; delete S.sinir38; delete S.mac38;
 for(let i=1;i<sezon;i++) c.history.push({year:2025+i,team:id,lg,pos:1,champ:'x'}); c.year=2025+sezon; const n=bitti?c.fx.length:hafta-1;
 for(let w=0;w<n;w++) for(const m of c.fx[w]){m.hs=1;m.as=0} c.week=n+1; if(bitti){c.done=true;c.history.push({year:c.year,team:id,lg,pos:1,champ:'x'})}
 const k=JSON.stringify(S); localStorage.setItem('retrolig.v1',k); localStorage.setItem('km.rehber','{"gor":{},"kapali":true}'); return c.fx.length }"""
OYNA = "() => { UI.screen='career'; render(); const b=document.querySelector('[data-act=csim]'); if(!b) return false; b.click(); return true }"
KILIT = "() => { UI.screen='career'; render(); return !!document.querySelector('#app [data-act=tamAl]') }"


def main():
    srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Sessiz, directory=WWW))
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    adres = f"http://127.0.0.1:{srv.server_address[1]}"
    yol = "/opt/pw-browsers/chromium"
    with sync_playwright() as p:
        br = p.chromium.launch(executable_path=yol if os.path.isfile(yol) else None)

        def ac(dil="tr", boy=(390, 844), sahip=False, tam=None, kayit=None, sayfa="/klasik/index.html"):
            bag = br.new_context(viewport={"width": boy[0], "height": boy[1]}, has_touch=True)
            bag.route(re.compile(r"^https?://(?!127\.0\.0\.1)"), lambda r: r.abort())
            bag.add_init_script(MAGAZA % json.dumps(sahip))
            hak = {"goc": 1}
            if tam: hak["tam"] = True
            bag.add_init_script("if(!localStorage.getItem('tamSurum.kaptanmecit'))localStorage.setItem('tamSurum.kaptanmecit',%s);" % json.dumps(json.dumps(hak)))
            if kayit: bag.add_init_script("if(!localStorage.getItem('retrolig.v1'))localStorage.setItem('retrolig.v1',%s);" % json.dumps(kayit))
            pg = bag.new_page(); pg.set_default_timeout(20000)
            pg.on("pageerror", lambda e: bak(False, f"betik hatası: {e}"))
            pg.goto(adres + sayfa + "?dil=" + dil); pg.wait_for_timeout(400)
            return bag, pg

        def eski(pg, lg="tr", sezon=1, hafta=1, bitti=False):
            n = pg.evaluate(KAYIT, [lg, sezon, hafta, bitti]); k = pg.evaluate("localStorage.getItem('retrolig.v1')"); return n, k

        def kac(pg, en=130):   # kilide kadar kaç maç oynanabiliyor (biten sezonda YENİ SEZON'a basılır)
            return pg.evaluate("""en => { let n=0; if(typeof KORU==="undefined")window.KORU={}; while(n<en){ UI.screen='career'; render(); const y=document.querySelector('[data-act=newseason]');
              if(y){ for(const k in KORU)KORU[k]=-1e4; y.click() } const b=document.querySelector('[data-act=csim]'); if(!b) break; b.click(); n++ } return n }""", en)

        # 1) yeni oyuncu: 38 maç oynanır, 39. açılmaz; 34 haftalık ligde ikinci sezona geçilir
        bag, pg = ac()
        pg.evaluate("newCareer('tr',LEAGUES.tr.t[0][0])")
        n = kac(pg)
        bak(n == 38, f"yeni oyuncu {n} maç oynadı (38 olmalı)")
        d = pg.evaluate("JSON.parse(localStorage.getItem('retrolig.v1'))")
        bak(d.get("sinir38") == 38 and d.get("mac38") == 38 and d["car"]["year"] == 2027 and d["car"]["week"] == 5 and len(d["car"]["history"]) == 1, "yeni oyuncu kaydı: %s %s %s" % (d.get("sinir38"), d.get("mac38"), d["car"]["week"]))
        bak(pg.evaluate(KILIT), "38'den sonra Tam Sürüm kartı yok")
        pg.reload(); pg.wait_for_timeout(400)
        bak(pg.evaluate(KILIT) and pg.evaluate("S.car.week") == 5, "yeniden açılışta kilit ya da ilerleme yerinde değil")
        pg.evaluate("UI.screen='career-new';UI.cteam=LEAGUES.tr.t[1][0];render()")
        bak(pg.evaluate("!document.querySelector('[data-act=cstart]')"), "kilitliyken yeni kariyer başlatılabiliyor (kayıt silinir)")
        # 38 haftalık ligde 38. maç sezonun son maçıdır: sezon özeti durur, yeni sezon Tam Sürüm'de
        pg.evaluate("localStorage.removeItem('retrolig.v1');S={set:S.set};newCareer('en',LEAGUES.en.t[0][0])"); n = kac(pg)
        t = pg.evaluate("UI.screen='career',render(),document.querySelector('#app').innerText")
        bak(n == 38 and pg.evaluate("S.car.done") and "SEZON BİTTİ" in t and "TAM SÜRÜM" in t and "YENİ SEZON" not in t, f"38 haftalık lig sonu: {n}")
        bag.close()

        # 2) eski kayıtlar: sınır, açılışta yazmama, eskisinden erken kilit yok
        bag, pg = ac()
        for ad, a, kalan, sinir in [("5. hafta", ("tr", 1, 5), 34, 38), ("20. hafta", ("tr", 1, 20), 19, 38), ("34. hafta", ("tr", 1, 34), 5, 38),
                                    ("2. sezon 10. hafta", ("tr", 2, 10), 33, 76), ("3. sezon 12. hafta", ("tr", 3, 12), 35, 114),
                                    ("46 maçta (2. sezon 13)", ("tr", 2, 13), 30, 76)]:
            eski(pg, *a); n = kac(pg); s = pg.evaluate("S.sinir38")
            bak(n == kalan and s == sinir, f"eski kayıt {ad}: {n} maç, sınır {s} (beklenen {kalan}, {sinir})")
        en_erken = pg.evaluate("""() => { const k=[]; let say=0; for(const lg of ['tr','en','at','us','mt']) for(let z=1;z<=4;z++){ const L=(LEAGUES[lg].t.length-1)*2;
            for(let w=1;w<=L+1;w++){ const id=LEAGUES[lg].t[0][0]; const biten=w>L; const h=Array.from({length:z-1+(biten?1:0)},()=>({lg}));
              S={set:S.set,sinir23:23,car:{lg,id,year:2025+z,week:w,fx:Array(L).fill([]),goals:{},done:biten,history:h}}; say++;
              const eskiKilit=!biten&&w>Math.floor(L/2); if(kmLigKilit()&&!eskiKilit)k.push([lg,z,w]);
              const t=(z-1)*L+w-1, eskiSon=eskiKilit?0:(biten?t:(z-1)*L)+Math.floor(L/2); const s=kmSinir38(); if(s%38||s<eskiSon||s<=t)k.push([lg,z,w,s,eskiSon]) }} return [say,k.slice(0,5)] }""")
        bak(en_erken[0] > 400 and not en_erken[1], f"eskisinden erken kilitlenen kayıt: {en_erken}")
        for a in [("tr", 1, 5), ("tr", 2, 10)]:
            _, k = eski(pg, *a); b2, p2 = ac(kayit=k); p2.evaluate("for(const e of ['home','career','career-new','settings','howto','kupa']){UI.screen=e;render()}")
            bak(p2.evaluate("__yazis.filter(v=>/38/.test(Object.keys(JSON.parse(v)).join())).length") == 0 and p2.evaluate("localStorage.getItem('retrolig.v1')") == k, f"açılışta kayda yazıldı {a}")
            p2.evaluate(OYNA); bak(p2.evaluate("JSON.parse(localStorage.getItem('retrolig.v1')).sinir38") == (76 if a[1] == 2 else 38), f"maç sonunda sınır yazılmadı {a}"); b2.close()
        # yarım bırakılan kariyer de sayılır; yarım kariyerin maçları kaybolmaz
        eski(pg, "tr", 1, 11); pg.evaluate("newCareer('en',LEAGUES.en.t[0][0])"); n = kac(pg); bak(n == 28, f"yarım kariyerden sonra {n} maç (28 olmalı)")
        bag.close()

        # 3) satın alma, geri yükleme, sahibi, iki dil, iki ekran; kart maç sonunda da çıkar
        for dil in ("tr", "en"):
            for boy in ((390, 844), (844, 390)):
                ad = f"{dil} {boy[0]}x{boy[1]}"
                for yol2 in ("al", "geri"):
                    bag, pg = ac(dil, boy, sahip=yol2 == "geri"); eski(pg, "tr", 2, 4); pg.evaluate("S.sinir38=38;S.mac38=37")
                    pg.evaluate("UI.screen='career';render();document.querySelector('[data-act=cplay]').click()"); pg.wait_for_timeout(300)
                    bak(pg.evaluate("!!M && !!M.career"), f"{ad}: 38. maç açılmadı")
                    pg.evaluate("M.T[0].score=3;M.T[1].score=0;endMatch(false)"); pg.wait_for_timeout(150)
                    o = pg.evaluate("""() => { const b=document.querySelector('#app [data-act=tamAl]'), r=b&&b.getBoundingClientRect(), k=b&&b.closest('.card'); return {ekran:UI.screen, var:!!b, puan:!!document.querySelector('#puanKutu'),
                      metin:k?k.innerText:'', tasma:document.documentElement.scrollWidth>innerWidth+1, sigar:!!r&&r.left>=0&&r.right<=innerWidth&&r.height>=40, mac:S.mac38} }""")
                    bak(o["ekran"] == "result" and o["var"] and not o["puan"] and not o["tasma"] and o["sigar"] and o["mac"] == 38, f"{ad}: maç sonu kartı {o}")
                    bak(("38 lig maçı ücretsizdi" if dil == "tr" else "all 38 free league matches") in o["metin"], f"{ad}: kart metni {o['metin'][:120]!r}")
                    if dil == "en": bak(not re.search(r"[ığşçöüİĞŞ]", o["metin"]), f"{ad}: çevrilmemiş {o['metin']!r}")
                    if yol2 == "al":
                        for ek in ("settings", "howto", "career-new"):
                            t = pg.evaluate("async e=>{UI.screen=e;UI.howBack='home';render();await new Promise(r=>setTimeout(r,60));return [...document.querySelectorAll('#app .card')].filter(k=>/TAM SÜRÜM|FULL VERSION/.test(k.innerText)).map(k=>k.innerText).join()}", ek)
                            bak("38" in t and (dil == "tr" or not re.search(r"[ığşçöüİĞŞ]", t)) and not pg.evaluate("document.documentElement.scrollWidth>innerWidth+1"), f"{ad} {ek}: {t!r}")
                        pg.evaluate("UI.screen='career';render()")
                        pg.locator("#app [data-act=tamAl]").scroll_into_view_if_needed()
                        k = pg.locator("#app [data-act=tamAl]").bounding_box(); pg.evaluate("UI.screen='home';render();UI.screen='career';render()")
                        pg.locator("#app [data-act=tamAl]").scroll_into_view_if_needed(); k = pg.locator("#app [data-act=tamAl]").bounding_box()
                        x, y = k["x"] + k["width"] / 2, k["y"] + k["height"] / 2
                        for _ in range(4): pg.touchscreen.tap(x, y); pg.wait_for_timeout(120)
                        bak(pg.evaluate("__iste.length") == 0, f"{ad}: kart yeni çıkmışken hızlı dokunuş satın almayı başlattı")
                        pg.wait_for_timeout(800)
                    else: pg.wait_for_timeout(800)
                    pg.locator(f"#app [data-act={'tamAl' if yol2 == 'al' else 'tamGeri'}]").tap(); pg.wait_for_timeout(500)
                    bak(pg.evaluate("__iste.join()") == yol2 and not pg.evaluate("!!document.querySelector('#app [data-act=tamAl]')"), f"{ad} {yol2}: kilit hemen kalkmadı")
                    bak(pg.evaluate(OYNA) and pg.evaluate("S.mac38") == 39 and pg.evaluate("S.car.week") == 6, f"{ad} {yol2}: 39. maç oynanmadı"); bag.close()
        bag, pg = ac(tam=True); eski(pg, "tr", 1, 1); n = kac(pg, 90); bak(n == 90, f"sahibi {n} maçta durdu")
        bak(pg.evaluate("['home','career','career-new','howto','kupa'].every(e=>{UI.screen=e;render();return !document.querySelector('#app [data-act=tamAl]')})"), "sahibine Tam Sürüm kartı çıkıyor"); bag.close()
        # sessiz geri yükleme (açılışta arka planda): kart kendiliğinden kalkar
        bag, pg = ac(); eski(pg, "tr", 2, 5); pg.evaluate("S.sinir38=38;UI.screen='career';render()"); bak(pg.evaluate("!!document.querySelector('[data-act=tamAl]')"), "kilit kartı yok (sessiz)")
        pg.evaluate("KMTam.tamAc('geri-yukle')"); pg.wait_for_timeout(1400); bak(pg.evaluate("!document.querySelector('[data-act=tamAl]')"), "arka planda geri yüklenince kart kalkmadı"); bag.close()

        # 4) çift dokunuş: silme ve üstüne yazma. Düğmenin yerine art arda dört hızlı dokunuş
        def cift(pg, sec):
            pg.locator(sec).scroll_into_view_if_needed(); pg.wait_for_timeout(800); k = pg.locator(sec).bounding_box(); x, y = k["x"] + k["width"] / 3, k["y"] + k["height"] / 2
            for _ in range(4): pg.touchscreen.tap(x, y); pg.wait_for_timeout(110)
        for boy in ((390, 844), (844, 390)):
            bag, pg = ac(boy=boy); eski(pg, "tr", 1, 9); pg.evaluate("persist();UI.screen='settings';render()"); cift(pg, "[data-act=veriSil]"); pg.wait_for_timeout(400)
            bak(pg.evaluate("!!localStorage.getItem('retrolig.v1') && !!S.car"), f"{boy}: çift dokunuş verileri sildi")
            pg.evaluate("UI.screen='career-new';UI.clg='tr';UI.cteam=LEAGUES.tr.t[3][0];render()"); cift(pg, "[data-act=cstart]")
            bak(pg.evaluate("S.car.week===9 && S.car.id===LEAGUES.tr.t[0][0]"), f"{boy}: çift dokunuş kariyeri sildi")
            pg.wait_for_timeout(800); pg.locator("[data-act=cstart]").tap(); bak(pg.evaluate("S.car.id===LEAGUES.tr.t[3][0] && S.mac38===8"), f"{boy}: onaylı yeni kariyer başlamadı")
            # simüle et → kilit kartı: aynı yere çift dokunuş satın alma başlatmaz
            pg.evaluate("S.mac38=37;S.car.week=4;UI.screen='career';render()"); cift(pg, "[data-act=csim]"); bak(pg.evaluate("S.mac38===38 && __iste.length===0"), f"{boy}: simüle et çift dokunuşu"); bag.close()
        # açılış sayfası: dil seçimine çift dokunuş
        bag, pg = ac(sayfa="/index.html"); pg.wait_for_timeout(800)
        pg.evaluate("document.querySelector('.dil').click();document.getElementById('tamAl').hidden=false;document.getElementById('tamAl').click()"); pg.wait_for_timeout(200)
        bak(pg.evaluate("__iste.length") == 0, "açılışta dil seçimine çift dokunuş satın almayı başlattı")
        pg.wait_for_timeout(800); pg.evaluate("document.getElementById('tamAl').click()"); pg.wait_for_timeout(200); bak(pg.evaluate("__iste.join()") == "al", "açılışta satın alma çalışmıyor"); bag.close()
        br.close()
    print(f"klasik-38 bakılan={bakilan} hata={len(hata)}")
    return 1 if hata or bakilan < 60 else 0


if __name__ == "__main__":
    try: kod = main()
    except Exception as e: kod = 1; print(f"klasik-38 yarıda kaldı: {str(e).splitlines()[0]}  bakılan={bakilan} hata={len(hata) + 1}")
    sys.exit(kod)
