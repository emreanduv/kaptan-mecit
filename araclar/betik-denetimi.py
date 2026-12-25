#!/usr/bin/env python3
"""G94: yayın öncesi betik söz dizimi denetimi.
HTML'deki satır içi her <script> (src'siz; JSON/şablon türleri hariç) ve verilen klasördeki *.js dosyaları `node --check` ile denetlenir.
type="module" olanlar .mjs olarak denetlenir. Hata varsa ilk satırları yazar ve 1 ile çıkar.
Kullanım: betik-denetimi.py <index.html> [js klasörü ...]"""
import os, re, subprocess, sys, tempfile

ATLA = re.compile(r'type\s*=\s*["\']?(application/(ld\+)?json|text/(template|plain|x-[\w-]+)|importmap)', re.I)

def denetle(yol, ad):
    r = subprocess.run(['node', '--check', yol], capture_output=True, text=True)
    if r.returncode:
        print(f'::error::Söz dizimi hatası: {ad}')
        print('\n'.join((r.stderr or r.stdout).strip().splitlines()[:8]))
        return False
    return True

def main(a):
    if not a: print(__doc__); return 2
    html, klasorler, hata, say = a[0], a[1:], 0, 0
    s = open(html, encoding='utf-8').read()
    with tempfile.TemporaryDirectory() as td:
        for i, m in enumerate(re.finditer(r'<script\b([^>]*)>(.*?)</script\s*>', s, re.S | re.I)):
            nit, govde = m.group(1), m.group(2)
            if re.search(r'\bsrc\s*=', nit, re.I) or ATLA.search(nit) or not govde.strip(): continue
            mod = re.search(r'type\s*=\s*["\']?module', nit, re.I)
            satir = s.count('\n', 0, m.start()) + 1
            p = os.path.join(td, f'satirici-{i}.{"mjs" if mod else "js"}')
            open(p, 'w', encoding='utf-8').write(govde)
            say += 1
            if not denetle(p, f'{html} satır {satir} (satır içi betik {i + 1}{", modül" if mod else ""})'): hata += 1
    for k in klasorler:
        if not os.path.isdir(k): continue
        for kok, dizinler, dosyalar in os.walk(k):
            dizinler[:] = [d for d in dizinler if d != 'node_modules']
            for f in sorted(dosyalar):
                if f.endswith(('.js', '.mjs')):
                    say += 1
                    if not denetle(os.path.join(kok, f), os.path.join(kok, f)): hata += 1
    print(f'{"✓" if not hata else "✗"} betik söz dizimi: {say} betik, {hata} hata (G94)')
    return 1 if hata else 0

if __name__ == '__main__': sys.exit(main(sys.argv[1:]))
