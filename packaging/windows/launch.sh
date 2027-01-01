#!/usr/bin/env bash
# Lanzador común instalado por Inno Setup. No instala ni actualiza dependencias.
set -euo pipefail
export LANG="${LANG:-C.UTF-8}" LC_ALL="${LC_ALL:-C.UTF-8}"
die() { printf 'ERROR: %s\n' "$*" >&2; exit 2; }
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) ;;
  *) die "Se necesita Git Bash (Windows nativo), no WSL." ;;
esac
command -v cygpath >/dev/null || die "No encuentro cygpath en Git Bash"
command -v perl >/dev/null || die "No encuentro Perl en Git Bash"
engine="${1:-doctor}"; shift || true
pause=0
if [[ "${1:-}" == --pause ]]; then pause=1; shift; fi
case "$engine" in v3|v5|doctor) ;; *) die "Motor desconocido: $engine";; esac

BIN="$(dirname "$(cygpath -m -a "${BASH_SOURCE[0]}")")"
APP="$(cygpath -m -a "$BIN/..")"
DATA="$(cygpath -m -a "${MD2PDF_DATA_DIR:-${LOCALAPPDATA:?Falta LOCALAPPDATA}/md2pdf}")"
CFG="$DATA/config/tools.conf"
declare -A conf=()
# Es un fichero de datos, no código de shell: no hacer source ni eval.
if [[ -f "$CFG" ]]; then
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    line="${line#$'\xef\xbb\xbf'}"
    [[ "$line" == *=* ]] || continue
    key="${line%%=*}"; value="${line#*=}"
    case "$key" in PANDOC|LUALATEX|CHROMIUM|QPDF|VERAPDF|FONTS|OPENMOJI) conf[$key]="$value";; esac
  done < "$CFG"
fi
resolve() {
  local key="$1" fallback="$2" value="${conf[$1]:-}"
  if [[ -n "$value" ]]; then
    value="$(cygpath -m -a "$value")"
    [[ -f "$value" ]] && printf '%s\n' "$value"
  else
    command -v "$fallback" 2>/dev/null || true
  fi
  return 0
}
pandoc_path="$(resolve PANDOC pandoc)"
latex_path="$(resolve LUALATEX lualatex)"
chromium_path="$(resolve CHROMIUM chromium)"
qpdf_path="$(resolve QPDF qpdf)"
vera_path="$(resolve VERAPDF verapdf)"
# Los scripts v5 actuales invocan pandoc/lualatex por nombre. Darles prioridad
# solo en el PATH del proceso; jamás modificar el PATH del usuario o sistema.
for tool in "$latex_path" "$pandoc_path" "$qpdf_path"; do
  [[ -n "$tool" ]] || continue
  directory="$(cygpath -u "$(dirname "$tool")")"
  export PATH="$directory:$PATH"
done
if [[ -n "$pandoc_path" ]]; then export PANDOC="${PANDOC:-$pandoc_path}"; fi
if [[ -n "$chromium_path" ]]; then export CHROMIUM="${CHROMIUM:-$chromium_path}"; fi
if [[ -n "$qpdf_path" ]]; then export QPDF="${QPDF:-$qpdf_path}"; fi
if [[ -n "$vera_path" ]]; then export VERAPDF="${VERAPDF:-$vera_path}"; fi

# Rutas mixtas C:/...: también se insertan en CSS/TeX/Lua, donde /c/... no
# se traduce con MSYS de forma automática. Mantener los overrides explícitos.
export MD_USER_FONTS_PATH="$(cygpath -m -a "${MD_USER_FONTS_PATH:-${conf[FONTS]:-$DATA/fonts}}")"
export OPENMOJI_IMG_DIR="$(cygpath -m -a "${OPENMOJI_IMG_DIR:-${conf[OPENMOJI]:-$DATA/openmoji-pdf-rgb}}")"
export MD_TMP_ROOT="$(cygpath -m -a "${MD_TMP_ROOT:-${TEMP:-$DATA/tmp}/md2pdf}")"
export MD_CHROMIUM_CSS_SOURCE="${MD_CHROMIUM_CSS_SOURCE:-$BIN/md2pdf-chromium.css}"
export MD2PDF_LUA_DIR="${MD2PDF_LUA_DIR:-$BIN/lua}"
# Conservamos los valores explícitos del usuario, aunque falte el recurso.
v3_color=0
[[ -f "$MD_USER_FONTS_PATH/OpenMoji-color-glyf_colr_0.ttf" ]] && v3_color=1
v5_color=0
if [[ -d "$OPENMOJI_IMG_DIR" ]] && [[ -n "$(find "$OPENMOJI_IMG_DIR" -maxdepth 1 -name '*.pdf' -print -quit)" ]]; then v5_color=1; fi
v3_qpdf=0; [[ -n "$qpdf_path" ]] && v3_qpdf=1

status() { if [[ -n "$2" ]]; then printf '%s: %s\n' "$1" "$2"; else printf '%s: NO ENCONTRADO\n' "$1"; fi; }
check_fonts() {
  # El CSS común declara todas las caras tipográficas; los dos scripts
  # conservan además sus comprobaciones estrictas de recursos.
  local color="$1" f missing=0
  local -a files
  [[ -f "$MD_CHROMIUM_CSS_SOURCE" ]] || { echo "  Falta CSS: $MD_CHROMIUM_CSS_SOURCE"; return 1; }
  mapfile -t files < <(sed -nE 's/.*url\("fonts\/([^"]+)"\).*/\1/p' "$MD_CHROMIUM_CSS_SOURCE" | sort -u)
  (( ${#files[@]} )) || { echo '  El CSS no declara fuentes locales'; return 1; }
  for f in "${files[@]}"; do
    if [[ "$color" == 0 && "$f" == OpenMoji-color-glyf_colr_0.ttf ]]; then f=OpenMoji-black-glyf.ttf; fi
    if [[ ! -f "$MD_USER_FONTS_PATH/$f" ]]; then
      printf '  Falta: %s\n' "$f"; missing=1
    fi
  done
  return "$missing"
}
doctor() {
  local need=0 font3=0 font5=0
  printf 'md2pdf Windows (Git Bash)\nConfiguración: %s\nFuentes: %s\nEmoji PDF: %s\nTemporales: %s\n' "$CFG" "$MD_USER_FONTS_PATH" "$OPENMOJI_IMG_DIR" "$MD_TMP_ROOT"
  status 'Pandoc' "$pandoc_path"; status 'LuaLaTeX (MiKTeX/TeX Live)' "$latex_path"
  status 'Chromium' "$chromium_path"; status 'QPDF (opcional excepto PDF/A-1 en color)' "$qpdf_path"
  status 'veraPDF (opcional cuando se integra)' "$vera_path"; status 'Java (opcional)' "$(command -v java || true)"
  printf 'v3: QPDF=%s, emoji color=%s (según recursos)\n' "$v3_qpdf" "$v3_color"
  printf 'v5: emoji color=%s (según recursos)\n' "$v5_color"
  echo 'Comprobación de fuentes v3:'; check_fonts "${MD_COLOR_EMOJI:-$v3_color}" || font3=1
  echo 'Comprobación de fuentes v5 (texto):'; check_fonts 0 || font5=1
  if [[ -n "$pandoc_path" && -n "$chromium_path" && "$font3" == 0 ]]; then
    echo 'v3: recursos localizados'; need=1
  fi
  if [[ -n "$pandoc_path" && -n "$latex_path" && "$font5" == 0 ]]; then
    echo 'v5: recursos localizados (faltaría una prueba real de compilación MiKTeX)'; need=1
  fi
  if [[ "$need" == 0 ]]; then echo 'Ningún motor listo: revisa las rutas y fuentes.'; return 2; fi
}
run_engine() {
  [[ $# -ge 1 && $# -le 2 ]] || { echo "Uso: md2pdf_$engine archivo.md [salida.pdf]"; return 2; }
  [[ -n "$pandoc_path" ]] || { echo 'No encuentro Pandoc; revisa tools.conf' >&2; return 2; }
  local args=() arg
  for arg in "$@"; do args+=("$(cygpath -m -a "$arg")"); done
  if [[ "$engine" == v3 ]]; then
    [[ -n "$chromium_path" ]] || { echo 'No encuentro Chromium; revisa tools.conf' >&2; return 2; }
    export MD_COLOR_EMOJI="${MD_COLOR_EMOJI:-$v3_color}"
    export MD_QPDF="${MD_QPDF:-$v3_qpdf}"
    [[ "$MD_QPDF" == 1 ]] || echo 'QPDF desactivado; PDF de Chromium sin postproceso.'
  else
    [[ -n "$latex_path" ]] || { echo 'No encuentro lualatex.exe; revisa tools.conf' >&2; return 2; }
    export MD_COLOR_EMOJI="${MD_COLOR_EMOJI:-$v5_color}"
  fi
  [[ "$MD_COLOR_EMOJI" == 1 ]] || echo 'Emoji en blanco y negro.'
  "$BASH" "$BIN/md2pdf_$engine.sh" "${args[@]}"
}
rc=0
if [[ "$engine" == doctor ]]; then doctor || rc=$?; else run_engine "$@" || rc=$?; fi
if [[ "$pause" == 1 ]]; then
  printf '\nCódigo de salida: %s. Pulsa Intro para cerrar... ' "$rc"
  read -r _ || true
fi
exit "$rc"
