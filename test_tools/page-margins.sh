#!/usr/bin/env bash
# Ejecutar desde la raíz de md2pdf. Prueba real de la rutina de salida
# de LaTeX con los mismos macros del generador y una TTF del laboratorio.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
repo="$PWD"
LATEX="${LATEX:-lualatex}"
TTF="${MD_TEST_TTF:-/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf}"
[[ -f "$TTF" ]] || { echo "Indica MD_TEST_TTF con una fuente TrueType" >&2; exit 1; }

# Expandir las mismas asignaciones y plantilla del motor v5.
# en el entorno de la prueba no se ejecuta el resto del pipeline.
eval "$(sed -n '/^# Encabezados y pies:/,/^export MD_RUNNING_MARKS$/p' md2pdf_v5.sh)"
[[ "$MD_HEADER_FOOTER_COPY" == 0 && "$MD_FOOTER_ODD_OUTER" == '\pagemark' && "$MD_FOOTER_EVEN_OUTER" == '\pagemark' && "$MD_RUNNING_MARKS" == 0 ]]
source bash/render-template.sh
generate_margins() {
  sed -n '/^% MD-PAGE-MARGINS-BEGIN$/,/^% MD-PAGE-MARGINS-END$/p' latex/header.tex.in | render_template
}
# El filtro debe conservar sus propios títulos y generar marcas de texto
# simple sin las cajas /ActualText ni las imágenes de los encabezados.
cat > "$tmp/marks.md" <<'MD'
# Título **uno** & dos

## Apartado `ejemplo` [enlace](https://example.com)

Cuerpo.
MD
for policy in off resilient; do
  MD_RUNNING_MARKS=1 MD_FONT_FALLBACK_POLICY="$policy" MD_COLOR_EMOJI=0 \
    pandoc "$tmp/marks.md" -f markdown -t latex --lua-filter=lua/filter.lua > "$tmp/marks-$policy.tex"
  grep -Fq '\MDRunningHOne{Título uno \& dos}' "$tmp/marks-$policy.tex"
  grep -Fq '\MDRunningHTwo{Apartado ejemplo enlace}' "$tmp/marks-$policy.tex"
done

# Valores distintos en las doce posiciones, incluido un número dinámico.
MD_HEADER_ODD_INNER='HI-odd'
MD_HEADER_ODD_CENTER='HC-odd'
MD_HEADER_ODD_OUTER='HO-odd'
MD_HEADER_EVEN_OUTER='HO-even'
MD_HEADER_EVEN_CENTER='HC-even'
MD_HEADER_EVEN_INNER='HI-even'
MD_FOOTER_ODD_INNER='FI-odd'
MD_FOOTER_ODD_CENTER='FC-odd'
MD_FOOTER_ODD_OUTER='FO-\thepage'
MD_FOOTER_EVEN_OUTER='FO-\thepage'
MD_FOOTER_EVEN_CENTER='FC-even'
MD_FOOTER_EVEN_INNER='FI-even'
MD_HEADER_COLOR=23,77,125
MD_HEADER_RULE=1pt
MD_HEADER_RULE_COLOR=36,140,79
MD_FOOTER_COLOR=120,42,37
MD_FOOTER_RULE=1.5pt
MD_FOOTER_RULE_COLOR=130,80,160
for copy in 0 1 marks; do
  MD_HEADER_FOOTER_COPY="$copy"
  if [[ "$copy" == marks ]]; then
    MD_HEADER_FOOTER_COPY=1
    MD_HEADER_RULE=0pt MD_FOOTER_RULE=0pt
    MD_HEADER_ODD_INNER='\leftmark'
    MD_HEADER_ODD_CENTER='\rightmark'
    MD_HEADER_ODD_OUTER=''
    MD_HEADER_EVEN_OUTER=''
    MD_HEADER_EVEN_CENTER='\rightmark'
    MD_HEADER_EVEN_INNER='\leftmark'
    MD_FOOTER_ODD_INNER='' MD_FOOTER_ODD_CENTER='' MD_FOOTER_ODD_OUTER='\pagemark'
    MD_FOOTER_EVEN_OUTER='\pagemark' MD_FOOTER_EVEN_CENTER='' MD_FOOTER_EVEN_INNER=''
  fi
  {
    cat <<'TEX'
\documentclass{scrartcl}
\usepackage{xcolor}
\newattribute\FxStyle
\newattribute\FxRun
\newattribute\FxSkip
\newbox\FxBox
\newcount\FxBoxNum \FxBoxNum=\FxBox
TEX
    printf '\\directlua{ttfglyph=dofile("%s/lua/ttfglyph.lua"); fx=dofile("%s/lua/fxlib.lua"); fx.define("page-margin",{shape=true,shape_required=true}); fx.define("shape",{shape=true})}\n' "$repo" "$repo"
    if kpsewhich luaotfload-main.lua >/dev/null 2>&1; then
      printf '\\usepackage{fontspec}\\newfontfamily\\TestTTF[Path={%s/}]{%s}\n' "$(dirname "$TTF")" "$(basename "$TTF")"
    else
      printf '\\directlua{dofile("%s/lab/fx/ttffont.lua")}\n' "$repo"
      printf '\\font\\TestTTF={ttf:%s} at 10pt\n' "$TTF"
    fi
    generate_margins
    cat <<'TEX'
% El laboratorio carga la fuente sin luaotfload.
\renewcommand\sffamily{\TestTTF}
\renewcommand\small{}
\setkomafont{pagenumber}{\TestTTF}
\begin{document}
\TestTTF
\MDRunningHOne{Manual}
\MDRunningHTwo{Intro}
BODY-ONE
\newpage
\MDRunningHTwo{Install}
BODY-TWO
% Simula la salida mientras sigue activo el FX de un bloque de código.
\begingroup\directlua{fx.begin("shape")}
\newpage
\endgroup
\thispagestyle{plain}
\MDRunningHOne{Reference}
BODY-THREE
\newpage
\thispagestyle{empty}
BODY-FOUR
\end{document}
TEX
  } > "$tmp/copy-$copy.tex"
  (cd "$tmp"; "$LATEX" -interaction=nonstopmode -halt-on-error "copy-$copy.tex" > "copy-$copy.out") || { tail -60 "$tmp/copy-$copy.out"; exit 1; }
  pdftotext -layout "$tmp/copy-$copy.pdf" "$tmp/copy-$copy.txt"
done
for label in BODY-ONE BODY-TWO BODY-THREE BODY-FOUR; do
  grep -Fq "$label" "$tmp/copy-0.txt"
  grep -Fq "$label" "$tmp/copy-1.txt"
done
# Los elementos repetidos no son texto en modo forma; tampoco son invisibles.
grep -Eq 'HI-odd +HC-odd +HO-odd' "$tmp/copy-1.txt"
grep -Eq 'HO-even +HC-even +HI-even' "$tmp/copy-1.txt"
grep -Eq 'FI-odd +FC-odd +FO-1' "$tmp/copy-1.txt"
grep -Eq 'FO-2 +FC-even +FI-even' "$tmp/copy-1.txt"
grep -Fq 'FO-3' "$tmp/copy-1.txt"

# Verificar las marcas dinámicas, el reinicio del H2 y la numeración por defecto.
grep -Eq 'Manual +Intro' "$tmp/copy-marks.txt"
grep -Eq 'Install +Manual' "$tmp/copy-marks.txt"

# Usar solo Poppler y la biblioteca estándar de Python para medir las cajas
# y comprobar que el texto convertido en forma sigue pintándose.
for copy in 0 1 marks; do
  pdftotext -bbox "$tmp/copy-$copy.pdf" "$tmp/copy-$copy.xml"
done
pdftoppm -r 144 -gray "$tmp/copy-0.pdf" "$tmp/shape"
for copy in 0 1 marks; do
  pdftoppm -r 144 "$tmp/copy-$copy.pdf" "$tmp/color-$copy"
done
python3 - "$tmp" <<'PY'
import os, sys, xml.etree.ElementTree as ET
p = sys.argv[1]
def pages(mode):
    return ET.parse(os.path.join(p, "copy-%s.xml" % mode)).findall(".//{*}page")
def words(page):
    return [(w.text, *(float(w.attrib[a]) for a in ("xMin","yMin","xMax","yMax")))
            for w in page.findall("{*}word")]
a, b, m = map(pages, ("0","1","marks"))
assert len(a) == len(b) == len(m) == 4
for i in range(3):
    with open(os.path.join(p, "shape-%d.pgm" % (i+1)), "rb") as f:
        assert f.readline().strip() == b"P5"
        width, height = map(int, f.readline().split())
        assert f.readline().strip() == b"255"
        pixels = f.read()
    assert len(pixels) == width * height
    for marker in ("H", "F"):
        ws = [w for w in words(b[i]) if w[0].startswith((marker+"I-", marker+"C-", marker+"O-"))]
        assert len(ws) == 3, (i, marker, ws)
        left, center, right = sorted(ws, key=lambda w:w[1])
        assert abs((left[1]+right[3])/2 - (center[1]+center[3])/2) < 1, (i, ws)
        for word, x0, y0, x1, y1 in ws:
            xs = max(0,int(2*x0)-4), min(width,int(2*x1)+4)
            ys = max(0,int(2*y0)-4), min(height,int(2*y1)+4)
            assert any(min(pixels[y*width+xs[0]:y*width+xs[1]]) < 200
                       for y in range(*ys)), (i, word, "forma ausente")
    assert len(words(a[i])) == 1 and words(a[i])[0][0].startswith("BODY-")
    assert [w for w in words(a[i])] == [w for w in words(b[i]) if w[0].startswith("BODY-")]
    page_num = next(w for w in words(m[i]) if w[0] == str(i+1))
    # Igual alineación exterior que la etiqueta FO de la prueba estática.
    outer = next(w for w in words(b[i]) if w[0] == "FO-"+str(i+1))
    edge = 3 if i % 2 == 0 else 1
    assert abs(page_num[edge] - outer[edge]) < 1
assert [w[0] for w in words(a[3])] == [w[0] for w in words(b[3])] == ["BODY-FOUR"]
assert "Reference" in [w[0] for w in words(m[2])]
assert "Intro" not in [w[0] for w in words(m[2])]
assert "Install" not in [w[0] for w in words(m[2])]
# Cada PDF conserva las posiciones del cuerpo y los cuatro colores; las reglas
# tienen ancho completo, están debajo/encima del texto y desaparecen con 0pt.
colors = [(23,77,125), (36,140,79), (120,42,37), (130,80,160)]
def ppm(mode, page):
    with open(os.path.join(p, "color-%s-%d.ppm" % (mode,page)), "rb") as f:
        assert f.readline().strip() == b"P6"
        width, height = map(int, f.readline().split())
        assert f.readline().strip() == b"255"
        return width, height, f.read()
for mode in ("0","1"):
    for i in range(3):
        width, height, pixels = ppm(mode, i+1)
        ws = words(b[i])
        header = [w for w in ws if w[0].startswith(("HI-","HC-","HO-"))]
        footer = [w for w in ws if w[0].startswith(("FI-","FC-","FO-"))]
        left, right = int(2*min(w[1] for w in header)), int(2*max(w[3] for w in header))
        def count_lines(color, lo, hi):
            c = bytes(color)
            return [pixels[(y*width+left)*3:(y*width+right)*3].count(c)
                    for y in range(max(0,lo), min(height,hi))]
        # Color de texto en las zonas, no en la banda del cuerpo.
        for color, group in ((colors[0],header),(colors[2],footer)):
            counts=count_lines(color,int(2*min(w[2] for w in group))-4,
                                     int(2*max(w[4] for w in group))+5)
            assert max(counts)>0, (mode,i,color)
        head_counts=count_lines(colors[1],int(2*max(w[4] for w in header))-4,
                                          int(2*min(w[2] for w in ws if w[0].startswith("BODY-"))))
        foot_counts=count_lines(colors[3],int(2*min(w[2] for w in footer))-30,
                                          int(2*min(w[2] for w in footer))+4)
        assert max(head_counts)>(right-left)*0.90, (mode,i,"línea de cabecera")
        assert max(foot_counts)>(right-left)*0.90, (mode,i,"línea de pie")
    _,_,empty=ppm(mode,4)
    for color in colors: assert bytes(color) not in empty
for i in range(1,5):
    _,_,no_rules=ppm("marks",i)
    assert bytes(colors[1]) not in no_rules and bytes(colors[3]) not in no_rules
PY
echo 'OK: doce zonas, paridad, geometría, marcas, formas, copia y cuatro colores en las dos bandas'
