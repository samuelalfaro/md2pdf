#!/usr/bin/env bash
# Ejecutar desde la raíz de md2pdf. Prueba el filtro sin necesitar LuaLaTeX
# ni los PDF de OpenMoji (basta con que existan los nombres de los assets).
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for hex in 262E 2764 1F600 1F469-200D-1F4BB; do
  touch "$tmp/$hex.pdf"
done
export MD_FONT_FALLBACK_POLICY=resilient OPENMOJI_IMG_DIR="$tmp" EMOJI_LIST="$tmp/assets"
cat > "$tmp/prueba.md" <<'MD'
# ☮︎

☮ ☮︎ ☮️ ❤️ 👩‍💻 😀

`☮︎ ❤️ 👩‍💻`

```
☮︎
```
MD
MD_COLOR_EMOJI=1 pandoc "$tmp/prueba.md" -f markdown -t latex --lua-filter=lua/filter.lua > "$tmp/color.tex"
carrier() {
  printf '\\iffontchar\\font"%s\\relax\\char"%s{}\\fi' "$1" "$1"
}
peace=$(carrier 262E)
vs16=$(carrier FE0F)
woman=$(carrier 1F469)
joiner=$(carrier 200D)
computer=$(carrier 1F4BB)
# El mismo dibujo se conserva en las tres variantes. VS15, que no está en
# OpenMoji Black, sólo aparece en ActualText y en la rama Unicode del título.
grep -Fq "\\EmojiImage{emj262E.pdf}{FEFF262E}{$peace}" "$tmp/color.tex"
grep -Fq "\\EmojiImage{emj262E.pdf}{FEFF262EFE0E}{$peace}" "$tmp/color.tex"
grep -Fq "\\EmojiImage{emj262E.pdf}{FEFF262EFE0F}{$peace$vs16}" "$tmp/color.tex"
grep -Fq "\\EmojiImage{emj1F469x200Dx1F4BB.pdf}{FEFFD83DDC69200DD83DDCBB}{$woman$joiner$computer}" "$tmp/color.tex"
grep -Fq "\\EmojiImage{emj2764.pdf}{FEFF2764FE0F}{$(carrier 2764)$vs16}" "$tmp/color.tex"
grep -Fq "\\EmojiImage{emj1F600.pdf}{FEFFD83DDE00}{$(carrier 1F600)}" "$tmp/color.tex"
if grep -Fq '\char"FE0E' "$tmp/color.tex"; then
  echo 'Error: se intenta emitir VS15 como glifo en OpenMoji Black' >&2
  exit 1
fi
grep -Fq '}{☮︎}' "$tmp/color.tex"
grep -Fq '\EmojiTextFont{☮︎}' "$tmp/color.tex"
grep -Fq $'262E\temj262E.pdf' "$tmp/assets"

# Regresión con el documento que provocó el fallo de veraPDF.
MD_COLOR_EMOJI=1 pandoc tests/Herramientas.md -f markdown -t latex --lua-filter=lua/filter.lua > "$tmp/herramientas.tex"
grep -Fq "\\EmojiImage{emj262E.pdf}{FEFF262EFE0E}{$peace}" "$tmp/herramientas.tex"
if grep -Fq '\char"FE0E' "$tmp/herramientas.tex"; then exit 1; fi

# Sin color no se introduce ningún portador ni asset nuevo.
MD_COLOR_EMOJI=0 pandoc "$tmp/prueba.md" -f markdown -t latex --lua-filter=lua/filter.lua > "$tmp/negro.tex"
if grep -Fq '\EmojiImage' "$tmp/negro.tex"; then exit 1; fi
grep -Fq '☮︎' "$tmp/negro.tex"
echo 'OK: ActualText, selectores, ZWJ, título, código y modo negro'
