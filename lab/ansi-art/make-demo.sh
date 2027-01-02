#!/usr/bin/env bash
# Genera el Markdown en stdout con caracteres ESC auténticos (no la cadena \e).
set -euo pipefail
sgr() { printf '\033[%sm' "$1"; }
row() { sgr '48;2;19;31;48;38;2;150;225;255'; printf ' %-48s ' "$1"; sgr 0; printf '\n'; }
printf '# ANSI art · terminal de papel\n\n```{.ascii-art .old-terminal}\n'
row '+----------------------------------------------+'
row '| MD2PDF  //  TERMINAL DE PAPEL                |'
row '+----------------------------------------------+'
sgr '48;2;19;31;48;38;2;150;225;255'; printf ' | '; sgr '92'; printf '* ONLINE'; sgr '38;2;150;225;255'; printf '  MOTOR:'; sgr '93'; printf ' ANSI SGR / PDF'; sgr '38;2;150;225;255'; printf '%13s | ' ''; sgr 0; printf '\n'
row '|                                              |'
sgr '48;2;19;31;48;38;2;150;225;255'; printf ' | COLOR:  '; for i in {40..47} {100..107}; do sgr "$i"; printf '  '; done; sgr '48;2;19;31;48;38;2;150;225;255'; printf '     | '; sgr 0; printf '\n'
sgr '48;2;19;31;48;38;2;150;225;255'; printf ' | RGB:    '; for i in {0..15}; do sgr "48;2;$((i * 17));$((255 - i * 17));170"; printf '  '; done; sgr '48;2;19;31;48;38;2;150;225;255'; printf '     | '; sgr 0; printf '\n'
row '|                                              |'
sgr '48;2;19;31;48;38;2;150;225;255'; printf ' | TRAZO:  '; sgr '96'; printf '+---+  '; sgr '93'; printf '+--+'; sgr '38;2;150;225;255'; printf '%25s | ' ''; sgr 0; printf '\n'
sgr '48;2;19;31;48;38;2;150;225;255'; printf ' |         '; sgr '96'; printf '| . |  '; sgr '93'; printf '|**|'; sgr '38;2;150;225;255'; printf '%25s | ' ''; sgr 0; printf '\n'
sgr '48;2;19;31;48;38;2;150;225;255'; printf ' |         '; sgr '96'; printf '+---+  '; sgr '93'; printf '+--+'; sgr '38;2;150;225;255'; printf '%25s | ' ''; sgr 0; printf '\n'
row '+----------------------------------------------+'
printf '```\n\nLa obra se dibuja con caracteres y fondos sólidos.\n'
