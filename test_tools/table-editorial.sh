#!/usr/bin/env bash
# Ejecutar desde la raíz. Usa los macros del script, el filtro y LuaLaTeX.
# Se puede sustituir la fuente de prueba; no requiere todas las de md2pdf.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
repo="$PWD"
LATEX="${LUALATEX:-lualatex}"
TTF="${MD_TEST_TTF:-/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf}"
[[ -f "$TTF" ]] || { echo "Indica MD_TEST_TTF con una fuente TrueType" >&2; exit 1; }
eval "$(sed -n '/^# Tablas editoriales: dimensiones/,/^export MD_TABLE_EDITORIAL$/p' md2pdf_v5.sh)"
source bash/render-template.sh
export MD_FONT_FALLBACK_POLICY=off MD_COLOR_EMOJI=0 MD_TABLE_EDITORIAL=1
# Caso real de enlaces en celdas, sin las demás secciones de enlaces_stress.
MD_LINK_COPY=1 pandoc tests/enlaces_stress.md -t latex --lua-filter=lua/filter.lua |
  sed -n '/^\\MDTableBegin/,/^\\MDTableEnd/p' > "$tmp/links-body.tex"
# Dos tablas, una corta y una larga, y una con leyenda.
pandoc tests/Tablas.md -t latex --lua-filter=lua/filter.lua |
  sed -n '/^\\MDTableBegin/,/^\\MDTableEnd/p' > "$tmp/tables-body.tex"
grep -Fq '\endhead' "$tmp/tables-body.tex"
grep -Fq '\caption{Una tabla breve con leyenda.}' "$tmp/tables-body.tex"
# Comprobar la cascada de cabecera y la ruta anterior sin el nuevo estilo.
MD_TABLE_EDITORIAL=0 pandoc tests/Tablas.md -t latex --lua-filter=lua/filter.lua > "$tmp/legacy.tex"
if grep -Fq '\MDTableBegin' "$tmp/legacy.tex"; then exit 1; fi
MD_FONT_FALLBACK_POLICY=resilient pandoc tests/Tablas.md -t latex --lua-filter=lua/filter.lua > "$tmp/fallback.tex"
grep -Fq '\MDUseHOneFont{Material}' "$tmp/fallback.tex"

# En el cloud sin luaotfload se usa el cargador del laboratorio con griego.
# En una instalación normal se usa fontspec.
sed '/for cp = 0x300, 0x36F/a\  for cp = 0x370, 0x3FF do cps[#cps + 1] = cp end' "$repo/lab/fx/ttffont.lua" > "$tmp/ttftest.lua"
for name in tables links; do
  if [[ "$name" == links ]]; then MD_TABLE_MAX_FRACTION=0.65; fi
  {
    cat <<'TEX'
\documentclass[a4paper]{article}
\usepackage[margin=2.5cm]{geometry}
\usepackage{longtable,array,xcolor,hyperref,accsupp}
\hypersetup{colorlinks=false,pdfborder={0 0 0}}
\newattribute\FxStyle
\newattribute\FxRun
\newattribute\FxSkip
\newattribute\MDTableId
\newattribute\MDTableRow
\newbox\FxBox
\newcount\FxBoxNum \FxBoxNum=\FxBox
TEX
    printf '\\directlua{ttfglyph=dofile("%s/lua/ttfglyph.lua"); fx=dofile("%s/lua/fxlib.lua"); linkcopy=dofile("%s/lua/linkcopy.lua"); tablefx=dofile("%s/lua/tablefx.lua"); fx.define("link",{underline={offset="1.2pt",w="0.28pt",color="0",skip=true},halo={offset="0.9pt",color="1"}}); tablefx.configure{radius="4pt",border_width="0.45pt",rule_width="0.35pt",border="0.27",rule="0.27",header="none",odd="none",even="0.965"}}\n' "$repo" "$repo" "$repo" "$repo"
    if kpsewhich luaotfload-main.lua >/dev/null 2>&1; then
      printf '\\usepackage{fontspec}\\newfontfamily\\TestTTF[Path={%s/}]{%s}\n' "$(dirname "$TTF")" "$(basename "$TTF")"
      printf '%s\n' '\let\TestHead\TestTTF'
    else
      printf '\\directlua{dofile("%s/ttftest.lua")}\n' "$tmp"
      printf '\\font\\TestTTF={ttf:%s} at 9.5pt\n\\font\\TestHead={ttf:%s} at 10.5pt\n' "$TTF" "$TTF"
    fi
    sed -n '/^\\DeclareRobustCommand{\\MDLinkBegin}/,/^\\def\\MDLinkWordEnd/p' latex/header.tex.in
    sed -n '/^% MD-TABLE-MACROS-BEGIN$/,/^% MD-TABLE-MACROS-END$/p' latex/header.tex.in | render_template
    cat <<'TEX'
\renewcommand\MDTableBodyFont{\TestTTF}
\renewcommand\MDTableHeaderFont{\TestHead}
\newcommand\MDHOneFont{\TestHead}
\pagestyle{empty}
\begin{document}
\TestTTF
\renewcommand\normalfont{\TestTTF}
TEX
    cat "$tmp/$name-body.tex"
    echo '\end{document}'
  } > "$tmp/$name.tex"
  (cd "$tmp"; "$LATEX" -interaction=nonstopmode -halt-on-error "$name.tex" > "$name.console") || {
    tail -70 "$tmp/$name.console"; exit 1;
  }
  pdftotext -layout "$tmp/$name.pdf" "$tmp/$name.txt"
done
# Captura texto completo, incluido el destino de un enlace que ocupa dos líneas.
python3 - "$tmp" <<'PY'
from pathlib import Path
import re,sys
p=Path(sys.argv[1])
t=(p/"tables.txt").read_text()
assert len(re.findall(r"Fecha +Concepto +Importe",t))>=2, "falta cabecera repetida"
for i in range(1,37):
    assert len(re.findall(r"^\s*%02d\s+Entrada"%i,t,re.M))==1, i
assert "Una tabla breve con leyenda." in t
s=" ".join((p/"links.txt").read_text().split())
for expected in ("[Abrir](https://example.org/tabla)",
                 "[Café, ñ, α](https://example.org/tabla-unicode)",
                 "[Enlace de varias palabras que puede envolver dentro de la celda](https://example.org/tabla-larga)"):
    assert expected in s, (expected,s)
PY
# La cebra es gris sólido y está presente en las dos primeras páginas.
pdftoppm -f 1 -l 2 -r 144 -gray "$tmp/tables.pdf" "$tmp/table"
python3 - "$tmp" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1])
for path in sorted(p.glob("table-*.pgm")):
    with path.open("rb") as f:
        assert f.readline().strip()==b"P5"
        w,h=map(int,f.readline().split())
        assert f.readline().strip()==b"255"
        raw=f.read()
    rows=[raw[y*w:(y+1)*w] for y in range(h)]
    assert max(sum(row.count(bytes([g])) for g in range(242,250)) for row in rows)>w*0.4, path
print("OK: geometría visible, cabecera repetida, copia completa de enlaces y leyenda")
PY
