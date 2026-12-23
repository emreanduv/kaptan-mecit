# App Store sayfası (CI; CBM ve Kaptan Mecit): düzenlenebilir sürümün açıklama/anahtar kelime/tanıtım/yenilikler metinlerini,
# alt başlığı yazar; ekran görüntülerini (iPhone 6.9" + iPad 13") baştan yükler. İncelemeye GÖNDERMEZ.
import jwt, time, json, os, hashlib, urllib.request, urllib.error
KID=os.environ['ASC_KEY_ID']; ISS=os.environ['ASC_ISSUER_ID']; BUNDLE=os.environ.get('BUNDLE','com.championchess.manager')
EKRAN=os.environ.get('EKRAN','1')=='1'
KEY=open(os.path.expanduser(f'~/private_keys/AuthKey_{KID}.p8')).read()
log=[]; out={'adimlar':[]}
def ok(s): out['adimlar'].append(s); print(s)
def tok(): return jwt.encode({'iss':ISS,'exp':int(time.time())+900,'aud':'appstoreconnect-v1'},KEY,algorithm='ES256',headers={'kid':KID})
def api(m,p,b=None):
    r=urllib.request.Request('https://api.appstoreconnect.apple.com/'+p,method=m,data=json.dumps(b).encode() if b is not None else None,headers={'Authorization':'Bearer '+tok(),'Content-Type':'application/json'})
    try:
        with urllib.request.urlopen(r) as f: t=f.read(); return json.loads(t) if t else {}
    except urllib.error.HTTPError as e: log.append(f'{m} {p} -> {e.code} {e.read().decode()[:700]}'); return None
KM=BUNDLE=='com.anduv.kaptanmecit'
M=json.load(open('store/km/metin.json' if KM else 'store/champion/metin.json'))
def dil(loc): return M['tr'] if loc.startswith('tr') else M['en']
APP=api('GET',f'v1/apps?filter[bundleId]={BUNDLE}')['data'][0]; AID=APP['id']; AD=APP['attributes']['name']
vs=api('GET',f'v1/apps/{AID}/appStoreVersions?filter[platform]=IOS&limit=10')['data']
v=next((x for x in vs if x['attributes']['appStoreState'] in ('PREPARE_FOR_SUBMISSION','DEVELOPER_REJECTED','REJECTED','METADATA_REJECTED')),None)
if not v: raise SystemExit('düzenlenebilir sürüm yok (önce asc-surum)')
VID=v['id']; out['surum']=[v['attributes']['versionString'],v['attributes']['appStoreState']]
api('PATCH',f'v1/appStoreVersions/{VID}',{'data':{'type':'appStoreVersions','id':VID,'attributes':{'copyright':'2026 Mr. Anduv!'}}})
locs=api('GET',f'v1/appStoreVersions/{VID}/appStoreVersionLocalizations')['data']
infos=api('GET',f'v1/apps/{AID}/appInfos')['data']
info=next((i for i in infos if i['attributes'].get('appStoreState') not in ('READY_FOR_SALE',) and i['attributes'].get('state') not in ('READY_FOR_DISTRIBUTION',)),None)
if not any(l['attributes']['locale'].startswith('en') for l in locs):   # İngilizce sayfa yoksa aç
    if info and not any(l['attributes']['locale'].startswith('en') for l in api('GET',f'v1/appInfos/{info["id"]}/appInfoLocalizations')['data']):
        api('POST','v1/appInfoLocalizations',{'data':{'type':'appInfoLocalizations','attributes':{'locale':'en-US','name':AD,'subtitle':M['en']['subtitle']},'relationships':{'appInfo':{'data':{'type':'appInfos','id':info['id']}}}}})
    r=api('POST','v1/appStoreVersionLocalizations',{'data':{'type':'appStoreVersionLocalizations','attributes':{'locale':'en-US','description':M['en']['description'],'keywords':M['en']['keywords']},'relationships':{'appStoreVersion':{'data':{'type':'appStoreVersions','id':VID}}}}})
    if r: locs.append(r['data']); ok('en-US sayfası açıldı')
TRL=next((l for l in locs if l['attributes']['locale'].startswith('tr')),None)
for l in locs:
    d=dil(l['attributes']['locale'])
    a={k:d[k] for k in ('description','keywords','promotionalText','whatsNew')}
    if TRL and l is not TRL:
        for k in ('supportUrl','marketingUrl'):
            if TRL['attributes'].get(k) and not l['attributes'].get(k): a[k]=TRL['attributes'][k]
    r=api('PATCH',f'v1/appStoreVersionLocalizations/{l["id"]}',{'data':{'type':'appStoreVersionLocalizations','id':l['id'],'attributes':a}})
    if r is None:   # ilk sürümde whatsNew yazılamaz
        a.pop('whatsNew'); r=api('PATCH',f'v1/appStoreVersionLocalizations/{l["id"]}',{'data':{'type':'appStoreVersionLocalizations','id':l['id'],'attributes':a}})
    if r is not None: ok('metin '+l['attributes']['locale'])
# alt başlık
if info:
    ils=api('GET',f'v1/appInfos/{info["id"]}/appInfoLocalizations')['data']
    gz=next((l['attributes'].get('privacyPolicyUrl') for l in ils if l['attributes'].get('privacyPolicyUrl')),None); out['gizlilik']=gz
    for l in ils:
        out.setdefault('ad',{})[l['attributes']['locale']]=l['attributes'].get('name')
        at={'subtitle':dil(l['attributes']['locale'])['subtitle']}
        if dil(l['attributes']['locale']).get('name'): at['name']=dil(l['attributes']['locale'])['name']   # mağaza adı da metin.json'dan (tek isim)
        if gz and not l['attributes'].get('privacyPolicyUrl'): at['privacyPolicyUrl']=gz
        r=api('PATCH',f'v1/appInfoLocalizations/{l["id"]}',{'data':{'type':'appInfoLocalizations','id':l['id'],'attributes':at}})
        if r is not None: ok('alt başlık '+l['attributes']['locale'])
def yukle(SID,files):
    n=0
    for f in files:
        b=open(f,'rb').read()
        r=api('POST','v1/appScreenshots',{'data':{'type':'appScreenshots','attributes':{'fileName':os.path.basename(f),'fileSize':len(b)},'relationships':{'appScreenshotSet':{'data':{'type':'appScreenshotSets','id':SID}}}}})
        if not r: continue
        sid=r['data']['id']
        for op in r['data']['attributes']['uploadOperations']:
            q=urllib.request.Request(op['url'],method=op['method'],data=b[op['offset']:op['offset']+op['length']],headers={h['name']:h['value'] for h in op['requestHeaders']})
            urllib.request.urlopen(q).read()
        if api('PATCH',f'v1/appScreenshots/{sid}',{'data':{'type':'appScreenshots','id':sid,'attributes':{'uploaded':True,'sourceFileChecksum':hashlib.md5(b).hexdigest()}}}) is not None: n+=1
    return n
if EKRAN:
    HEDEF={'APP_IPHONE_67':'iphone','APP_IPAD_PRO_3GEN_129':'ipad'}
    for l in locs:
        sets=api('GET',f'v1/appStoreVersionLocalizations/{l["id"]}/appScreenshotSets?limit=50')['data']
        for s in sets:   # eski (3.x) görselleri temizle; küçük boyutlar 6.9"/13" görsellerinden ölçeklenir
            for sc in api('GET',f'v1/appScreenshotSets/{s["id"]}/appScreenshots?limit=50')['data']: api('DELETE',f'v1/appScreenshots/{sc["id"]}')
            if s['attributes']['screenshotDisplayType'] not in HEDEF: api('DELETE',f'v1/appScreenshotSets/{s["id"]}')
        var={s['attributes']['screenshotDisplayType']:s['id'] for s in sets}
        for disp,on in HEDEF.items():
            SID=var.get(disp)
            if not SID:
                r=api('POST','v1/appScreenshotSets',{'data':{'type':'appScreenshotSets','attributes':{'screenshotDisplayType':disp},'relationships':{'appStoreVersionLocalization':{'data':{'type':'appStoreVersionLocalizations','id':l['id']}}}}})
                if not r: continue
                SID=r['data']['id']
            import glob
            dl='tr' if l['attributes']['locale'].startswith('tr') else 'en'
            if KM: n=yukle(SID,sorted(glob.glob(f"store/km/ekran/{on}-{dl}-*.jpg")))
            else: n=yukle(SID,sorted(glob.glob(f"store/champion/ekran/{on}-{dl}-*.png")))   # açıklamalı set (P19), dile göre
            ok(f'{l["attributes"]["locale"]} {on}: {n} görsel')
        time.sleep(1)
    # işlenme durumu
    time.sleep(20); dur={}
    for l in locs:
        for s in api('GET',f'v1/appStoreVersionLocalizations/{l["id"]}/appScreenshotSets?limit=50')['data']:
            for sc in api('GET',f'v1/appScreenshotSets/{s["id"]}/appScreenshots?limit=50')['data']:
                st=(sc['attributes'].get('assetDeliveryState') or {}).get('state'); dur[st]=dur.get(st,0)+1
    out['gorsel_durum']=dur
# inceleme notu (App Review Information → Notes) ve fiyat (ücretsiz)
if M.get('inceleme_notu'):
    rd=api('GET',f'v1/appStoreVersions/{VID}/appStoreReviewDetail')
    at={'notes':M['inceleme_notu'],'demoAccountRequired':False}
    if rd and rd.get('data'): r=api('PATCH',f"v1/appStoreReviewDetails/{rd['data']['id']}",{'data':{'type':'appStoreReviewDetails','id':rd['data']['id'],'attributes':at}})
    else: r=api('POST','v1/appStoreReviewDetails',{'data':{'type':'appStoreReviewDetails','attributes':dict(at,contactFirstName='Emre',contactLastName='Anduv',contactEmail='emreanduvart@gmail.com'),'relationships':{'appStoreVersion':{'data':{'type':'appStoreVersions','id':VID}}}}})
    if r is not None: ok('inceleme notu')
    cur=api('GET',f'v1/appStoreReviewDetails/{rd["data"]["id"]}') if rd and rd.get('data') else None
    if cur: out['inceleme_iletisim']={k:bool(cur['data']['attributes'].get(k)) for k in ('contactFirstName','contactLastName','contactPhone','contactEmail')}
ps=api('GET',f'v1/appPriceSchedules/{AID}/manualPrices?include=appPricePoint&limit=5')
if ps: out['fiyat']=[x['attributes'].get('customerPrice') for x in ps.get('included',[]) if x['type']=='appPricePoints']
out['urller']={l['attributes']['locale']:[l['attributes'].get('supportUrl')] for l in api('GET',f'v1/appStoreVersions/{VID}/appStoreVersionLocalizations')['data']}
out['hatalar']=log
json.dump(out,open('durum.json','w'),ensure_ascii=False,indent=1); print(json.dumps(out,ensure_ascii=False))
