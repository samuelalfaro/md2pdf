#!/usr/bin/env bash
# Comprueba que el TeX instalado tiene lo que usa md2pdf_v5.sh y que PDF/A-2u compila.
set -uo pipefail
missing=()
for f in scrartcl.cls accsupp.sty babel.sty spanish.ldf booktabs.sty enumitem.sty fontspec.sty \
         fvextra.sty graphicx.sty hyperref.sty luacode.sty needspace.sty selnolig.sty tikz.sty xcolor.sty \
         amsmath.sty unicode-math.sty lualatex-math.sty lmodern.sty iftex.sty longtable.sty array.sty \
         calc.sty footnotehyper.sty xurl.sty bookmark.sty setspace.sty microtype.sty upquote.sty \
         geometry.sty colorprofiles.sty; do
  kpsewhich "$f" >/dev/null || missing+=("$f")
done
if ((${#missing[@]})); then printf 'Falta en TeX Live: %s\n' "${missing[@]}"; exit 1; fi
d="$(mktemp -d)"; cd "$d"
cat > t.tex <<'TEX'
\DocumentMetadata{lang=es, pdfstandard=A-2u, pdfversion=1.7}
\documentclass{scrartcl}
\usepackage{fontspec}\usepackage{lmodern}
\begin{document}Prueba PDF/A-2u. \end{document}
TEX
lualatex -interaction=nonstopmode t.tex >log.txt 2>&1 || { tail -n 30 log.txt; echo "✗ lualatex falló con \\DocumentMetadata PDF/A-2u"; exit 1; }
echo "✓ TeX Live OK: $(lualatex --version | head -n1)"
