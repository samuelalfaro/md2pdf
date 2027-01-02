#!/usr/bin/env bash
# Fuentes reales, Python + fontTools, Pandoc 3.15 o compatible.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export DEBUG=0 MD_TMP_ROOT="$tmp" MD_CHROMIUM_CSS_SOURCE="$PWD/md2pdf-chromium.css"
export MD_COLOR_EMOJI=1
cat > "$tmp/prueba.md" <<'MD'
---
title: "Índice ☮️"
---
# Composición

Café, café, αβγ, Привет, ሰላም, 漢字, عربي, हिन्दी, 😀, ☮︎ ☮️, 🧑‍💻, 👩‍👩‍👧‍👦, 🇪🇸.

[Segundo capítulo](#segundo)

# Segundo {#segundo}

```java
// JAVA ↳ 😀
int n = 123;
```
MD
MD_EPUB_SUBSET=0 ./md2epub.sh "$tmp/prueba.md" "$tmp/full.epub"
cp "$tmp/full.epub" "$tmp/subset.epub"
"${PYTHON:-python3}" md2epub-subset.py "$tmp/subset.epub"
MD_EPUB_SUBSET=1 ./md2epub.sh "$tmp/prueba.md" "$tmp/pipeline.epub"
"${PYTHON:-python3}" - "$tmp" <<'PY'
import importlib.util
import io
from pathlib import Path
import sys
import zipfile
import xml.etree.ElementTree as ET
from fontTools.ttLib import TTFont
sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location("epub_subset", "md2epub-subset.py")
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
root = Path(sys.argv[1])
with zipfile.ZipFile(root/"full.epub") as full, zipfile.ZipFile(root/"subset.epub") as sub, zipfile.ZipFile(root/"pipeline.epub") as pipeline:
    assert full.namelist() == sub.namelist()
    assert sub.namelist()[0] == "mimetype"
    assert sub.getinfo("mimetype").compress_type == zipfile.ZIP_STORED
    chars = module.repertoire(full)
    assert {ord(c) for c in "é́漢α↳️\u200d😀"} <= chars
    for name in full.namelist():
        if not name.endswith(".ttf"):
            assert full.read(name) == sub.read(name), name
            continue
        a, b = [TTFont(io.BytesIO(z.read(name))) for z in (full, sub)]
        ca, cb = a.getBestCmap(), b.getBestCmap()
        assert {k for k in ca if k in chars} <= cb.keys(), name
        for c in ca.keys() & chars:
            assert a["hmtx"][ca[c]] == b["hmtx"][cb[c]], (name, c)
            if "glyf" in a:
                x = a["glyf"][ca[c]].getCoordinates(a["glyf"])
                y = b["glyf"][cb[c]].getCoordinates(b["glyf"])
                assert list(x[0]) == list(y[0]) and x[1:] == y[1:], (name, c)
        for id in (0, 13, 14):
            assert a["name"].getDebugName(id) == b["name"].getDebugName(id), (name, id)
        if "COLR" in a:
            assert b["COLR"].version == a["COLR"].version == 0
            # CPAL se compacta y renumera: comparar geometría y colores
            # reales, no los índices internos de la paleta.
            def layers(f, g):
                result = []
                for layer in f["COLR"].ColorLayers[g]:
                    outline = f["glyf"][layer.name].getCoordinates(f["glyf"])
                    colors = ["currentColor"] if layer.colorID == 0xffff else [
                        tuple(palette[layer.colorID]) for palette in f["CPAL"].palettes]
                    result.append((list(outline[0]), outline[1:], colors))
                return result
            for c in ca.keys() & chars:
                if ca[c] in a["COLR"].ColorLayers:
                    assert layers(a,ca[c]) == layers(b,cb[c]), (name, c)
        assert len(pipeline.read(name)) < len(full.read(name)), name
        if name.startswith("EPUB/fonts/UbuntuMono-"):
            font = TTFont(io.BytesIO(pipeline.read(name)))
            assert font["name"].getDebugName(1).startswith("Ubuntu Mono derivative MD EPUB "), name
    assert (root/"subset.epub").stat().st_size < (root/"full.epub").stat().st_size
    assert pipeline.testzip() is None
    credits = ET.fromstring(pipeline.read("EPUB/licenses/credits.xhtml"))
    rows = credits.findall(".//{*}li")
    assert len(rows) == 5
    assert all("subconjuntos" in "".join(row.itertext()) for row in rows)
    records = pipeline.read("EPUB/licenses/fuentes.tsv").decode().splitlines()[1:]
    assert len(records) == sum(n.endswith(".ttf") for n in pipeline.namelist())
    assert all(line.endswith("\tsubconjunto") for line in records)
    for n in full.namelist():
        if n.startswith("EPUB/licenses/") and n.endswith(".txt"):
            assert full.read(n) == pipeline.read(n), n
print("Subconjuntado: contenido íntegro, cobertura, contornos, métricas, licencia y COLRv0 correctos")
PY
