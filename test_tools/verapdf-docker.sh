#!/usr/bin/env bash
# Lanzador de prueba para reutilizar la imagen local que ya usa el proyecto.
# Sin instalar Java, descargar imágenes ni modificar el Dockerfile.
# Invocación: VERAPDF="$PWD/test_tools/verapdf-docker.sh" MD_VERAPDF=1 ./md2pdf_v5.sh ...
set -euo pipefail
(( $# >= 1 )) || { echo "Se esperaba el PDF como último argumento" >&2; exit 2; }
pdf="${!#}"
[[ -f "$pdf" ]] || { echo "No existe el PDF: $pdf" >&2; exit 2; }
pdf="$(cd "$(dirname "$pdf")" && pwd)/$(basename "$pdf")"
# Montar únicamente el documento a validar, no su directorio completo.
# exec conserva exactamente el estado de salida del validador.
exec docker run --rm --pull=never --network=none \
  --volume "$pdf:/data/document.pdf:ro" verapdf/cli:latest \
  "${@:1:$#-1}" /data/document.pdf
