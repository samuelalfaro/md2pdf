#!/usr/bin/env bash
# Ejecutar desde la raíz de md2pdf. Necesita LuaLaTeX, pdftotext, qpdf y las fuentes
# (MD_USER_FONTS_PATH). Toda nota al pie debe llegar al PDF, esté donde esté su marca.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/notas.md" <<'MD'
# Uno *con énfasis*[^h1] y `código`

Texto[^p].

## Dos[^h2]

### Tres [enlace[^h3]](https://example.org)

#### Cuatro^[NOTA-h4]

##### Cinco[^h5]

###### Seis ] raro[^h6]

| Cabecera[^th] | Otra |
|---|---|
| a | b[^td] |

Table: Leyenda[^tl]

| Cabecera[^ch] | Otra |
|---|---|
| a | b[^cd] |

> Cita[^q]

- Lista[^li]

[^h1]: NOTA-h1 Primer párrafo.

    NOTA-h1b Segundo párrafo.
[^h2]: NOTA-h2 con código:

        x = "NOTA-h2b"

[^h3]: NOTA-h3
[^h5]: NOTA-h5
[^h6]: NOTA-h6
[^p]: NOTA-p
[^th]: NOTA-th
[^td]: NOTA-td
[^tl]: NOTA-tl
[^ch]: NOTA-ch
[^cd]: NOTA-cd
[^q]: NOTA-q
[^li]: NOTA-li
MD
notes=(h1 h1b h2 h2b h3 h4 h5 h6 p th td tl ch cd q li)
for policy in resilient off; do
  if [[ $policy == off ]]; then
    # Sin leyenda no queda ninguna tabla larga: Pandoc no carga footnotehyper.
    sed -i '/^Table:/d; /^\[^tl\]:/d' "$tmp/notas.md"
    notes=("${notes[@]/tl}")
  fi
  MD_COLOR_EMOJI=0 MD_FONT_FALLBACK_POLICY=$policy MD_RUNNING_MARKS=1 \
    ./md2pdf_v5.sh "$tmp/notas.md" > "$tmp/log" 2>&1 || { cat "$tmp/log"; exit 1; }
  pdftotext -layout "$tmp/notas.pdf" "$tmp/notas.txt"
  for note in ${notes[@]}; do
    n=$(grep -cwF "NOTA-$note" "$tmp/notas.txt") || true
    [[ "$n" == 1 ]] || { echo "FALLO ($policy): la nota $note aparece $n veces"; exit 1; }
  done
  qpdf --json --json-key=outlines "$tmp/notas.pdf" > "$tmp/marcadores"
  ! grep -q 'NOTA-' "$tmp/marcadores" || { echo "FALLO ($policy): hay notas en los marcadores"; exit 1; }
  if [[ $policy == resilient ]]; then
    grep -qF '"Uno con énfasis y código"' "$tmp/marcadores" || { echo "FALLO: marcador incompleto"; exit 1; }
  fi
  rm "$tmp/notas.pdf"
done
echo "OK: todas las notas al pie llegan al PDF, también las de títulos y tablas"
