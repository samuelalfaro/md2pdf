#!/usr/bin/env bash
# md2pdf_v3.sh — backend HTML5 / Chromium.
# Bash conserva la orquestación; Node actúa únicamente como puente hacia Chromium.
# Uso: md2pdf_v3.sh fichero.md [salida.pdf]

set -euo pipefail
export LANG="${LANG:-C.UTF-8}"
export LC_ALL="${LC_ALL:-C.UTF-8}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    MD_PLATFORM=windows
    : "${MD_TMP_ROOT:=/c/TMP}"
    : "${MD_USER_FONTS_PATH:=$(cygpath -m "${LOCALAPPDATA:-$HOME/AppData/Local}")/Microsoft/Windows/Fonts/}"
    : "${MD_CHROMIUM_JS_SOURCE:=C:/Trabajo/md2pdf-chromium.js}"
    : "${MD_CHROMIUM_CSS_SOURCE:=C:/Trabajo/md2pdf-chromium.css}"
    ;;
  *)
    MD_PLATFORM=linux
    : "${MD_TMP_ROOT:=${TMPDIR:-/tmp}}"
    : "${MD_USER_FONTS_PATH:=${XDG_DATA_HOME:-$HOME/.local/share}/md2pdf/fonts/}"
    : "${MD_CHROMIUM_JS_SOURCE:=${XDG_DATA_HOME:-$HOME/.local/share}/md2pdf/md2pdf-chromium.js}"
    : "${MD_CHROMIUM_CSS_SOURCE:=${XDG_DATA_HOME:-$HOME/.local/share}/md2pdf/md2pdf-chromium.css}"
    ;;
esac
MD_USER_FONTS_PATH="${MD_USER_FONTS_PATH%/}/"

DEBUG="${DEBUG:-1}"
VERBOSE="${VERBOSE:-0}"
SPINNER="${SPINNER:-1}"
PANDOC="${PANDOC:-pandoc}"
NODE="${NODE:-node}"
CHROMIUM="${CHROMIUM:-chromium}"

fail() { echo "❌ $*" >&2; exit 1; }
need_cmd() { command -v "$1" >/dev/null 2>&1 || fail "No encuentro el comando requerido: $1"; }
usage() { echo "Uso: $(basename "$0") fichero.md [salida.pdf]"; }

INPUT="${1:-}"
[[ -n "$INPUT" ]] || { usage; exit 1; }
[[ -f "$INPUT" ]] || fail "No existe el fichero: $INPUT"

need_cmd "$PANDOC"
need_cmd "$NODE"
need_cmd "$CHROMIUM"
[[ -f "$MD_CHROMIUM_CSS_SOURCE" ]] || fail "No encuentro el CSS: $MD_CHROMIUM_CSS_SOURCE"
[[ -f "$MD_CHROMIUM_JS_SOURCE" ]] || fail "No encuentro el JS: $MD_CHROMIUM_JS_SOURCE"

INPUT_ABS="$(cd "$(dirname "$INPUT")" && pwd)/$(basename "$INPUT")"
OUT_DIR="$(dirname "$INPUT_ABS")"
BASE="$(basename "$INPUT_ABS")"
BASE="${BASE%.*}"
BASE_SAFE="$(printf '%s' "$BASE" | tr -c '[:alnum:]_.-' '_')"
TS="$(date +%Y%m%d_%H%M%S)"

mkdir -p "$MD_TMP_ROOT"
TMPDIR="${MD_TMP_ROOT%/}/md2pdf-${TS}-${BASE_SAFE}-$$"
mkdir -p "$TMPDIR/fonts"
LOG_FILE="$TMPDIR/pipeline.log"
HTML="$TMPDIR/${BASE}.html"
GENERATED_PDF="$TMPDIR/${BASE}.pdf"
OUT_PDF="$OUT_DIR/${BASE}.pdf"

# Segundo parámetro opcional: nombre (o ruta) del PDF resultante.
# Sin extensión .pdf se la añade; las rutas relativas lo son al directorio actual.
if [ -n "${2:-}" ]; then
  OUT_PDF="$2"
  case "$OUT_PDF" in *.pdf|*.PDF) ;; *) OUT_PDF="${OUT_PDF}.pdf" ;; esac
  mkdir -p "$(dirname "$OUT_PDF")"
  OUT_PDF="$(cd "$(dirname "$OUT_PDF")" && pwd)/$(basename "$OUT_PDF")"
fi
CHROMIUM_CSS="$TMPDIR/md2pdf-chromium.css"
CHROMIUM_JS="$TMPDIR/md2pdf-chromium.js"
: > "$LOG_FILE"

cleanup() {
  if [[ "$DEBUG" -eq 0 ]]; then
    rm -rf "$TMPDIR"
  else
    echo
    echo "⚪ DEBUG=1"
    echo "Temporales conservados en: $TMPDIR"
    echo "Log completo: $LOG_FILE"
  fi
}
trap cleanup EXIT

# El CSS declara los nombres concretos de los ficheros. Se extraen de ahí
# para que la lista de recursos no tenga una segunda fuente de verdad.
mapfile -t FONT_FILES < <(sed -nE 's/.*url\("fonts\/([^"]+)"\).*/\1/p' "$MD_CHROMIUM_CSS_SOURCE" | sort -u)
((${#FONT_FILES[@]} > 0)) || fail "El CSS no declara fuentes locales: $MD_CHROMIUM_CSS_SOURCE"
MISSING=()
for file in "${FONT_FILES[@]}"; do
  if [[ -f "$MD_USER_FONTS_PATH$file" ]]; then
    cp "$MD_USER_FONTS_PATH$file" "$TMPDIR/fonts/$file"
  else
    MISSING+=("$MD_USER_FONTS_PATH$file")
  fi
done
if ((${#MISSING[@]})); then
  printf '❌ Faltan fuentes requeridas por el CSS:\n' >&2
  printf '   %s\n' "${MISSING[@]}" >&2
  exit 1
fi
cp "$MD_CHROMIUM_CSS_SOURCE" "$CHROMIUM_CSS"
cp "$MD_CHROMIUM_JS_SOURCE" "$CHROMIUM_JS"

STEP_TOTAL_SECONDS=0
PIPELINE_START_SECONDS=$SECONDS
run_step() {
  local label="$1"; shift
  local start=$SECONDS elapsed status pid i spinner_char
  local spinner='◐◒◑◓' spinner_len=4
  {
    echo
    echo "===== $label ====="
    date '+Inicio: %Y-%m-%d %H:%M:%S'
  } >> "$LOG_FILE"
  start=$SECONDS
  if [[ "$VERBOSE" -eq 1 ]]; then
    echo "▷ $label"
    set +e
    "$@" 2>&1 | tee -a "$LOG_FILE"
    status=${PIPESTATUS[0]}
    set -e
  else
    "$@" >> "$LOG_FILE" 2>&1 &
    pid=$!; i=0
    if [[ "$SPINNER" -eq 1 && -t 1 ]]; then
      while kill -0 "$pid" 2>/dev/null; do
        spinner_char="${spinner:$((i % spinner_len)):1}"
        printf '\r %s %s... %ss' "$spinner_char" "$label" "$((SECONDS-start))"
        ((i+=1)); sleep 0.2
      done
    else
      printf '… %s...\n' "$label"
    fi
    set +e; wait "$pid"; status=$?; set -e
    [[ "$SPINNER" -ne 1 || ! -t 1 ]] || printf '\r'
  fi
  elapsed=$((SECONDS-start)); STEP_TOTAL_SECONDS=$((STEP_TOTAL_SECONDS+elapsed))
  if [[ "$status" -ne 0 ]]; then
    echo "❌ $label falló en ${elapsed}s. Código: $status" >&2
    echo "Log: $LOG_FILE" >&2
    tail -n 100 "$LOG_FILE" >&2 || true
    return "$status"
  fi
  echo "✅ $label en ${elapsed}s"
}

markdown_to_HTML5() {
  "$PANDOC" \
  --from='markdown+definition_lists+fenced_code_blocks+backtick_code_blocks+smart' \
  --to=html5 --standalone \
  --css="$CHROMIUM_CSS" \
  --metadata "title=$BASE" \
  --output="$HTML" "$INPUT_ABS"
}

HTML5_to_PDF() {
  "$NODE" "$CHROMIUM_JS" "$HTML" "$GENERATED_PDF" "$CHROMIUM"
}

# Diagnóstico de configuración al log, sin convertirlo en una etapa del pipeline.
{
  echo "===== CONFIG ====="
  echo "Platform=$MD_PLATFORM"
  echo "Input=$INPUT_ABS"
  echo "Output=$OUT_PDF"
  echo "CSS=$CHROMIUM_CSS"
  echo "JS=$CHROMIUM_JS"
  echo "Font directory=$TMPDIR/fonts"
  printf 'Fonts:\n'; printf '  %s\n' "${FONT_FILES[@]}"
} >> "$LOG_FILE"

echo "Generando PDF: $OUT_PDF"

run_step "Markdown → HTML5" markdown_to_HTML5
run_step "HTML5 → PDF" HTML5_to_PDF

[[ -s "$GENERATED_PDF" ]] || fail "Chromium no ha generado un PDF válido: $GENERATED_PDF"
mv -f "$GENERATED_PDF" "$OUT_PDF"
echo "🕑 Tiempo total: $((SECONDS-PIPELINE_START_SECONDS))s"
echo "🆗 PDF generado: $OUT_PDF"
