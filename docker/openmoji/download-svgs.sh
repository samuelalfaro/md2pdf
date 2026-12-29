#!/usr/bin/env bash
# Descarga los SVGs en color de OpenMoji desde el repo oficial.
# Uso: download-svgs.sh <directorio_destino> [codepoints...]
# Sin codepoints, descarga una lista curta de emojis comunes.
set -euo pipefail

DEST="$1"; shift || true
mkdir -p "$DEST"

BASE="https://raw.githubusercontent.com/hfg-gmuend/openmoji/master/color/svg"

# Emojis comunes: sonrisas, gestos, objetos, símbolos, animales, comida.
DEFAULT_CODEPOINTS="1F600 1F601 1F602 1F603 1F604 1F605 1F606 1F609 1F60A 1F60B 1F60E 1F60D 1F610 1F611 1F612 1F613 1F614 1F615 1F616 1F617 1F618 1F619 1F61A 1F61B 1F61C 1F61D 1F61E 1F61F 1F620 1F621 1F622 1F623 1F624 1F625 1F626 1F627 1F628 1F629 1F62A 1F62B 1F62C 1F62D 1F62E 1F62F"

CODEPOINTS=("$@")
if [ ${#CODEPOINTS[@]} -eq 0 ]; then
  CODEPOINTS=($DEFAULT_CODEPOINTS)
fi

for cp in "${CODEPOINTS[@]}"; do
  url="$BASE/$cp.svg"
  out="$DEST/$cp.svg"
  if [ -f "$out" ]; then
    echo "✓ $cp ya existe, saltando"
    continue
  fi
  echo "↓ $cp"
  curl -fsSL --retry 3 -o "$out" "$url" || { echo "  ✗ fallo $cp"; rm -f "$out"; }
done

echo "✓ SVGs en $DEST: $(ls "$DEST"/*.svg 2>/dev/null | wc -l) ficheros"
