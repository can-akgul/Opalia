#!/usr/bin/env python3
"""Arayüz metinlerinin çeviri kataloğunu yazar ve İngilizcesi eksik metin kalmadığını denetler.

Çalıştırma: python3 ios/Scripts/strings.py
"""
import json, pathlib, re, sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
EN = json.loads((pathlib.Path(__file__).parent / "english.json").read_text())

# Çevrilmeyen ya da yalnızca sayı ve ad birleştiren metinler
SKIP = re.compile(r'^(-(demo|hosts)\w*|[a-z0-9.\-]+|(bottle|potion|day)-%@|(days|photos)/%@\.\w+|%@://%@|Opalia|[%@lld\s–.·"]*|27 Aralık|Neşe %45|Gölgelendirici.*|Metal kullan.*)$')
INTS = ("count", "Count", "Streak", "streak", "Left", "maxColors", "capacity", "?? 0", ".day)")

def key(literal):
    out, i = "", 0
    while i < len(literal):
        if literal.startswith("\\(", i):
            depth, j = 1, i + 2
            while depth: depth += {"(": 1, ")": -1}.get(literal[j], 0); j += 1
            inner = literal[i + 2:j - 1]
            out += "%lld" if inner.endswith(tuple(s.rstrip(")") for s in INTS)) else "%@"
            i = j
        else:
            out += literal[i]; i += 1
    return out

def literals(text):
    text = re.sub(r"^\s*//.*$|\s//[ /].*$", "", text, flags=re.M)
    i = 0
    while (i := text.find('"', i)) >= 0:
        j, depth = i + 1, 0
        while depth or text[j] != '"':
            if text.startswith("\\(", j): depth += 1; j += 2; continue
            if depth: depth += {"(": 1, ")": -1}.get(text[j], 0)
            elif text[j] == "\\": j += 1
            j += 1
        yield text[i + 1:j]
        i = j + 1

used = set()
for file in (file for folder in ("Opalia", "OpaliaWidgets", "Shared") for file in (ROOT / folder).rglob("*.swift")):
    if "Rendering" in file.parts: continue
    used |= {key(l) for l in literals(file.read_text())}
# İki bilgi satırındaki gibi birden çok değer taşıyan metinler sıra numarasıyla çevrilir.
used = {k for k in used if re.search(r"[A-Za-zÇĞİÖŞÜçğıöşü]{2}", re.sub(r"%(@|lld)", "", k)) and not SKIP.match(k)}
missing, stale = sorted(used - EN.keys()), sorted(EN.keys() - used)
for k in missing: print("eksik:", k)
for k in stale: print("kullanılmıyor:", k)

def unit(value): return {"stringUnit": {"state": "translated", "value": value}}
strings = {}
for k in sorted(EN):
    v = EN[k]
    en = {"variations": {"plural": {form: unit(text) for form, text in v.items()}}} if isinstance(v, dict) else unit(v)
    strings[k] = {"extractionState": "manual", "localizations": {"en": en, "tr": unit(k)}}
catalog = {"sourceLanguage": "tr", "strings": strings, "version": "1.0"}
(ROOT / "Shared/Localizable.xcstrings").write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n")
print(f"{len(strings)} metin yazıldı")
sys.exit(bool(missing))
