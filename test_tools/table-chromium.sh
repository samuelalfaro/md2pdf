#!/usr/bin/env bash
# Ejecutar desde la raíz con las fuentes de md2pdf y Chromium instalados.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export MD_CHROMIUM_CSS_SOURCE="$PWD/md2pdf-chromium.css"
export MD_QPDF=0 MD_COLOR_EMOJI=0 DEBUG=0 SPINNER=0
./md2pdf_v3.sh tests/Tablas.md "$tmp/tables.pdf"
MD_TABLE_MAX_FRACTION=0.65 MD_TABLE_ODD_FILL=0.94 MD_TABLE_EVEN_FILL='1 1 1' \
  MD_TABLE_HEADER_FILL='0.9 0.94 0.97' ./md2pdf_v3.sh tests/enlaces_stress.md "$tmp/links.pdf"
pdftotext -layout "$tmp/tables.pdf" "$tmp/tables.txt"
pdfinfo -url "$tmp/links.pdf" > "$tmp/links.txt"
python3 - "$tmp" <<'PY'
from pathlib import Path
import re,sys
p=Path(sys.argv[1])
t=(p/"tables.txt").read_text()
assert len(re.findall(r"Fecha +Concepto +Importe",t))>=2, "falta cabecera repetida"
for i in range(1,37):
    assert len(re.findall(r"^\s*%02d\s+Entrada"%i,t,re.M))==1, i
assert "Una tabla breve con leyenda." in t
links=(p/"links.txt").read_text()
for url in ("tabla","tabla-unicode","tabla-larga"):
    assert re.search(r"https://example.org/"+url+r"\s*$",links,re.M),url
PY
pdftoppm -f 1 -l 1 -r 144 "$tmp/tables.pdf" "$tmp/table"
python3 - "$tmp" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1])
with next(p.glob("table-*.ppm")).open("rb") as f:
    assert f.readline().strip()==b"P6"
    w,h=map(int,f.readline().split())
    assert f.readline().strip()==b"255"
    raw=f.read()
assert len(raw)==w*h*3
# Una banda sólida de la cebra, sin rasterizar texto ni cambiar la selección.
assert max(raw[y*w*3:(y+1)*w*3].count(bytes([246,246,246])) for y in range(h))>w*0.4
print("OK: tabla compacta, tabla multipágina, cebra y enlaces nativos")
PY
