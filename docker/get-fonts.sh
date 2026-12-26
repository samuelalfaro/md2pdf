#!/usr/bin/env bash
# Descarga las fuentes de docker/fonts.txt y las deja en el directorio destino.
# Uso: get-fonts.sh fonts.txt destino
# Con FONTS_UNPINNED=1 acepta hashes TODO (los imprime para copiarlos al fichero).
set -euo pipefail
LIST="$1"; DEST="$2"
mkdir -p "$DEST"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
bad=0
while IFS='|' read -r url sha files; do
  url="$(echo "$url" | xargs)"; sha="$(echo "$sha" | xargs)"; files="$(echo "$files" | xargs)"
  [[ -z "$url" || "$url" == \#* ]] && continue
  f="$WORK/$(basename "$url")"
  echo "↓ $url"
  curl -fsSL --retry 3 -o "$f" "$url"
  real="$(sha256sum "$f" | cut -d' ' -f1)"
  if [[ "$sha" == "TODO" ]]; then
    echo "  sha256 calculado: $real"
    [[ "${FONTS_UNPINNED:-0}" == "1" ]] || { echo "  ✗ hash sin fijar (usa FONTS_UNPINNED=1 solo para obtenerlo)"; bad=1; continue; }
  elif [[ "$sha" != "$real" ]]; then
    echo "  ✗ hash distinto. Esperado $sha, obtenido $real"; bad=1; continue
  fi
  if [[ "$f" == *.zip ]]; then
    x="$WORK/x_$(basename "$f" .zip)"; mkdir -p "$x"; unzip -q "$f" -d "$x"
    for name in $files; do
      src="$(find "$x" -type f -name "$name" | head -n1)"
      [[ -n "$src" ]] || { echo "  ✗ no está $name en el zip"; bad=1; continue; }
      cp "$src" "$DEST/$name"
    done
  else
    cp "$f" "$DEST/$files"
  fi
done < "$LIST"
(( bad == 0 )) || { echo "Descarga de fuentes incompleta"; exit 1; }
echo "✓ Fuentes en $DEST: $(ls "$DEST" | wc -l) ficheros"
