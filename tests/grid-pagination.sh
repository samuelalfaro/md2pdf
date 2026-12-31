#!/usr/bin/env bash
# Ejecutar desde la raíz de md2pdf. Se comprueba la elección real del
# corte de TeX sin depender de las fuentes ni de los recursos PDF/A.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
LUATEX="${LUATEX:-luatex}"
probe() {
  local source="$1" height="$2" heading="$3" last="$4" name="$5"
  MD_FONT_FALLBACK_POLICY=off MD_COLOR_EMOJI=0 MD_CODE_SMART_BREAKS=1 \
    MD_BREAK_BASE=300 MD_BREAK_BOX=5000 MD_GUTTER_ON=1 MD_ANCHOR_ON=0 \
    pandoc "$source" -f markdown -t latex --lua-filter=lua/filter.lua > "$tmp/filter.tex"
  {
    printf '\\vsize=%spt \\hsize=400pt \\topskip=0pt \\maxdepth=0pt\n' "$height"
    cat <<'TEX'
\output={\immediate\write16{GRID-PAGE \the\pageno: \firstmark--\botmark}%
  \shipout\vbox to \vsize{\unvbox255\vfil}\advancepageno}
\parindent=0pt \offinterlineskip
\newdimen\MDGridCellHeight \MDGridCellHeight=10pt
% Geometría de la primera página de UTF-8-demo: paso óptico de 10,3 pt,
% título de 28 pt. Las marcas no afectan al layout.
\def\row#1{\hbox{\vrule width 1pt height 10.3pt depth 0pt}\mark{#1}\nointerlineskip}
TEX
    printf '\\hbox{\\vrule width 0pt height %spt depth 0pt}\n' "$heading"
    # Sustituir sólo el contenido de cada fila por un marcador. Mantener
    # exactamente las filas, los blancos y las penalizaciones de Pandoc.
    awk '/^\\MDGridRow/ {printf "\\row{%d}\n", ++n} /^\\penalty/ {print}' "$tmp/filter.tex"
    printf '%s\n' '\bye'
  } > "$tmp/$name.tex"
  (cd "$tmp"; "$LUATEX" -interaction=nonstopmode -halt-on-error "$name.tex" > "$name.out")
  if ! grep -Fq "GRID-PAGE 1: 1--$last" "$tmp/$name.out"; then
    echo "Error: corte de $name (esperado después de la fila $last)" >&2
    grep -F 'GRID-PAGE 1:' "$tmp/$name.out" >&2
    exit 1
  fi
}
# El blanco después del recuadro (fila 53) está demasiado lejos del pie.
# La estrofa griega completa cabe hasta la fila 65, pero no su blanco
# siguiente (fila 66). Con margen, ese blanco se conserva en la página 2.
probe tests/UTF-8-demo.md 703 28 65 utf8
# Un blanco cercano al pie sí debe seguir ganando a un corte interior.
{
  echo '```'
  for i in $(seq 1 48); do printf 'linea %s\n' "$i"; done
  echo
  for i in $(seq 49 56); do printf 'linea %s\n' "$i"; done
  echo '```'
} > "$tmp/near.md"
probe "$tmp/near.md" 515 0 49 near
echo 'OK: página bien aprovechada y preferencia por el blanco cercano al pie'
