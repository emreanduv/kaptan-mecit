#!/usr/bin/env python3
# App Store Connect'teki en büyük derleme numarasını bulur, bir fazlasını yazar (kümülatif beta köprüsü).
# Kullanım: BUNDLE=com.anduv.kaptanmecit python3 araclar/asc_sonraki_build.py   → ör. 62
# Anahtar: ~/private_keys/AuthKey_<ASC_KEY_ID>.p8 (iş akışında GitHub Secrets'tan yazılır; depoya girmez).
import jwt, time, json, os, urllib.request
KID = os.environ['ASC_KEY_ID']; ISS = os.environ['ASC_ISSUER_ID']; BUNDLE = os.environ['BUNDLE']
KEY = open(os.path.expanduser(f'~/private_keys/AuthKey_{KID}.p8')).read()
TOK = jwt.encode({'iss': ISS, 'exp': int(time.time()) + 600, 'aud': 'appstoreconnect-v1'}, KEY, algorithm='ES256', headers={'kid': KID})
def api(p):
    r = urllib.request.Request('https://api.appstoreconnect.apple.com/v1/' + p, headers={'Authorization': 'Bearer ' + TOK})
    with urllib.request.urlopen(r) as f: return json.load(f)
aid = api(f'apps?filter[bundleId]={BUNDLE}')['data'][0]['id']
en = 0
url = f'builds?filter[app]={aid}&limit=200&fields[builds]=version'
while url:
    d = api(url)
    for b in d['data']:
        v = b['attributes'].get('version') or '0'
        if v.isdigit(): en = max(en, int(v))
    nxt = d.get('links', {}).get('next')
    url = nxt.split('/v1/', 1)[1] if nxt else None
print(en + 1)
