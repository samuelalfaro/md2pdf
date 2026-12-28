#!/usr/bin/env bash
# openmoji-sin-grupo.sh — regenera una carpeta de PDF de OpenMoji sin el grupo de transparencia de página.
#
# Por qué: PDF/A-1 prohíbe los grupos de transparencia en los XObject de formulario (ISO 19005-1, 6.4) y
# LuaTeX copia el /Group de la página de cada PDF incluido. Los PDF de OpenMoji lo traen (resto del generador,
# Cairo) aunque sean rellenos planos. Con la carpeta regenerada, md2pdf_v5.sh ya no necesita el parche de
# copy_emoji_assets ni qpdf.
#
# Uso:  tools/openmoji-sin-grupo.sh CARPETA_ORIGEN CARPETA_DESTINO
#   Procesa todos los *.pdf de CARPETA_ORIGEN (sin entrar en subcarpetas) y escribe el resultado en
#   CARPETA_DESTINO, que se crea si no existe. No toca el origen. Sale con error si algún PDF conserva el grupo.
#
# Requiere qpdf. Es una herramienta de un solo uso: la dependencia no pasa al script principal.
# El grupo no se borra, se renombra (/Group -> /Grxxp, misma longitud): así los desplazamientos del PDF no cambian.

set -u

IN="${1:-}"; OUT="${2:-}"
[ -d "$IN" ] && [ -n "$OUT" ] || { echo "Uso: $0 CARPETA_ORIGEN CARPETA_DESTINO" >&2; exit 2; }
command -v qpdf >/dev/null 2>&1 || { echo "Falta qpdf" >&2; exit 2; }
mkdir -p "$OUT" || exit 2
[ "$(cd "$IN" && pwd)" != "$(cd "$OUT" && pwd)" ] || { echo "El destino no puede ser el origen" >&2; exit 2; }

tiene_grupo() {  # 0 si el PDF aún tiene una clave /Group (la renombrada, /Grxxp, queda inerte y no cuenta)
  qpdf --qdf --object-streams=disable "$1" - 2>/dev/null | LC_ALL=C grep -aq '/Group'
}

total=0; cambiados=0; igual=0; fallos=0
tmp="$(mktemp -d)" || exit 2
trap 'rm -rf "$tmp"' EXIT

for src in "$IN"/*.pdf; do
  [ -e "$src" ] || { echo "No hay PDF en $IN" >&2; exit 2; }
  total=$((total + 1))
  name="$(basename "$src")"
  dst="$OUT/$name"

  if ! tiene_grupo "$src"; then
    cp "$src" "$dst"; igual=$((igual + 1)); continue
  fi

  # Los PDF de OpenMoji llevan flujos de objetos: se descomprime la estructura, se renombra la clave
  # y se vuelve a empaquetar (los flujos de contenido se conservan tal cual).
  if qpdf --object-streams=disable --stream-data=preserve "$src" "$tmp/plain.pdf" \
     && LC_ALL=C sed 's#/Group#/Grxxp#g' "$tmp/plain.pdf" > "$tmp/fix.pdf" \
     && qpdf --object-streams=generate --stream-data=preserve "$tmp/fix.pdf" "$dst" \
     && ! tiene_grupo "$dst"; then
    cambiados=$((cambiados + 1))
  else
    echo "FALLO: $name" >&2; rm -f "$dst"; fallos=$((fallos + 1))
  fi
done

echo "PDF procesados: $total | sin grupo (ya limpios, copiados): $igual | corregidos: $cambiados | fallos: $fallos"
[ "$fallos" -eq 0 ]
