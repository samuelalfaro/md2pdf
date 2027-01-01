#!/usr/bin/env bash
# Ejecutar desde la raíz de md2pdf. Prueba los saltos reales del filtro
# con una composición TeX mínima y comprueba la geometría del PDF.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
LUALATEX="${LUALATEX:-lualatex}"
cat > "$tmp/code.md" <<'MD'
```
GRIDROW
GRIDROW

GRIDROW
GRIDROW
```
MD
for smart in 0 1; do
  MD_CODE_SMART_BREAKS="$smart" MD_CODE_COPY=0 MD_ANCHOR_ON=0 MD_GUTTER_ON=0 \
    MD_FONT_FALLBACK_POLICY=off MD_COLOR_EMOJI=0 \
    pandoc "$tmp/code.md" -f markdown -t latex --lua-filter=lua/filter.lua > "$tmp/grid.tex"
  {
    printf '%s\n' '\documentclass{article}' '\setlength{\textheight}{120pt}'
    # La política de cierre de página del preámbulo real del script v5.
    sed -n '/^\\raggedbottom$/,/^$/p' latex/header.tex.in
    cat <<'TEX'
\newcommand{\MDTransitionSpace}[1]{}
\newlength{\MDGridCellHeight} \setlength{\MDGridCellHeight}{10pt}
\newcommand{\SmartBeforeCodeBlock}{}
\newcommand{\SmartAfterCodeBlock}{}
\newcommand{\MDContCell}{}
\newenvironment{MDTextGrid}{\par\begingroup\offinterlineskip\parskip=0pt}{\par\endgroup}
\newcommand{\MDGridCell}[2][1]{#2}
\newcommand{\MDGridRow}[3][]{\noindent\hbox{\rule[-2pt]{0pt}{10pt}\ttfamily #3}\par\nointerlineskip}
\newcommand{\MDGridBlank}{\par\vskip10pt\relax}
\begin{document}
TEX
    cat "$tmp/grid.tex"
    printf '%s\n' '\penalty-10000' 'Otra página.' '\end{document}'
  } > "$tmp/test.tex"
  (cd "$tmp"; "$LUALATEX" -interaction=nonstopmode -halt-on-error -jobname="grid-$smart" test.tex > "grid-$smart.log.out")
  pdftotext -f 1 -l 1 -bbox "$tmp/grid-$smart.pdf" "$tmp/grid-$smart.html"
  # Usar el mismo texto en mayúsculas, sin descendentes, garantiza que el
  # strut de 10pt controla el alto (independiente de la fuente de TeX).
  # Deben quedar 10, 20 y 10 pt de TeX entre las líneas: sólo una línea en
  # blanco, la del Markdown. Poppler mide en bp (10 pt = 9,96264 bp).
  awk -F'"' '
    />GRIDROW</ { y[++n] = $4 + 0 }
    END {
      if(n != 4) exit 1
      for(i=1; i<=3; i++){
        esperado = (i == 2 ? 19.92528 : 9.96264)
        d = y[i+1]-y[i]-esperado
        if(d < -0.05 || d > 0.05) {
          printf "Error: separación entre filas %d: %.3f bp (esperada %.3f)\n", i, y[i+1]-y[i], esperado > "/dev/stderr"
          exit 1
        }
      }
      printf "OK: pasos 10, 20 y 10 pt; se conserva el único blanco real\n"
    }
  ' "$tmp/grid-$smart.html"
done
