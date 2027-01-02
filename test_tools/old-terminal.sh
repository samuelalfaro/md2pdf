#!/usr/bin/env bash
# Ejecutar desde la raíz de md2pdf. Comprueba los dos filtros y el texto de copia.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# Entrada fija de regresión; tests/OldTerminal.md es una muestra ampliable.
source_md=test_tools/fixtures/old-terminal.md
for mode in monochrome none; do
  MD_CHROMIUM_HIGHLIGHT="$mode" pandoc "$source_md" -f markdown -t html5 \
    --highlight-style=md2pdf-monochrome.theme --lua-filter=lua/chromium-code.lua > "$tmp/$mode.html"
  # Los cuatro bloques, incluido el bloque sin clase ni lenguaje, tienen filas.
  [[ "$(grep -o '<span id="cb[0-9]*-[0-9]*"' "$tmp/$mode.html" | wc -l)" -eq 16 ]]
  [[ "$(grep -o '<div class="sourceCode"' "$tmp/$mode.html" | wc -l)" -eq 4 ]]
  grep -Fq 'old-terminal' "$tmp/$mode.html"
done
grep -Fq 'class="kw"' "$tmp/monochrome.html"
grep -Fq 'class="co"' "$tmp/monochrome.html"
if grep -Eq 'class="(kw|co|st|dv)"' "$tmp/none.html"; then
  echo "El modo sin lexer no debe generar tokens de estilo" >&2; exit 1
fi

for mode in mono none; do
  MD_CODE_HIGHLIGHT="$mode" MD_CODE_COPY=1 MD_ANCHOR_ON=1 MD_GUTTER_ON=1 \
    MD_SOURCE_MD="$source_md" MD_FONT_FALLBACK_POLICY=resilient MD_COLOR_EMOJI=1 \
    pandoc "$source_md" -f markdown -t latex --lua-filter=lua/filter.lua > "$tmp/$mode.tex"
  grep -F '\MDGridRow[' "$tmp/$mode.tex" > "$tmp/$mode.rows"
  grep -Fq '\MDOldTerminalFont\mdseries\upshape' "$tmp/$mode.tex"
  # Los dos Java tienen las mismas filas/anchos y el mismo ActualText;
  # los dos bloques de texto, también. Sólo cambia la representación.
  sed -E 's/^(\\MDGridRow\[[^]]+\]\{[0-9]+\}).*/\1/' "$tmp/$mode.rows" > "$tmp/$mode.copy"
  sed -n '1,5p' "$tmp/$mode.copy" > "$tmp/java-a"
  sed -n '6,10p' "$tmp/$mode.copy" > "$tmp/java-b"
  cmp "$tmp/java-a" "$tmp/java-b"
  sed -n '11,13p' "$tmp/$mode.copy" > "$tmp/text-a"
  sed -n '14,16p' "$tmp/$mode.copy" > "$tmp/text-b"
  cmp "$tmp/text-a" "$tmp/text-b"
  sed -n '6,10p;14,16p' "$tmp/$mode.rows" > "$tmp/$mode.terminal"
  grep -Fq '\MDOldTerminalChar{41}' "$tmp/$mode.terminal"
  grep -Fq '\MDOldTerminalChar{250C}' "$tmp/$mode.terminal"
  if grep -Eq '\\(textbf|itshape|MDUse|Emoji)' "$tmp/$mode.terminal"; then
    echo "old-terminal no debe cambiar de fuente, peso ni cursiva" >&2; exit 1
  fi
done
grep -Fq '\textbf{' "$tmp/mono.rows"
grep -Fq '{\itshape ' "$tmp/mono.rows"
grep -Fq '\textcolor[HTML]{244B9B}' "$tmp/mono.terminal"
grep -Fq '\textcolor[HTML]{526B45}' "$tmp/mono.terminal"
if grep -Fq '\textcolor' "$tmp/none.terminal"; then exit 1; fi
echo 'OK: presentación común, lexer opcional, old-terminal y ActualText'
