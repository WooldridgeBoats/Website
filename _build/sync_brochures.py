#!/usr/bin/env python3
"""Sync the DIGITAL brochures from OneDrive SALES TOOLS/BROCHURES onto the site.
Run:  python3 _build/sync_brochures.py        (re-run any time a brochure is updated)
 - copies each page's -BROCHURE-DIGITAL.pdf to assets/docs/<NAME>_Brochure-<hash>.pdf (hash in the name so Cloudflare never serves a stale copy)
 - puts/refreshes the "Brochure" pill on that page (the site's own PDF viewer in assets/modelpage.js opens any .pdf link in the lightbox)
 - removes superseded brochure PDFs from assets/docs/
Print versions are never used. Pages not listed in MAP get no pill."""
import hashlib, os, re, glob, shutil, sys
SRC = os.path.expanduser("~/Library/CloudStorage/OneDrive-WooldridgeBoatsInc/Wooldridge Boats Inc_ - SALES TOOLS/BROCHURES")
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# page folder (under models/ unless it has a slash) -> brochure base name in BROCHURES/
MAP = {
 "alaskan":"ALASKAN OB","alaskan-lt":"ALASKAN LT OB","alaskanxl":"ALASKAN XL OB","alaskan-xl-inboard":"ALASKAN XL IB",
 "xlt":"ALASKAN XLT OB","landing-craft":"LANDING CRAFT OB","rogue":"ROGUE HDPE OB","scout":"SCOUT IB","scout-widebody":"SCOUT WIDEBODY",
 "skagit":"SKAGIT OB","skagit-inboard":"SKAGIT IB","skagit-x":"SKAGIT-X IB","sport":"SPORT OB","sportinboard":"SPORT IB",
 "sportoffshore":"SPORT OFFSHORE","sportster":"SPORTSTER OB","super-sport-offshore":"SUPER SPORT OFFSHORE",
 "super-sport-offshore-angler":"SUPER SPORT OFFSHORE ANGLER","supersportdrifter":"SUPER SPORT DRIFTER OB",
 "supersportdrifterinboard":"SUPER SPORT DRIFTER IB","agency-work-boats":"AGENCY",
}
DOCS = os.path.join(ROOT, "assets", "docs")
# any existing brochure pill (new data-brochure one, or the old PDF "Brochure" pill)
OLD = re.compile(r'<a class="plate ghost"[^>]*(?:_Brochure-[0-9a-f]{8}\.pdf|Brochure_20\d\d\.pdf)[^>]*>.*?</a>\s*', re.S)
for page, name in MAP.items():
    pdf = os.path.join(SRC, name + "-BROCHURE-DIGITAL.pdf")
    if not os.path.exists(pdf): print("MISSING", pdf); continue
    h = hashlib.sha1(open(pdf, "rb").read()).hexdigest()[:8]
    base = name.replace(" ", "-")
    out = "%s_Brochure-%s.pdf" % (base, h)
    for old in glob.glob(os.path.join(DOCS, base + "_Brochure-*.pdf")):
        if os.path.basename(old) != out: os.remove(old)
    if not os.path.exists(os.path.join(DOCS, out)): shutil.copy2(pdf, os.path.join(DOCS, out))
    f = os.path.join(ROOT, page if "/" in page or page.endswith("boats") else "models/" + page, "index.html")
    s = open(f, encoding="utf-8").read()
    pill = '<a class="plate ghost" href="/assets/docs/%s" target="_blank" rel="noopener"><span class="k">PDF</span>Brochure</a>' % out
    m = OLD.search(s)
    if m:
        s = s[:m.start()] + pill + "\n    " + s[m.end():] if m.group(0).endswith(("\n", " ")) else s[:m.start()] + pill + s[m.end():]
    else:
        ps = re.search(r'<a class="plate ghost" href="/pricesheets/[^"]*"[^>]*>.*?</a>', s, re.S)
        if ps: s = s[:ps.end()] + "\n    " + pill + s[ps.end():]
        else:
            q = re.search(r'<a class="plate(?: ghost)?" href="(?:/request-a-quote/|\.\./contact/)"', s)
            if not q: print("NO SPOT", page); continue
            s = s[:q.start()] + pill + s[q.start():]
    open(f, "w", encoding="utf-8").write(s)
    print("ok", page, "->", out)
# Canyon + Deepwater: no new brochure, old 2024 pills removed (Tyler 2026-12-10)
for page in ("canyon", "deepwater"):
    f = os.path.join(ROOT, "models", page, "index.html"); s = open(f, encoding="utf-8").read()
    s2 = re.sub(r'<a class="plate ghost" href="/assets/docs/[A-Z-]*_Brochure_2024\.pdf"[^>]*>.*?</a>', '', s, flags=re.S)
    if s2 != s: open(f, "w", encoding="utf-8").write(s2); print("removed old pill", page)
for old in glob.glob(os.path.join(DOCS, "*_Brochure_20*.pdf")):
    print("old PDF still in assets/docs (move to Trash):", old)
