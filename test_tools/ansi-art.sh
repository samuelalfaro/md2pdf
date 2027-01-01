#!/usr/bin/env bash
# SGR es visual; los escapes no deben llegar a PDF/HTML ni a la copia.
set -euo pipefail
cd -- "$(dirname "${BASH_SOURCE[0]}")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/probe.lua" <<'LUA'
local ansi = dofile('lua/ansi-art.lua')
local e = string.char(27) .. '['
local function check(input, plain, expected)
  local text, styles = ansi.parse(input)
  assert(text == plain, text)
  for i, value in ipairs(expected) do
    local s = styles[i]
    local actual = (s and (s.fg or '-') .. '/' .. (s.bg or '-') or '-/-')
    assert(actual == value, i .. ': ' .. actual .. ' ~= ' .. value)
  end
end
check(e..'31;44mA\nB'..e..'39mC'..e..'49mD', 'A\nBCD',
  {'AA0000/0000AA','AA0000/0000AA','AA0000/0000AA','-/0000AA','-/-'})
check(e..'91;104mA'..e..'38;5;202;48;2;1;2;3mB'..e..'0mC', 'ABC',
  {'FF5555/5555FF','FF5F00/010203','-/-'})
check(e..'38;5;244mA'..e..'7mB'..e..'27mC'..e..'mD', 'ABCD',
  {'808080/-','FFFFFF/808080','808080/-','-/-'})
check(e..'1;3;31mA'..e..'38;2;999;0;0mB'..e..'H', 'AB␛[H',
  {'AA0000/-','AA0000/-'})
check(e..'41m \t'..e..'0mX', ' \tX', {'-/AA0000','-/AA0000','-/-'})
print('OK: 16/256/RGB, resets, inversión, tab, controles visibles')
LUA
texlua "$tmp/probe.lua"
printf '```{.ascii-art .old-terminal}\n\033[31;44mA \n\tB\033[39mC\033[49mD\n\033[48;5;202m   \033[0m\n\033[38;2;1;2;3m<&\033[0m\n```\n' > "$tmp/art.md"
MD_CHROMIUM_HIGHLIGHT=none pandoc "$tmp/art.md" -f markdown -t html5 --lua-filter=lua/chromium-code.lua > "$tmp/art.html"
grep -Fq -- '--ansi-fg:#AA0000;--ansi-bg:#0000AA;' "$tmp/art.html"
grep -Fq -- '--ansi-bg:#FF5F00;' "$tmp/art.html"
grep -Fq '&lt;&amp;' "$tmp/art.html"
MD_CODE_COPY=1 MD_ANCHOR_ON=1 MD_GUTTER_ON=1 MD_CODE_HIGHLIGHT=mono MD_SOURCE_MD="$tmp/art.md" \
  pandoc "$tmp/art.md" -f markdown -t latex --lua-filter=lua/filter.lua > "$tmp/art.tex"
grep -Fq '\MDGridRow[FEFF00410020]{0}{\MDAnsiGridCell[1]{AA0000}{0000AA}' "$tmp/art.tex"
grep -Fq '\MDGridRow[FEFF0009004200430044]' "$tmp/art.tex"
grep -Fq '\MDGridRow[FEFF002000200020]{0}{\MDAnsiGridCell[1]{}{FF5F00}' "$tmp/art.tex"
grep -Fq '\MDAnsiGridCell[1]{010203}{}' "$tmp/art.tex"
if grep -Fq '001B' "$tmp/art.tex" || grep -q $'\033' "$tmp/art.html"; then
  echo 'El escape ANSI no es contenido visible ni copiable' >&2; exit 1
fi
# Sin ambas clases no se activa la interpretación de ANSI.
printf '```{.ascii-art}\nnormal\n```\n' | pandoc -f markdown -t html --lua-filter=lua/chromium-code.lua > "$tmp/normal.html"
if grep -Fq 'ansi-color' "$tmp/normal.html"; then exit 1; fi
printf 'OK: HTML y TeX, espacios de fondo, ActualText visible, modo optativo\n'
# Las macros que usa v5 deben reservar exactamente una caja de celda. El
# fondo puede solaparse 0,3pt para evitar juntas, sin cambiar el avance ni
# el alto lógico. No hacen falta fuentes externas ni compilar PDF/A.
{
  printf '%s\n' '\documentclass{article}' '\usepackage{xcolor}' '\pagestyle{empty}'
  cat <<'TEX'
\newlength{\MDGridCellWidth}\setlength{\MDGridCellWidth}{5pt}
\newlength{\MDGridCellHeight}\setlength{\MDGridCellHeight}{10pt}
\newcommand{\MDGridCellAlign}{r}
\newcommand{\MDGutterBox}[2]{\rule{3pt}{20pt}}
\newcommand{\MDWrapGutter}{\rule{3pt}{20pt}}
TEX
  sed -n '/^\\newcommand{\\MDGridCell}\[2\]/,/^% Fila de código:/p' latex/header.tex.in | sed '$d'
  sed -n '/^\\newcommand{\\MDAnsiGridSetup}/,/^\\def\\MDGridRowRest/p' latex/header.tex.in | sed '$d'
  cat <<'TEX'
\begin{document}
\setbox0=\hbox{\MDAnsiGridCell[2]{FFFFFF}{0000AA}{X}}
\ifdim\wd0=10pt\else\errmessage{ANSI: ancho de celda incorrecto}\fi
\ifdim\ht0=0pt\else\errmessage{ANSI: alto de celda incorrecto}\fi
\ifdim\dp0=0pt\else\errmessage{ANSI: profundidad de celda incorrecta}\fi
{\MDAnsiGridSetup
\setbox1=\hbox{\MDGutterBox{}{1}}\ifdim\ht1=0pt\else\errmessage{ANSI: alto del ancla}\fi
\ifdim\wd1=3pt\else\errmessage{ANSI: ancho del ancla}\fi}
\typeout{OK: cajas ANSI de ancho fijo y alto controlado por la rejilla}
\box0
\end{document}
TEX
} > "$tmp/ansi-cell.tex"
(cd "$tmp"; "${LUALATEX:-lualatex}" -interaction=nonstopmode -halt-on-error ansi-cell.tex > ansi-cell.out || { tail -40 ansi-cell.out; exit 1; })
grep -F 'OK: cajas ANSI de ancho fijo y alto controlado por la rejilla' "$tmp/ansi-cell.out"
