#!/usr/bin/env bash
# Ejecutar desde la raíz de md2pdf. No necesita LuaLaTeX.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fixture=tests/CopiaCodigo.md
for mode in off mono; do
  MD_CODE_HIGHLIGHT="$mode" MD_CODE_COPY=1 MD_ANCHOR_ON=1 MD_GUTTER_ON=1 \
    MD_FONT_FALLBACK_POLICY=off MD_SOURCE_MD="$fixture" \
    pandoc "$fixture" -f markdown -t latex --no-highlight \
      --lua-filter=lua/filter.lua > "$tmp/$mode.tex"
  grep -F '\MDGridRow[' "$tmp/$mode.tex" > "$tmp/$mode.rows"
  sed -n 's/^\(\\MDGridRow\[[^]]*\]{[0-9]*}\).*/\1/p' \
    "$tmp/$mode.rows" > "$tmp/$mode.copy"
  awk '{
    while(match($0,/\\MDGridCell\[[0-9]+\]/)) {
      printf "%s ",substr($0,RSTART,RLENGTH)
      $0=substr($0,RSTART+RLENGTH)
    }
    print ""
  }' "$tmp/$mode.rows" > "$tmp/$mode.widths"
done
test -s "$tmp/off.copy"
grep -Fq '0009' "$tmp/off.copy"
diff -u "$tmp/off.copy" "$tmp/mono.copy"
diff -u "$tmp/off.widths" "$tmp/mono.widths"
grep -Fq '\textbf{' "$tmp/mono.rows"
grep -Fq '\textit{' "$tmp/mono.rows"
echo "OK: mismo ActualText y anchos de celdas; hay negritas y cursivas"

# El caso JS real termina en salto de línea; no basta con que otros lenguajes
# hayan producido estilos. Comprueba el bloque JS por separado.
sed -n '/^```js$/,/^```$/p' "$fixture" > "$tmp/js.md"
test -s "$tmp/js.md"
MD_CODE_HIGHLIGHT=mono MD_CODE_COPY=1 MD_ANCHOR_ON=1 MD_GUTTER_ON=1 \
  MD_FONT_FALLBACK_POLICY=off MD_SOURCE_MD="$tmp/js.md" \
  pandoc "$tmp/js.md" -f markdown -t latex --no-highlight \
    --lua-filter=lua/filter.lua > "$tmp/js.tex"
grep -F '\MDGridRow[' "$tmp/js.tex" > "$tmp/js.rows"
grep -Fq '\textbf{' "$tmp/js.rows"
grep -Fq '\textit{' "$tmp/js.rows"
echo "OK: JavaScript con salto final también recibe resaltado"
