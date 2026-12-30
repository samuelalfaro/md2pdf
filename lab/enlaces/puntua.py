"""Extrae con poppler, MuPDF y PDFium y compara (espacios colapsados) con esperado.txt.
Uso: puntua.py a.pdf [b.pdf ...]"""
import sys, re, subprocess, warnings
warnings.filterwarnings("ignore")
import pymupdf, pypdfium2 as pdfium
VERBOSE = False
exp = open("esperado.txt", encoding="utf-8").read()
norm = lambda s: re.sub(r"\s+", " ", s).strip()
def poppler(p, raw): return subprocess.run(["pdftotext"] + (["-raw"] if raw else []) + [p, "-"], capture_output=True, text=True).stdout
def mupdf(p): return "\n".join(pg.get_text() for pg in pymupdf.open(p))
def pdfium_(p):
    d = pdfium.PdfDocument(p); return "\n".join(pg.get_textpage().get_text_range() for pg in d)
for p in sys.argv[1:]:
    print("=====", p)
    for nombre, t in (("poppler", poppler(p, False)), ("poppler-raw", poppler(p, True)), ("mupdf", mupdf(p)), ("pdfium", pdfium_(p))):
        n = norm(t)
        faltan = [l for l in exp.splitlines() if norm(l) not in n]
        # sin espacios: ¿llega el contenido aunque cambie el espaciado?
        sin = re.sub(r"\s+", "", t)
        espacios = [l for l in faltan if re.sub(r"\s+", "", l) in sin]
        print(f"--- {nombre}: {'OK' if not faltan else str(len(faltan)) + ' lineas difieren, ' + str(len(espacios)) + ' solo por espaciado'}")
        if len(sys.argv) > 0 and VERBOSE:
            for l in faltan: print("   esp:", norm(l)); print("   hay:", next((x for x in n.split(". ") if norm(l)[:20] in x), "")[:200])
