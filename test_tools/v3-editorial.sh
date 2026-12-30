#!/usr/bin/env bash
# Comprueba el tema editorial de v3 sin necesitar Chromium ni fuentes.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pandoc tests/CopiaCodigo.md -f markdown -t html5 --standalone \
  --highlight-style=md2pdf-monochrome.theme --metadata pagetitle=Prueba \
  --css=md2pdf-chromium.css -o "$work/editorial.html"
for language in python yaml java javascript; do
  grep -Fq "<code class=\"sourceCode $language\"" "$work/editorial.html"
done
for token in kw cf dt; do
  grep -Eq "code span\\.$token[[:space:]]*\\{[^}]*font-weight:[[:space:]]*bold" "$work/editorial.html"
done
for token in co do an cv; do
  grep -Eq "code span\\.$token[[:space:]]*\\{[^}]*font-style:[[:space:]]*italic" "$work/editorial.html"
done
# Los estilos del lexer no deben añadir color a categorías ni fondos.
if grep -E 'code span\.[[:alpha:]]+.*(color:|background:|underline)' "$work/editorial.html"; then
  echo 'El lexer editorial ha producido colores, fondos o subrayados' >&2
  exit 1
fi
echo 'OK: cuatro lenguajes y estilos editoriales de v5 en HTML'
