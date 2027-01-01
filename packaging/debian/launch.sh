#!/usr/bin/env bash
# Lanzador común de los paquetes Debian. No modifica la configuración global.
set -euo pipefail
case "$(basename "$0")" in
  md2pdf_v3|md2pdf_v3.sh) engine=v3 ;;
  md2pdf|md2pdf_v5|md2pdf_v5.sh) engine=v5 ;;
  *) echo "Motor desconocido: $0" >&2; exit 2 ;;
esac
lib="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
prefix="$(cd "$lib/../.." && pwd)"
share="$prefix/share/md2pdf"
user_data="${XDG_DATA_HOME:-${HOME:-/tmp}/.local/share}/md2pdf"
# Mantener la carpeta privada ya configurada si existe; el paquete de
# recursos es opcional, de modo que no se sobreescriben fuentes particulares.
if [[ -f "$user_data/fonts/FiraSans-Book.ttf" || ! -d "$share/fonts" ]]; then
  font_dir="$user_data/fonts"
else
  font_dir="$share/fonts"
fi
has_pdfs() {
  [[ -d "$1" ]] && [[ -n "$(find "$1" -maxdepth 1 -type f -name '*.pdf' -print -quit)" ]]
}
if has_pdfs "$user_data/openmoji-pdf-rgb" || [[ ! -d "$share/openmoji-pdf-rgb" ]]; then
  emoji_dir="$user_data/openmoji-pdf-rgb"
else
  emoji_dir="$share/openmoji-pdf-rgb"
fi
export MD_USER_FONTS_PATH="${MD_USER_FONTS_PATH:-$font_dir}"
export OPENMOJI_IMG_DIR="${OPENMOJI_IMG_DIR:-$emoji_dir}"
export MD_CHROMIUM_CSS_SOURCE="${MD_CHROMIUM_CSS_SOURCE:-$share/md2pdf-chromium.css}"
export MD2PDF_LUA_DIR="${MD2PDF_LUA_DIR:-$share/lua}"
# Como en el instalador Windows, si no está la infraestructura de color
# se informa y se usa Black. Una elección expresa del usuario manda.
if [[ -z "${MD_COLOR_EMOJI+x}" ]]; then
  MD_COLOR_EMOJI=0
  if { [[ "$engine" == v3 ]] && [[ -f "$MD_USER_FONTS_PATH/OpenMoji-color-glyf_colr_0.ttf" ]]; } ||
     { [[ "$engine" == v5 ]] && has_pdfs "$OPENMOJI_IMG_DIR"; }; then
    MD_COLOR_EMOJI=1
  else
    echo "Emoji en blanco y negro (recursos de color no instalados)."
  fi
  export MD_COLOR_EMOJI
fi
exec "$lib/md2pdf_$engine.sh" "$@"
