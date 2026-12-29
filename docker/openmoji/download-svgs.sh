#!/usr/bin/env bash
# Descarga los SVGs en color de OpenMoji desde la release oficial (ZIP único).
# Uso: download-svgs.sh <directorio_destino> [codepoints...]
# Sin codepoints, extrae una lista curta de emojis comunes.
# Descarga un solo ZIP, verifica SHA256 y extrae los SVGsRequested.
set -euo pipefail

DEST="$1"; shift || true
mkdir -p "$DEST"

ZIP_URL="https://github.com/hfg-gmuend/openmoji/releases/download/17.0.0/openmoji-svg-color.zip"
ZIP_SHA256="59b0cd9f6fe033818fc02585cea42bea9fba5d68a4d3a3639bfe5d5cc3805689"

# Emojis comunes: sonrisas, gestos, objetos, símbolos.
DEFAULT_CODEPOINTS="1F600 1F601 1F602 1F603 1F604 1F605 1F606 1F609 1F60A 1F60B 1F60E 1F60D 1F610 1F611 1F612 1F613 1F614 1F615 1F616 1F617 1F618 1F619 1F61A 1F61B 1F61C 1F61D 1F61E 1F61F 1F620 1F621 1F622 1F623 1F624 1F625 1F626 1F627 1F628 1F629 1F62A 1F62B 1F62C 1F62D 1F62E 1F62F"

CODEPOINTS=("$@")
if [ ${#CODEPOINTS[@]} -eq 0 ]; then
  CODEPOINTS=($DEFAULT_CODEPOINTS)
fi

WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
ZIP="$WORK/openmoji-svg-color.zip"

echo "↓ Descargando OpenMoji SVG color (ZIP único)..."
curl -fsSL --retry 3 -o "$ZIP" "$ZIP_URL"

echo "✓ Verificando SHA256..."
real="$(sha256sum "$ZIP" | cut -d' ' -f1)"
if [ "$real" != "$ZIP_SHA256" ]; then
  echo "  ✗ Hash distinto. Esperado $ZIP_SHA256, obtenido $real" >&2
  exit 1
fi
echo "  ✓ Hash correcto: $real"

echo "✓ Extrayendo SVGs solicitados..."
extracted=0
for cp in "${CODEPOINTS[@]}"; do
  # Buscar el SVG que empiece por el codepoint (puede tener sufijos como -1F3FB).
  match=$(unzip -Z1 "$ZIP" | grep -E "^${cp}([-.]|$)" | head -n1 || true)
  if [ -z "$match" ]; then
    echo "  ⚠ No encontrado: $cp"
    continue
  fi
  unzip -p "$ZIP" "$match" > "$DEST/$match"
  echo "  ✓ $match"
  extracted=$((extracted + 1))
done

echo "✓ SVGs extraídos en $DEST: $extracted ficheros"
