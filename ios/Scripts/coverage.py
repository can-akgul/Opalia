#!/usr/bin/env python3
"""Kapsam raporunu tabloya döker; SwiftPM (llvm-cov) ve Xcode (xccov) çıktısını okur.

Çalıştırma: python3 coverage.py rapor.json [--minimum 95] [--only Klasör ...]
"""
import argparse, json, os, pathlib, sys

options = argparse.ArgumentParser()
options.add_argument("report")
options.add_argument("--minimum", type=float, default=0)
options.add_argument("--only", nargs="*", default=[])
options = options.parse_args()

report = json.loads(pathlib.Path(options.report).read_text())
if "data" in report:
    files = [(f["filename"], f["summary"]["lines"]["covered"], f["summary"]["lines"]["count"]) for f in report["data"][0]["files"] if "/Sources/" in f["filename"]]
else:
    files = [(f["path"], f["coveredLines"], f["executableLines"]) for t in report["targets"] if t["name"] == "Opalia.app" for f in t["files"]]
    # Ekran çizimleri ekran turunda denenir; burada yalnızca mantık sayılır.
    files = [f for f in files if set(options.only) & set(pathlib.Path(f[0]).parts) and not f[0].endswith(("View.swift", "Panel.swift", "Card.swift", "Strip.swift"))]
if not files: sys.exit("Rapor boş")

covered, count = sum(f[1] for f in files), sum(f[2] for f in files)
total = 100 * covered / count
lines = [f"### Coverage {total:.1f}%", "", "| File | Lines |", "|---|---:|"]
lines += [f"| {pathlib.Path(path).name} | {100 * hit / max(1, n):.0f}% of {n} |" for path, hit, n in sorted(files, key=lambda f: f[1] / max(1, f[2]))]
print("\n".join(lines))
if summary := os.environ.get("GITHUB_STEP_SUMMARY"):
    with open(summary, "a") as out: out.write("\n".join(lines) + "\n")
if total < options.minimum: sys.exit(f"Kapsam {total:.1f}%, en az {options.minimum:.0f}% olmalı")
