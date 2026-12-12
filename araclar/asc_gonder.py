# App Store sürümünü incelemeye gönderir (CI). YALNIZ Emre "gönder" dedikten sonra elle tetiklenir (asc-gonder.yml).
# Sırası: sürümü bul (asc_surum.py önce açmış ve "Yenilikler"i yazmış olur) → o sürümün işlenmiş (VALID) en son derlemesini bağla
# → şifreleme beyanı (yalnız standart HTTPS: muaf) → inceleme gönderimi aç, sürümü ve Tam Sürüm uygulama içi ürününü ekle → gönder.
import jwt, time, json, os, urllib.request, urllib.error
BNO=os.environ.get('BUILD_NO','').strip();KID=os.environ['ASC_KEY_ID']; ISS=os.environ['ASC_ISSUER_ID']; BUNDLE=os.environ['BUNDLE']; VER=os.environ['VERSION']
KEY=open(os.path.expanduser(f'~/private_keys/AuthKey_{KID}.p8')).read()
def tok(): return jwt.encode({'iss':ISS,'exp':int(time.time())+900,'aud':'appstoreconnect-v1'},KEY,algorithm='ES256',headers={'kid':KID})
def api(m,p,b=None,izin=()):
    r=urllib.request.Request('https://api.appstoreconnect.apple.com/'+p,method=m,data=json.dumps(b).encode() if b is not None else None,headers={'Authorization':'Bearer '+tok(),'Content-Type':'application/json'})
    try:
        with urllib.request.urlopen(r) as f: t=f.read(); print('✓',m,p); return json.loads(t) if t else {}
    except urllib.error.HTTPError as e:
        t=e.read().decode(); print('✗',m,p,e.code,t[:700])
        if any(k in t.lower() for k in izin): return {}
        return None
app=api('GET',f'v1/apps?filter[bundleId]={BUNDLE}')['data'][0]; AID=app['id']; print('uygulama',app['attributes']['name'])
vs=api('GET',f'v1/apps/{AID}/appStoreVersions?filter[platform]=IOS&filter[versionString]={VER}')['data']
if not vs: raise SystemExit('Sürüm yok: '+VER)
v=vs[0]; vid=v['id']; st=v['attributes']['appStoreState']; print('sürüm',VER,st)
if st in ('WAITING_FOR_REVIEW','IN_REVIEW','PENDING_DEVELOPER_RELEASE','READY_FOR_SALE'): print('Zaten gönderilmiş:',st); raise SystemExit(0)
b=None
for i in range(40):
    r=api('GET',f'v1/builds?filter[app]={AID}&filter[preReleaseVersion.version]={VER}&sort=-uploadedDate&limit=5')
    bs=[x for x in (r or {}).get('data',[]) if x['attributes']['processingState']=='VALID' and (not BNO or x['attributes']['version']==BNO)]
    if bs: b=bs[0]; break
    time.sleep(30)
if not b: raise SystemExit('İşlenmiş derleme yok: '+VER)
print('derleme',b['attributes']['version'])
api('PATCH',f'v1/builds/{b["id"]}',{'data':{'type':'builds','id':b['id'],'attributes':{'usesNonExemptEncryption':False}}},izin=('already',))
if api('PATCH',f'v1/appStoreVersions/{vid}/relationships/build',{'data':{'type':'builds','id':b['id']}}) is None: raise SystemExit(1)
subs=api('GET',f'v1/reviewSubmissions?filter[app]={AID}&filter[platform]=IOS&filter[state]=READY_FOR_REVIEW')['data']
if subs: sid=subs[0]['id']
else:
    r=api('POST','v1/reviewSubmissions',{'data':{'type':'reviewSubmissions','attributes':{'platform':'IOS'},'relationships':{'app':{'data':{'type':'apps','id':AID}}}}})
    if not r: raise SystemExit(1)
    sid=r['data']['id']
if api('POST','v1/reviewSubmissionItems',{'data':{'type':'reviewSubmissionItems','relationships':{'reviewSubmission':{'data':{'type':'reviewSubmissions','id':sid}},'appStoreVersion':{'data':{'type':'appStoreVersions','id':vid}}}}},izin=('already',)) is None: raise SystemExit(1)
for x in (api('GET',f'v1/apps/{AID}/inAppPurchasesV2?limit=50') or {}).get('data',[]):
    s2=x['attributes'].get('state'); print('ürün',x['attributes']['productId'],s2)
    if s2 in ('READY_TO_SUBMIT','DEVELOPER_ACTION_NEEDED','REJECTED'):
        api('POST','v1/inAppPurchaseSubmissions',{'data':{'type':'inAppPurchaseSubmissions','relationships':{'inAppPurchaseV2':{'data':{'type':'inAppPurchases','id':x['id']}}}}},izin=('already',))
if api('PATCH',f'v1/reviewSubmissions/{sid}',{'data':{'type':'reviewSubmissions','id':sid,'attributes':{'submitted':True}}}) is None: raise SystemExit(1)
time.sleep(10)
print('durum:',api('GET',f'v1/appStoreVersions/{vid}')['data']['attributes']['appStoreState'])
