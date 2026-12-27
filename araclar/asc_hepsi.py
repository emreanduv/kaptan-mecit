# Hesaptaki bütün uygulamaların App Store durumu (yalnız okur): sürümler + son derlemeler. G135 mağaza durumu tablosu için.
import jwt, time, json, os, urllib.request, urllib.error
KID=os.environ['ASC_KEY_ID']; ISS=os.environ['ASC_ISSUER_ID']
if os.environ.get('KIP','durum')!='durum': raise SystemExit('::error::bütün uygulamalar yalnız okunur; bagla ve iptal için paket kimliğini yaz')
KEY=open(os.path.expanduser(f'~/private_keys/AuthKey_{KID}.p8')).read()
def tok(): return jwt.encode({'iss':ISS,'exp':int(time.time())+900,'aud':'appstoreconnect-v1'},KEY,algorithm='ES256',headers={'kid':KID})
hata=[]
def api(p):
    r=urllib.request.Request('https://api.appstoreconnect.apple.com/'+p,headers={'Authorization':'Bearer '+tok()})
    try:
        with urllib.request.urlopen(r) as f: return json.loads(f.read())
    except urllib.error.HTTPError as e: hata.append(f'{p.split("?")[0]} -> {e.code}'); return {'hata':e.code,'data':[]}
out=[]
for a in api('v1/apps?limit=200')['data']:
    AID=a['id']; o={'ad':a['attributes']['name'],'bundle':a['attributes']['bundleId'],'id':AID}
    vs=api(f'v1/apps/{AID}/appStoreVersions?limit=4&include=build')
    bld={x['id']:x['attributes'].get('version') for x in vs.get('included',[]) if x['type']=='builds'}
    o['surumler']=[[v['attributes']['versionString'],v['attributes']['appStoreState'],v['attributes'].get('platform'),bld.get((v.get('relationships',{}).get('build',{}).get('data') or {}).get('id'))] for v in vs['data']]
    bs=api(f'v1/builds?filter[app]={AID}&sort=-uploadedDate&limit=2&include=preReleaseVersion')
    pre={x['id']:x['attributes'].get('version') for x in bs.get('included',[]) if x['type']=='preReleaseVersions'}
    o['derlemeler']=[[pre.get((((b.get('relationships') or {}).get('preReleaseVersion') or {}).get('data') or {}).get('id')),b['attributes']['version'],b['attributes']['processingState'],b['attributes']['uploadedDate'][:10]] for b in bs['data']]
    out.append(o)
json.dump(out,open('durum.json','w'),ensure_ascii=False,indent=1)
for o in out: print('ASC|'+json.dumps(o,ensure_ascii=False))
if hata: raise SystemExit(f'::error::{len(hata)} istek okunamadı, tablo eksik: '+hata[0])
