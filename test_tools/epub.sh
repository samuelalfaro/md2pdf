#!/usr/bin/env bash
# Ejecutar desde la raíz con las fuentes completas de md2pdf instaladas.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export DEBUG=0 MD_TMP_ROOT="$tmp" MD_COLOR_EMOJI=0 MD_EPUB_SUBSET=0
export MD_CHROMIUM_CSS_SOURCE="${MD_CHROMIUM_CSS_SOURCE:-$PWD/md2pdf-chromium.css}"
mkdir -p "$tmp/con espacio"
cat > "$tmp/con espacio/diagrama.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="160" height="80" viewBox="0 0 160 80">
  <title>Un rectángulo</title><rect x="5" y="5" width="150" height="70" rx="8" fill="#ddd" stroke="#333"/>
</svg>
SVG
cat > "$tmp/con espacio/prueba.md" <<'MD'
---
author: Sam
lang: es-ES
identifier: urn:uuid:bd4404d0-088c-42ea-a560-693d91882211
rights: Texto de prueba
---
# Título sin YAML

[Ir al código](#codigo).

![Un rectángulo](diagrama.svg)

| Material | Total |
|:--|--:|
| Papel | 12,50 |

# Código {#codigo}

```java
// Hola
int x = 1;
```

[Volver](#título-sin-yaml).
MD
./md2epub.sh "$tmp/con espacio/prueba.md" "$tmp/prueba"
./md2epub.sh tests/EPUB.md "$tmp/cuaderno.epub"
python3 - "$tmp" "${MD_USER_FONTS_PATH:-${XDG_DATA_HOME:-$HOME/.local/share}/md2pdf/fonts}" <<'PY'
from pathlib import Path
import posixpath,re,sys,zipfile,xml.etree.ElementTree as ET
root, fonts=map(Path,sys.argv[1:])
def check(name):
    with zipfile.ZipFile(root/name) as z:
        ns=set(z.namelist())
        assert z.namelist()[0]=="mimetype"
        assert z.getinfo("mimetype").compress_type==zipfile.ZIP_STORED
        assert z.read("mimetype")==b"application/epub+zip"
        opf=ET.fromstring(z.read("EPUB/content.opf"))
        assert opf.attrib["version"].startswith("3")
        meta=opf.find("{*}metadata")
        manifest=opf.find("{*}manifest")
        assert any("nav" in i.attrib.get("properties","").split() for i in manifest)
        for i in manifest:
            assert posixpath.normpath("EPUB/"+i.attrib["href"]) in ns
        css=z.read("EPUB/styles/stylesheet1.css").decode()
        assert "@page" not in re.sub(r"/\*.*?\*/","",css,flags=re.S)
        paths=set(re.findall(r'url\("\.\./fonts/([^"]+)"\)',css))
        assert paths
        for font in paths:
            assert z.read("EPUB/fonts/"+font)==(fonts/font).read_bytes(),font
        credits = ET.fromstring(z.read("EPUB/licenses/credits.xhtml"))
        rows = credits.findall(".//{*}li")
        assert len(rows) == 6, len(rows)
        assert all("originales" in "".join(row.itertext()) for row in rows)
        license_dir = Path("fonts/licenses")
        expected_licenses = {"EPUB/licenses/"+p.name: p.read_bytes() for p in license_dir.glob("*.txt")}
        assert expected_licenses and all(z.read(n) == data for n,data in expected_licenses.items())
        license_records = [x.attrib["href"] for x in meta.findall("{*}link") if x.attrib.get("rel") == "record"]
        assert {"EPUB/"+n for n in license_records} == set(expected_licenses) | {"EPUB/licenses/fuentes.tsv"}
        records = z.read("EPUB/licenses/fuentes.tsv").decode().splitlines()[1:]
        assert {line.split("\t")[0] for line in records} == paths
        assert all(line.endswith("\toriginal") for line in records)
        assert any(i.attrib.get("idref") == "md-font-credits" and i.attrib.get("linear") == "no" for i in opf.find("{*}spine"))
        assert not any(i.attrib.get("idref","").startswith("md-font-license-") for i in opf.find("{*}spine"))
        assert sum(a.attrib.get("href") == "licenses/credits.xhtml" for a in ET.fromstring(z.read("EPUB/nav.xhtml")).iter()) == 1
        assert sum(a.attrib.get("src") == "licenses/credits.xhtml" for a in ET.fromstring(z.read("EPUB/toc.ncx")).iter()) == 1
        content=[]
        ids={}
        for n in ns:
            if n.endswith(".xhtml"):
                e=ET.fromstring(z.read(n))
                tags=[x.attrib["id"] for x in e.iter() if "id" in x.attrib]
                assert len(tags)==len(set(tags)),(n,tags)
                ids[n]=set(tags)
                content.append((n,e))
        # Resolver todos los enlaces internos, también los que cruzan capítulos.
        for n,e in content:
            for a in e.iter():
                href=a.attrib.get("href","")
                if not href or "://" in href or href.startswith("mailto:"): continue
                path,sep,frag=href.partition("#")
                dest=posixpath.normpath(posixpath.join(posixpath.dirname(n),path)) if path else n
                assert dest in ns,(n,href)
                if frag and dest.endswith(".xhtml"):
                    from urllib.parse import unquote
                    assert unquote(frag) in ids[dest],(n,href)
        chars=" ".join("".join(e.itertext()) for n,e in content)
        assert not any("title_page.xhtml" in n for n in ns)
        if name=="prueba.epub":
            assert meta.find("{*}title").text=="Título sin YAML"
            assert meta.find("{*}creator").text=="Sam"
            assert meta.find("{*}identifier").text=="urn:uuid:bd4404d0-088c-42ea-a560-693d91882211"
            assert meta.find("{*}rights").text=="Texto de prueba"
            assert any(n.startswith("EPUB/media/") and n.endswith(".svg") for n in ns),ns
            assert "// Hola" in chars and "int x = 1;" in chars
        else:
            assert meta.find("{*}title").text=="Cuaderno digital"
            assert "漢字" in chars and "ሰላም" in chars and "🛠" in chars
            assert any("sourceCode java" in z.read(n).decode() for n,e in content)
        print(name, len(paths),"fuentes íntegras, metadatos y enlaces correctos")
check("prueba.epub")
check("cuaderno.epub")
PY
