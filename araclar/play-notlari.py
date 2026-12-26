#!/usr/bin/env python3
"""Google Play sürüm notunu mağaza metninden (whatsNew) çıkarır.

Kullanım: play-notlari.py <metin.json> <sürüm> <çıktı klasörü>
whatsNew metni "1.8.5: … 1.8.4: …" düzenindedir. Yalnız derlenen sürümün notu yazılır (tam sürüm, yoksa ana sürüm:
4.29.12 için "4.29:"). O sürümün notu yoksa eski not gönderilmez: uyarı yazılır, sürüm notsuz gider.
Çıktı: <klasör>/tr.txt ve en-US.txt (ortak play-yukle.py bunları okur; en çok 500 karakter).
"""
import json, pathlib, re, sys

BASLIK = re.compile(r"(?:^|(?<=\s))(\d+\.\d+(?:\.\d+)?):\s+")


def bol(metin):
    p = BASLIK.split(metin)
    return {p[i]: p[i + 1].strip() for i in range(1, len(p) - 1, 2)}


def kisalt(m, n=500):
    if len(m) <= n:
        return m
    k = m[:n]
    s = max(k.rfind(". "), k.rfind("! "), k.rfind("? "))
    return k[: s + 1] if s > 100 else k[: n - 1].rsplit(" ", 1)[0] + "…"


def sec(metin, surum):
    n = bol(metin)
    return n.get(surum) or n.get(".".join(surum.split(".")[:2]))


def main():
    kaynak, surum, hedef = json.load(open(sys.argv[1], encoding="utf-8")), sys.argv[2], pathlib.Path(sys.argv[3])
    hedef.mkdir(parents=True, exist_ok=True)
    for dil, ad in (("tr", "tr.txt"), ("en", "en-US.txt")):
        m = sec(kaynak.get(dil, {}).get("whatsNew", ""), surum)
        if not m:
            print(f"::warning::{sys.argv[1]} içinde {surum} için {dil} sürüm notu yok; notsuz gidecek.")
            continue
        (hedef / ad).write_text(kisalt(m), encoding="utf-8")
        print(f"{dil}: {kisalt(m)}")


if __name__ == "__main__":
    main()
