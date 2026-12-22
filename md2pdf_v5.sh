#!/usr/bin/env bash
# md2pdf-v5.sh — Temporales centralizados.
#
# Uso:
#   ./md2pdf_v5.sh fichero.md [salida.pdf]
#
# Variables:
#   DEBUG=1                    conserva temporales; por defecto 1.
#   VERBOSE=1                  muestra logs en vivo; por defecto 0.
#   MD_TMP_ROOT=...            raíz de temporales; por defecto /c/TMP (Git Bash) o $TMPDIR|/tmp (Linux).
#   MD_USER_FONTS_PATH=...     fuentes; por defecto ~/.local/share/md2pdf/fonts/ (Linux) o fuentes de usuario de Windows.
#   OPENMOJI_IMG_DIR=...       PDFs OpenMoji; por defecto ~/.local/share/md2pdf/openmoji-pdf-rgb (Linux).
#   MD_CODE_SMART_BREAKS=1     cortes de página en .grid por línea en blanco (0 = como v2).
#   MD_BREAK_BASE=300          penalización entre filas de un mismo párrafo.
#   MD_BREAK_BOX=5000          penalización entre filas con trazos de caja.
#   PDF_A_MODE=1               activa pdfx PDF/A-2u; por defecto 1.
#   PDF_A_STANDARD=a-2u        estándar pdfx; por defecto a-2u.
#   PDF_A_LANG=es-ES           idioma XMP; por defecto es-ES.
#   PANDOC_GEOMETRY=margin=2.5cm
#   PANDOC_PAPERSIZE=a4
#   PANDOC_DOCUMENTCLASS=scrartcl
#
#   MD_USER_FONTS_PATH=...
#   MD_MAIN_FONT_NAME=Fira Sans
#   MD_MAIN_FONT_REGULAR_FILE=FiraSans-Regular.ttf
#   MD_MAIN_FONT_BOLD_FILE=FiraSans-Medium.ttf
#   MD_MAIN_FONT_ITALIC_FILE=FiraSans-LightItalic.ttf
#   MD_MAIN_FONT_BOLDITALIC_FILE=FiraSans-SemiBoldItalic.ttf
#   MD_MONO_FONT_NAME=UnifontExMono
#   MD_MONO_FONT_REGULAR_FILE=UnifontExMono.ttf
#   MD_FALLBACK_FONT_NAME=Unifont
#   MD_FALLBACK_FONT_FILE=unifont-17.0.04.otf
#
# Bloques:
#   ```{.terminal}  aliases: console/output/shell/session
#   ```{.grid}      aliases: textgrid/screen
#
# Nota: emoji color vectorial OpenMoji/PDF opcional con ActualText;
# sólo promociona clusters seleccionados por emojifont y nunca code/grid.

set -euo pipefail
export LANG="${LANG:-C.UTF-8}"
export LC_ALL="${LC_ALL:-C.UTF-8}"

# --- Rutas dependientes del sistema ---------------------------------------
# Cada variable sigue pudiendo sobrescribirse desde el entorno.
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    MD_PLATFORM=windows
    : "${MD_TMP_ROOT:=/c/TMP}"
    : "${MD_USER_FONTS_PATH:=$(cygpath -m "${LOCALAPPDATA:-$HOME/AppData/Local}")/Microsoft/Windows/Fonts/}"
    : "${OPENMOJI_IMG_DIR:=C:/Trabajo/openmoji-pdf-rgb}"
    ;;
  *)
    MD_PLATFORM=linux
    : "${MD_TMP_ROOT:=${TMPDIR:-/tmp}}"
    : "${MD_USER_FONTS_PATH:=${XDG_DATA_HOME:-$HOME/.local/share}/md2pdf/fonts/}"
    : "${OPENMOJI_IMG_DIR:=${XDG_DATA_HOME:-$HOME/.local/share}/md2pdf/openmoji-pdf-rgb}"
    ;;
esac
# El TeX concatena \MDUserFontsPath{} + fichero: la barra final es obligatoria.
MD_USER_FONTS_PATH="${MD_USER_FONTS_PATH%/}/"
export MD_PLATFORM MD_TMP_ROOT MD_USER_FONTS_PATH OPENMOJI_IMG_DIR
# ---------------------------------------------------------------------------

DEBUG="${DEBUG:-1}"
SPINNER="${SPINNER:-1}"
VERBOSE="${VERBOSE:-0}"

PDF_A_MODE="${PDF_A_MODE:-1}"
PDF_A_STANDARD="${PDF_A_STANDARD:-a-2u}"
PDF_A_LANG="${PDF_A_LANG:-es-ES}"

PANDOC_GEOMETRY="${PANDOC_GEOMETRY:-margin=2.5cm}"
PANDOC_PAPERSIZE="${PANDOC_PAPERSIZE:-a4}"
PANDOC_DOCUMENTCLASS="${PANDOC_DOCUMENTCLASS:-scrartcl}"

MD_MAIN_FONT_NAME="${MD_MAIN_FONT_NAME:-Fira Sans}"
MD_MAIN_FONT_REGULAR_FILE="${MD_MAIN_FONT_REGULAR_FILE:-FiraSans-Book.ttf}"
MD_MAIN_FONT_ITALIC_FILE="${MD_MAIN_FONT_ITALIC_FILE:-FiraSans-BookItalic.ttf}"
MD_MAIN_FONT_BOLD_FILE="${MD_MAIN_FONT_BOLD_FILE:-FiraSans-Medium.ttf}"
MD_MAIN_FONT_BOLDITALIC_FILE="${MD_MAIN_FONT_BOLDITALIC_FILE:-FiraSans-SemiBoldItalic.ttf}"

# Header/heading font: Abyssinica SIL por defecto.
# Abyssinica normalmente sólo trae regular; reutilizamos el mismo fichero para B/I/BI.
MD_HEADER_FONT_NAME="${MD_HEADER_FONT_NAME:-Abyssinica SIL}"
MD_HEADER_FONT_FILE="${MD_HEADER_FONT_FILE:-AbyssinicaSIL-Regular.ttf}"
MD_HEADER_FONT_REGULAR_FILE="${MD_HEADER_FONT_REGULAR_FILE:-${MD_HEADER_FONT_FILE}}"
MD_HEADER_FONT_BOLD_FILE="${MD_HEADER_FONT_BOLD_FILE:-${MD_HEADER_FONT_FILE}}"
MD_HEADER_FONT_ITALIC_FILE="${MD_HEADER_FONT_ITALIC_FILE:-${MD_HEADER_FONT_FILE}}"
MD_HEADER_FONT_BOLDITALIC_FILE="${MD_HEADER_FONT_BOLDITALIC_FILE:-${MD_HEADER_FONT_FILE}}"

# Header roles: cada nivel H1..H6 tiene su propia familia lógica completa.
# Los impares usan Abyssinica por defecto; si sólo hay un fichero, se reutiliza para B/I/BI.
# Los pares usan Fira con salto contextual regular -> bold por nivel:
#   H2: 300 -> 500, H4: 400 -> 600, H6: 600 -> 800.
MD_H1_FONT_NAME="${MD_H1_FONT_NAME:-${MD_HEADER_FONT_NAME}}"
MD_H1_FONT_REGULAR_FILE="${MD_H1_FONT_REGULAR_FILE:-${MD_HEADER_FONT_REGULAR_FILE}}"
MD_H1_FONT_ITALIC_FILE="${MD_H1_FONT_ITALIC_FILE:-${MD_HEADER_FONT_ITALIC_FILE}}"
MD_H1_FONT_BOLD_FILE="${MD_H1_FONT_BOLD_FILE:-${MD_HEADER_FONT_BOLD_FILE}}"
MD_H1_FONT_BOLDITALIC_FILE="${MD_H1_FONT_BOLDITALIC_FILE:-${MD_HEADER_FONT_BOLDITALIC_FILE}}"
MD_H1_SIZE="${MD_H1_SIZE:-22pt}"
MD_H1_BASELINE="${MD_H1_BASELINE:-26pt}"
MD_H1_BEFORESKIP="${MD_H1_BEFORESKIP:-17pt}"
MD_H1_AFTERSKIP="${MD_H1_AFTERSKIP:-7pt}"
MD_H1_FONT_TRACKING="${MD_H1_FONT_TRACKING:--1}"
MD_H1_WORD_SPACE="${MD_H1_WORD_SPACE:-1.1}"

MD_H2_FONT_NAME="${MD_H2_FONT_NAME:-Fira Sans}"
MD_H2_FONT_REGULAR_FILE="${MD_H2_FONT_REGULAR_FILE:-FiraSans-ExtraLight.ttf}"
MD_H2_FONT_ITALIC_FILE="${MD_H2_FONT_ITALIC_FILE:-FiraSans-ExtraLightItalic.ttf}"
MD_H2_FONT_BOLD_FILE="${MD_H2_FONT_BOLD_FILE:-FiraSans-Book.ttf}"
MD_H2_FONT_BOLDITALIC_FILE="${MD_H2_FONT_BOLDITALIC_FILE:-FiraSans-Italic.ttf}"
MD_H2_SIZE="${MD_H2_SIZE:-18pt}"
MD_H2_BASELINE="${MD_H2_BASELINE:-19pt}"
MD_H2_BEFORESKIP="${MD_H2_BEFORESKIP:-13pt}"
MD_H2_AFTERSKIP="${MD_H2_AFTERSKIP:-4pt}"
MD_H2_FONT_TRACKING="${MD_H2_FONT_TRACKING:--3.5}"
MD_H2_WORD_SPACE="${MD_H2_WORD_SPACE:-1.7}"

MD_H3_FONT_NAME="${MD_H3_FONT_NAME:-${MD_HEADER_FONT_NAME}}"
MD_H3_FONT_REGULAR_FILE="${MD_H3_FONT_REGULAR_FILE:-${MD_HEADER_FONT_REGULAR_FILE}}"
MD_H3_FONT_ITALIC_FILE="${MD_H3_FONT_ITALIC_FILE:-${MD_HEADER_FONT_ITALIC_FILE}}"
MD_H3_FONT_BOLD_FILE="${MD_H3_FONT_BOLD_FILE:-${MD_HEADER_FONT_BOLD_FILE}}"
MD_H3_FONT_BOLDITALIC_FILE="${MD_H3_FONT_BOLDITALIC_FILE:-${MD_HEADER_FONT_BOLDITALIC_FILE}}"
MD_H3_SIZE="${MD_H3_SIZE:-15pt}"
MD_H3_BASELINE="${MD_H3_BASELINE:-19pt}"
MD_H3_BEFORESKIP="${MD_H3_BEFORESKIP:-9pt}"
MD_H3_AFTERSKIP="${MD_H3_AFTERSKIP:-4pt}"
MD_H3_FONT_TRACKING="${MD_H3_FONT_TRACKING:--1}"
MD_H3_WORD_SPACE="${MD_H3_WORD_SPACE:-0.95}"

MD_H4_FONT_NAME="${MD_H4_FONT_NAME:-Fira Sans}"
MD_H4_FONT_REGULAR_FILE="${MD_H4_FONT_REGULAR_FILE:-FiraSans-Regular.ttf}"
MD_H4_FONT_ITALIC_FILE="${MD_H4_FONT_ITALIC_FILE:-FiraSans-BookItalic.ttf}"
MD_H4_FONT_BOLD_FILE="${MD_H4_FONT_BOLD_FILE:-FiraSans-SemiBold.ttf}"
MD_H4_FONT_BOLDITALIC_FILE="${MD_H4_FONT_BOLDITALIC_FILE:-FiraSans-BoldItalic.ttf}"
MD_H4_SIZE="${MD_H4_SIZE:-14pt}"
MD_H4_BASELINE="${MD_H4_BASELINE:-16pt}"
MD_H4_BEFORESKIP="${MD_H4_BEFORESKIP:-6pt}"
MD_H4_AFTERSKIP="${MD_H4_AFTERSKIP:-3pt}"
MD_H4_FONT_TRACKING="${MD_H4_FONT_TRACKING:-1}"
MD_H4_WORD_SPACE="${MD_H4_WORD_SPACE:-1.0}"

MD_H5_FONT_NAME="${MD_H5_FONT_NAME:-${MD_HEADER_FONT_NAME}}"
MD_H5_FONT_REGULAR_FILE="${MD_H5_FONT_REGULAR_FILE:-${MD_HEADER_FONT_REGULAR_FILE}}"
MD_H5_FONT_ITALIC_FILE="${MD_H5_FONT_ITALIC_FILE:-${MD_HEADER_FONT_ITALIC_FILE}}"
MD_H5_FONT_BOLD_FILE="${MD_H5_FONT_BOLD_FILE:-${MD_HEADER_FONT_BOLD_FILE}}"
MD_H5_FONT_BOLDITALIC_FILE="${MD_H5_FONT_BOLDITALIC_FILE:-${MD_HEADER_FONT_BOLDITALIC_FILE}}"
MD_H5_SIZE="${MD_H5_SIZE:-12pt}"
MD_H5_BASELINE="${MD_H5_BASELINE:-16pt}"
MD_H5_BEFORESKIP="${MD_H5_BEFORESKIP:-6pt}"
MD_H5_AFTERSKIP="${MD_H5_AFTERSKIP:-2pt}"
MD_H5_FONT_TRACKING="${MD_H5_FONT_TRACKING:-0}"
MD_H5_WORD_SPACE="${MD_H5_WORD_SPACE:-0.97}"

MD_H6_FONT_NAME="${MD_H6_FONT_NAME:-Fira Sans}"
MD_H6_FONT_REGULAR_FILE="${MD_H6_FONT_REGULAR_FILE:-FiraSans-ExtraBold.ttf}"
MD_H6_FONT_ITALIC_FILE="${MD_H6_FONT_ITALIC_FILE:-FiraSans-BoldItalic.ttf}"
MD_H6_FONT_BOLD_FILE="${MD_H6_FONT_BOLD_FILE:-FiraSans-Heavy.ttf}"
MD_H6_FONT_BOLDITALIC_FILE="${MD_H6_FONT_BOLDITALIC_FILE:-FiraSans-ExtraBoldItalic.ttf}"
MD_H6_SIZE="${MD_H6_SIZE:-11.5pt}"
MD_H6_BASELINE="${MD_H6_BASELINE:-14pt}"
MD_H6_BEFORESKIP="${MD_H6_BEFORESKIP:-6pt}"
MD_H6_AFTERSKIP="${MD_H6_AFTERSKIP:-0pt}"
MD_H6_FONT_TRACKING="${MD_H6_FONT_TRACKING:-2.2}"
MD_H6_WORD_SPACE="${MD_H6_WORD_SPACE:-1.8}"
# Gris RGB independiente por nivel (R,G,B; 0-255).
MD_H1_GRAY="${MD_H1_GRAY:-55,55,55}"
MD_H2_GRAY="${MD_H2_GRAY:-20,20,20}"
MD_H3_GRAY="${MD_H3_GRAY:-50,50,50}"
MD_H4_GRAY="${MD_H4_GRAY:-40,40,40}"
MD_H5_GRAY="${MD_H5_GRAY:-40,40,40}"
MD_H6_GRAY="${MD_H6_GRAY:-100,100,100}"

MD_MONO_FONT_NAME="Ubuntu Mono"
MD_MONO_FONT_REGULAR_FILE="UbuntuMono-R.ttf"
MD_MONO_FONT_ITALIC_FILE="UbuntuMono-RI.ttf"
MD_MONO_FONT_BOLD_FILE="UbuntuMono-B.ttf"
MD_MONO_FONT_BOLDITALIC_FILE="UbuntuMono-BI.ttf"
MD_MONO_FONT_SCALE="${MD_MONO_FONT_SCALE:-1.0}"

# Emoji: un único fichero; bold/italic/bolditalic se resuelven contra el mismo.
MD_EMOJI_FONT_NAME="Openmoji"
MD_EMOJI_FONT_FILE="OpenMoji-black-glyf.ttf"

# Fallback: un único fichero Unifont bold/italic/bolditalic se resuelven contra el mismo.
MD_FALLBACK_FONT_NAME="${MD_FALLBACK_FONT_NAME:-UnifontExMono}"
MD_FALLBACK_FONT_FILE="${MD_FALLBACK_FONT_FILE:-UnifontExMono.ttf}"
#MD_FALLBACK_FONT_NAME="Unifont"
#MD_FALLBACK_FONT_FILE="unifont-17.0.04.otf"

MD_CODE_FONT_SIZE="${MD_CODE_FONT_SIZE:-10pt}"
MD_CODE_LINE_HEIGHT="${MD_CODE_LINE_HEIGHT:-${MD_CODE_FONT_SIZE}}"

MD_GRID_FONT_SIZE="${MD_GRID_FONT_SIZE:-${MD_CODE_FONT_SIZE}}"
MD_GRID_CELL_WIDTH="${MD_GRID_CELL_WIDTH:-5pt}"
MD_GRID_CELL_HEIGHT="${MD_GRID_CELL_HEIGHT:-${MD_CODE_LINE_HEIGHT}}"
MD_GRID_CELL_ALIGN="${MD_GRID_CELL_ALIGN:-r}"
MD_GRID_TABSIZE="${MD_GRID_TABSIZE:-4}"
MD_CODE_INDENT="${MD_CODE_INDENT:-1.5em}"
MD_QUOTE_INDENT="${MD_QUOTE_INDENT:-${MD_CODE_INDENT}}"
# Inline code: fondo gris tenue y relleno compacto (LaTeX).
MD_INLINE_CODE_PAD_X="${MD_INLINE_CODE_PAD_X:-2pt}"
MD_INLINE_CODE_PAD_TOP="${MD_INLINE_CODE_PAD_TOP:-0pt}"
MD_INLINE_CODE_PAD_BOTTOM="${MD_INLINE_CODE_PAD_BOTTOM:--0.5pt}"
MD_INLINE_CODE_RADIUS="${MD_INLINE_CODE_RADIUS:-2pt}"
# Subrayado de enlaces: posición bajo la línea base, grosor y corte de descendentes.
MD_LINK_UNDERLINE_OFFSET="${MD_LINK_UNDERLINE_OFFSET:-1.2pt}"
MD_LINK_UNDERLINE_THICKNESS="${MD_LINK_UNDERLINE_THICKNESS:-0.28pt}"
# Corte del subrayado bajo los descendentes (experimental):
#   none    = línea continua
#   advance = hueco bajo el avance de cada glifo cuya profundidad llega al trazo (aproximado)
#   mask    = SMask de luminosidad: la línea se pinta a través de una máscara con los glifos ensanchados
#             (geometría real, solo corta la línea, no borra nada del fondo; requiere transparencia, válida en PDF/A-2)
#   halo    = repinta los glifos en blanco con trazo grueso, marcados para no contar como texto,
#             entre la línea y el texto (geometría real; ver MD_LINK_HALO_MARK)
#   form    = mueve los nodos reales del enlace a un formulario PDF y lo coloca dos veces: primero en
#             trazo (halo, con ActualText vacío) y luego en relleno. Sin copias de nodos ni postproceso.
#   paint   = cambia el modo de render de los glifos originales a relleno+trazo (2 Tr); el trazo
#             adelgaza las letras, es una prueba de concepto
MD_LINK_SKIP_MODE="${MD_LINK_SKIP_MODE:-halo}"   # none | advance | halo | mask | form | paint
MD_LINK_SKIP_MARGIN="${MD_LINK_SKIP_MARGIN:-0.5pt}"  # holgura a cada lado del glifo (modo advance)
MD_LINK_HALO_WIDTH="${MD_LINK_HALO_WIDTH:-1.8pt}"  # grosor del trazo del halo; sobresale la mitad por cada lado
MD_LINK_HALO_COLOR="${MD_LINK_HALO_COLOR:-1 1 1}"  # RGB 0-1 del halo (blanco; magenta para depurar: 0.95 0.65 0.90)
MD_LINK_FORM_MARGIN="${MD_LINK_FORM_MARGIN:-2pt}"    # margen del BBox del formulario (modo form)
# Cómo se marca la copia del halo para que no cuente como texto (modo halo):
#   actualtext = /Span con ActualText vacío (pdftotext lo respeta)
#   artifact   = /Artifact (pdftotext NO lo respeta: duplica el texto con -raw)
MD_LINK_HALO_MARK="${MD_LINK_HALO_MARK:-actualtext}"
MD_LINK_DEBUG="${MD_LINK_DEBUG:-0}"                # 1: escribe en el log los nodos del halo copiados/omitidos
MD_INLINE_CODE_BORDER_GRAY="${MD_INLINE_CODE_BORDER_GRAY:-0.72}"
for md_gray_var in MD_H1_GRAY MD_H2_GRAY MD_H3_GRAY MD_H4_GRAY MD_H5_GRAY MD_H6_GRAY; do
  md_gray_value="${!md_gray_var}"
  if [[ ! "$md_gray_value" =~ ^[0-9]{1,3},[0-9]{1,3},[0-9]{1,3}$ ]]; then
    echo "RGB incorrecto en $md_gray_var: $md_gray_value (usa R,G,B)" >&2; exit 1
  fi
  IFS=, read -r md_r md_g md_b <<< "$md_gray_value"
  if (( 10#$md_r > 255 || 10#$md_g > 255 || 10#$md_b > 255 )); then
    echo "RGB fuera de rango en $md_gray_var: $md_gray_value" >&2; exit 1
  fi
done
export MD_GRID_TABSIZE

# Cortes de página inteligentes en rejillas (.grid): 1 = penalizaciones por fila.
# El corte preferido es una línea en blanco (penalización 0).
MD_CODE_SMART_BREAKS="${MD_CODE_SMART_BREAKS:-1}"
MD_BREAK_BASE="${MD_BREAK_BASE:-300}"    # entre filas de un mismo párrafo
MD_BREAK_BOX="${MD_BREAK_BOX:-5000}"     # entre filas con caracteres de caja
export MD_CODE_SMART_BREAKS MD_BREAK_BASE MD_BREAK_BOX

SMART_CODE_AFTER_LINES="${SMART_CODE_AFTER_LINES:-1}"
# Solo se admiten enteros para el argumento opcional de Needspace.
if [[ ! "$SMART_CODE_AFTER_LINES" =~ ^[0-9]+$ ]] || (( SMART_CODE_AFTER_LINES < 1 || SMART_CODE_AFTER_LINES > 100 )); then
  echo "WARN: SMART_CODE_AFTER_LINES invalido: $SMART_CODE_AFTER_LINES; se usara 1" >&2
  SMART_CODE_AFTER_LINES=1
fi
#MD_CODE_SPACE_BEFORE="${MD_CODE_SPACE_BEFORE:-0.5\baselineskip}"
#MD_CODE_SPACE_AFTER="${MD_CODE_SPACE_AFTER:-0.5\baselineskip}"
MD_CODE_SPACE_BEFORE="${MD_CODE_SPACE_BEFORE:-3pt}"
MD_CODE_SPACE_AFTER="${MD_CODE_SPACE_AFTER:-0pt}"
MD_LIST_SPACE_BEFORE="${MD_LIST_SPACE_BEFORE:-3pt}"
MD_LIST_SPACE_AFTER="${MD_LIST_SPACE_AFTER:-0pt}"
MD_TABLE_SPACE_BEFORE="${MD_TABLE_SPACE_BEFORE:-6pt}"
MD_TABLE_SPACE_AFTER="${MD_TABLE_SPACE_AFTER:-4pt}"
# Experimento: matriz relacional para P/CODE/UL/OL/TABLE. 0 restaura el comportamiento anterior.
MD_VERTICAL_MATRIX="${MD_VERTICAL_MATRIX:-1}"
export MD_VERTICAL_MATRIX

# Emoji color v5.1: 1 = OpenMoji PDF color + ActualText en texto normal; 0 = fuente emoji negra.
# No se aplica a inline-code ni codeblocks: ahí siempre manda la cascada tipográfica normal.
MD_COLOR_EMOJI="${MD_COLOR_EMOJI:-1}"
export MD_COLOR_EMOJI OPENMOJI_IMG_DIR EMOJI_LIST

# Smart horizontal rules / smart-lines.
SMART_HR_KEEP_LINES="${SMART_HR_KEEP_LINES:-10}"
# Smart tables: lineas reservadas antes de titulo/cabecera de tabla.
SMART_TABLE_KEEP_LINES="${SMART_TABLE_KEEP_LINES:-8}"
SMART_TABLE_MAX_ATOMIC_ROWS="${SMART_TABLE_MAX_ATOMIC_ROWS:-5}"
export SMART_TABLE_KEEP_LINES SMART_TABLE_MAX_ATOMIC_ROWS
# Smart quotes: parrafo introductorio corto seguido de cita.
SMART_HEADING_KEEP_LINES="${SMART_HEADING_KEEP_LINES:-4}"
export SMART_HEADING_KEEP_LINES
SMART_QUOTE_MAX_CHARS="${SMART_QUOTE_MAX_CHARS:-150}"
SMART_QUOTE_KEEP_LINES="${SMART_QUOTE_KEEP_LINES:-6}"
export SMART_QUOTE_MAX_CHARS SMART_QUOTE_KEEP_LINES
SMART_HR_WIDTH="${SMART_HR_WIDTH:-0.90\linewidth}"
SMART_HR_THICKNESS="${SMART_HR_THICKNESS:-0.22pt}"
SMART_HR_GRAY="${SMART_HR_GRAY:-0.72}"
SMART_HR_SPACE_BEFORE="${SMART_HR_SPACE_BEFORE:-0.35\baselineskip}"
SMART_HR_SPACE_AFTER="${SMART_HR_SPACE_AFTER:-0.15\baselineskip}"
SMART_HR_NEEDSPACE_EXTRA="${SMART_HR_NEEDSPACE_EXTRA:-2\baselineskip}"

# Contextual font fallback policy.
# off       : comportamiento LaTeX/fontspec normal, sin intervención.
# strict    : fuente primaria por contexto; rangos no cubiertos -> caja visible + ActualText.
# resilient : cascada contextual; si no cubre una fuente lógica, se prueba la siguiente.
MD_FONT_FALLBACK_POLICY="${MD_FONT_FALLBACK_POLICY:-resilient}"
MD_H1_FONT_CHAIN="${MD_H1_FONT_CHAIN:-h1,main,emojifont,fallback}"
MD_H2_FONT_CHAIN="${MD_H2_FONT_CHAIN:-h2,header,emojifont,fallback}"
MD_H3_FONT_CHAIN="${MD_H3_FONT_CHAIN:-h3,main,emojifont,fallback}"
MD_H4_FONT_CHAIN="${MD_H4_FONT_CHAIN:-h4,header,emojifont,fallback}"
MD_H5_FONT_CHAIN="${MD_H5_FONT_CHAIN:-h5,main,emojifont,fallback}"
MD_H6_FONT_CHAIN="${MD_H6_FONT_CHAIN:-h6,header,emojifont,fallback}"
MD_BODY_FONT_CHAIN="${MD_BODY_FONT_CHAIN:-main,header,emojifont,fallback}"
MD_CODE_FONT_CHAIN="${MD_CODE_FONT_CHAIN:-mono,emojifont,fallback}"
MD_GRID_FONT_CHAIN="${MD_GRID_FONT_CHAIN:-mono,emojifont,fallback}"

export MD_FONT_FALLBACK_POLICY MD_HEADER_FONT_CHAIN MD_H1_FONT_CHAIN MD_H2_FONT_CHAIN MD_H3_FONT_CHAIN MD_H4_FONT_CHAIN MD_H5_FONT_CHAIN MD_H6_FONT_CHAIN MD_BODY_FONT_CHAIN MD_CODE_FONT_CHAIN MD_GRID_FONT_CHAIN

# Viñetas: códigos Unicode hexadecimales, sin U+ ni 0x.
MD_BULLET_1="${MD_BULLET_1:-2022}" # • Bullet
#MD_BULLET_2="${MD_BULLET_2:-25C7}" # ◇ (U+25C7 White Diamond)
MD_BULLET_2="${MD_BULLET_2:-1F538}" #🔸 (U+1F538 Small orange diamond)
MD_BULLET_3="${MD_BULLET_3:-2043}" # ⁃ Hyphen Bullet
MD_BULLET_4="${MD_BULLET_4:-25AB}" # ▫ U+25AB cuadrado blanco pequeño
MD_BULLET_5="${MD_BULLET_5:-2767}" # ❧ 	Rotated Floral Heart Bullet
MD_BULLET_6="${MD_BULLET_6:-2728}" # ✨ U+2728 chispas
for md_bullet in "$MD_BULLET_1" "$MD_BULLET_2" "$MD_BULLET_3" "$MD_BULLET_4" "$MD_BULLET_5" "$MD_BULLET_6"; do
  [[ "$md_bullet" =~ ^[0-9A-Fa-f]{4,6}$ ]] || fail_bullet=1
done
if [[ "${fail_bullet:-0}" == 1 ]]; then echo "Código de viñeta inválido (usa 4-6 dígitos hexadecimales)" >&2; exit 1; fi
export MD_BULLET_1 MD_BULLET_2 MD_BULLET_3 MD_BULLET_4 MD_BULLET_5 MD_BULLET_6

# Código
# -----------------------------------------------------------------------------
fail() { echo "❌ $*" >&2; exit 1; }
need_cmd() { command -v "$1" >/dev/null 2>&1 || fail "No encuentro el comando requerido: $1"; }
usage() { echo "Uso: $(basename "$0") fichero.md [salida.pdf]"; }

cleanup() {
  if [ "${DEBUG}" -eq 0 ]; then
    rm -rf "$TMPDIR"
  else
    echo
    echo "⚪ DEBUG=1"
    echo "temporales conservados en:"
    echo "  $TMPDIR"
    echo "Log completo:"
    echo "  $LOG_FILE"
  fi
}

run_step() {
  local label="$1"
  shift

  local start elapsed status pid i spinner_char
  
  #local spinner='-\|/'
  #local spinner_len=4
  local spinner='◐◒◑◓'
  local spinner_len=4
  #local spinner=' ▁▂▃▄▅▆▇█▇▆▅▄▃▂▁'
  #local spinner_len=16

  {
    echo
    echo "===== $label ====="
    echo "Inicio: $(date '+%Y-%m-%d %H:%M:%S')"
  } >> "$LOG_FILE"

  start=$SECONDS

  if [ "$VERBOSE" -eq 1 ]; then
    echo "▷ $label"
    set +e
    "$@" 2>&1 | tee -a "$LOG_FILE"
    status=${PIPESTATUS[0]}
    set -e
  else
    "$@" >> "$LOG_FILE" 2>&1 &
    pid=$!
    i=0

    if [ "$SPINNER" -eq 1 ] && [ -t 1 ]; then
      while kill -0 "$pid" 2>/dev/null; do
        spinner_char="${spinner:$((i % $spinner_len)):1}"
        elapsed=$((SECONDS - start))
        printf "\r %s %s... %ss" "$spinner_char" "$label" "$elapsed"
        i=$((i + 1))
        sleep 0.2
      done
    else
      printf "… %s...\n" "$label"
    fi

    set +e
    wait "$pid"
    status=$?
    set -e

    if [ "$SPINNER" -eq 1 ] && [ -t 1 ]; then
      printf "\r"
    fi
  fi

  elapsed=$((SECONDS - start))
  STEP_TOTAL_SECONDS=$((STEP_TOTAL_SECONDS + elapsed))

  if [ "$status" -ne 0 ]; then
    echo "❌ $label falló en ${elapsed}s. Código: $status" >&2
    echo "Log: $LOG_FILE" >&2
    echo
    tail -n 160 "$LOG_FILE" >&2 || true
    return "$status"
  fi

  echo "✅ $label en ${elapsed}s"
}

tex_escape_metadata() {
  perl -CSD -Mutf8 -pe '
    s/\\/\\textbackslash{}/g;
    s/([#%&_{}])/\\$1/g;
    s/\$/\\textdollar{}/g;
    s/\^/\\textasciicircum{}/g;
    s/~/\\textasciitilde{}/g;
  '
}

yaml_scalar() {
  local key="$1"
  perl -CSD -Mutf8 -0777 -e '
    use strict; use warnings; use utf8;
    my ($key, $file) = @ARGV;
    open my $fh, "<:encoding(UTF-8)", $file or die "Cannot open $file: $!";
    local $/; my $text = <$fh>; close $fh;
    exit 0 unless $text =~ /\A---\s*\R(.*?)\R(?:---|\.\.\.)\s*\R/s;
    my $front = $1;
    if ($front =~ /^\Q$key\E\s*:\s*(.*?)\s*$/m) {
      my $v = $1;
      $v =~ s/^\s*(?:"|\x27)//;
      $v =~ s/(?:"|\x27)\s*$//;
      print $v;
    }
  ' "$key" "$MD"
}

INPUT="${1:-}"
[ -n "$INPUT" ] || { usage; exit 1; }
[ -f "$INPUT" ] || fail "No existe el fichero: $INPUT"

need_cmd perl
need_cmd pandoc
need_cmd lualatex

# Comprobación estricta de recursos: sin ficheros, no se genera nada.
# MD_FONT_FILES=lenient permite el respaldo a fuentes del sistema (no determinista).
MD_FONT_FILES="${MD_FONT_FILES:-strict}"
preflight_resources() {
  local missing=() role kind var file
  for role in MAIN H1 H2 H3 H4 H5 H6 MONO; do
    for kind in REGULAR BOLD ITALIC BOLDITALIC; do
      var="MD_${role}_FONT_${kind}_FILE"
      file="${!var:-}"
      [[ -n "$file" ]] || { missing+=("(variable vacía: $var)"); continue; }
      [[ -f "${MD_USER_FONTS_PATH}${file}" ]] || missing+=("${MD_USER_FONTS_PATH}${file}")
    done
  done
  [[ -f "${MD_USER_FONTS_PATH}${MD_EMOJI_FONT_FILE}" ]]    || missing+=("${MD_USER_FONTS_PATH}${MD_EMOJI_FONT_FILE}")
  [[ -f "${MD_USER_FONTS_PATH}${MD_FALLBACK_FONT_FILE}" ]] || missing+=("${MD_USER_FONTS_PATH}${MD_FALLBACK_FONT_FILE}")
  if [[ "${MD_COLOR_EMOJI}" == "1" && ! -d "$OPENMOJI_IMG_DIR" ]]; then
    missing+=("$OPENMOJI_IMG_DIR (carpeta; o usa MD_COLOR_EMOJI=0)")
  fi
  if (( ${#missing[@]} )); then
    mapfile -t missing < <(printf '%s\n' "${missing[@]}" | sort -u)
    echo "❌ Faltan recursos requeridos (${#missing[@]}):" >&2
    printf '   %s\n' "${missing[@]}" >&2
    if [[ "$MD_FONT_FILES" == "strict" ]]; then
      echo "   Carpeta de fuentes: $MD_USER_FONTS_PATH  (cámbiala con MD_USER_FONTS_PATH)" >&2
      exit 1
    fi
    echo "⚠️  MD_FONT_FILES=lenient: se continúa con respaldo a fuentes del sistema." >&2
  fi
}
preflight_resources

INPUT_ABS="$(cd "$(dirname "$INPUT")" && pwd)/$(basename "$INPUT")"
OUT_DIR="$(dirname "$INPUT_ABS")"
BASE="$(basename "$INPUT" .md)"
BASE_SAFE="$(printf '%s' "$BASE" | tr -c '[:alnum:]_.-' '_')"
TS="$(date +%Y%m%d_%H%M%S)"

mkdir -p "$MD_TMP_ROOT"
TMPDIR="${MD_TMP_ROOT%/}/md2pdf-${TS}-${BASE_SAFE}-$$"
mkdir -p "$TMPDIR"
trap cleanup EXIT

MD="$TMPDIR/${BASE}.md"
PREAMBLE="$TMPDIR/preamble-md2pdf.tex"
HEADER="$TMPDIR/header-md2pdf.tex"
TEX="$TMPDIR/${BASE}.tex"
LUA_FILTER="$TMPDIR/filter_md2pdf.lua"
EMOJI_LIST="$TMPDIR/${BASE}.emoji-list"
  export MD_BULLET_TEX_FILE="$TMPDIR/md-list-bullets.tex"
PDFA_XMPDATA="$TMPDIR/${BASE}.xmpdata"
LOG_FILE="$TMPDIR/pipeline.log"
OUT_PDF="$OUT_DIR/${BASE}.pdf"

# Segundo parámetro opcional: nombre (o ruta) del PDF resultante.
# Sin extensión .pdf se la añade; las rutas relativas lo son al directorio actual.
if [ -n "${2:-}" ]; then
  OUT_PDF="$2"
  case "$OUT_PDF" in *.pdf|*.PDF) ;; *) OUT_PDF="${OUT_PDF}.pdf" ;; esac
  mkdir -p "$(dirname "$OUT_PDF")"
  OUT_PDF="$(cd "$(dirname "$OUT_PDF")" && pwd)/$(basename "$OUT_PDF")"
fi

cp "$INPUT_ABS" "$MD"
: > "$LOG_FILE"

create_pdfa_xmpdata() {
  local title subtitle author lang keywords creator producer
  title="$(yaml_scalar title | tex_escape_metadata)"
  subtitle="$(yaml_scalar subtitle | tex_escape_metadata)"
  author="$(yaml_scalar author | tex_escape_metadata)"
  lang="$(yaml_scalar lang)"

  [ -n "$title" ] || title="$BASE"
  [ -n "$subtitle" ] || subtitle="Documento Markdown"
  [ -n "$author" ] || author="Unknown"
  [ -n "$lang" ] || lang="$PDF_A_LANG"

  keywords="Markdown\\sep Pandoc\\sep LuaLaTeX\\sep PDF/A-2u"
  creator="LaTeX via pandoc"
  producer="LuaTeX-1.24.0"

  cat > "$PDFA_XMPDATA" <<EOF_XMP
\\Title{$title}
\\Subject{$subtitle}
\\Author{$author}
\\Language{$lang}
\\Keywords{$keywords}
\\Creator{$creator}
\\Producer{$producer}
EOF_XMP
}


# -----------------------------------------------------------------------------
# Emojis color OpenMoji/PDF v5.1
# -----------------------------------------------------------------------------
copy_emoji_assets() {
  if [ "${MD_COLOR_EMOJI:-1}" -ne 1 ]; then
    return 0
  fi

  [ -s "$EMOJI_LIST" ] || return 0

  local asset_hex out_name src out
  while IFS=$'\t' read -r asset_hex out_name; do
    asset_hex="${asset_hex//$'\r'/}"
    out_name="${out_name//$'\r'/}"

    [ -n "${asset_hex:-}" ] || continue
    [ -n "${out_name:-}" ] || continue

    src="$OPENMOJI_IMG_DIR/${asset_hex}.pdf"
    out="$TMPDIR/$out_name"

    if [ ! -f "$src" ]; then
      echo "WARN: asset OpenMoji declarado pero no existe: $asset_hex" >&2
      continue
    fi

    cp "$src" "$out"
    echo "Asset emoji copiado: $out_name desde ${asset_hex}.pdf"
  done < "$EMOJI_LIST"
}

generate_preamble() {
  cat > "$PREAMBLE" <<EOF_PREAMBLE
% preambulo.tex — generado por md2pdf.sh ------------------------------------
\DocumentMetadata{
  lang=es,
  pdfstandard=A-2u,
  pdfversion=1.7
}
EOF_PREAMBLE
}

generate_header() {
  # Bash/Git Bash comprueba los cuatro archivos antes de elegir la rama fontspec.
  # El macro TeX resultante expande su primer argumento si estan todos presentes.
  local role kind var file path present
  for role in MAIN H1 H2 H3 H4 H5 H6; do
    present=1
    for kind in REGULAR BOLD ITALIC BOLDITALIC; do
      var="MD_${role}_FONT_${kind}_FILE"
      file="${!var:-}"
      path="${MD_USER_FONTS_PATH%/}/$file"
      if [[ -z "$file" || ! -f "$path" ]]; then
        present=0
        echo "MD-FONT-DIAG MISSING $role $kind: $path" >> "$LOG_FILE"
      fi
    done
    if (( present )); then
      printf -v "MD_${role}_BRANCH" '%s' '#1'
      echo "MD-FONT-DIAG BRANCH $role: explicit TTF" >> "$LOG_FILE"
    else
      printf -v "MD_${role}_BRANCH" '%s' '#2'
      echo "MD-FONT-DIAG BRANCH $role: family fallback" >> "$LOG_FILE"
    fi
  done
  # Mono, emoji y fallback: misma comprobación en bash (no IfFileExists de TeX,
  # que no resuelve de forma fiable rutas absolutas en Linux).
  local f
  MD_MONO_BRANCH='#1'
  for f in "$MD_MONO_FONT_REGULAR_FILE" "$MD_MONO_FONT_BOLD_FILE" "$MD_MONO_FONT_ITALIC_FILE" "$MD_MONO_FONT_BOLDITALIC_FILE"; do
    [[ -f "${MD_USER_FONTS_PATH%/}/$f" ]] || { MD_MONO_BRANCH='#2'; echo "MD-FONT-DIAG MISSING MONO: $f" >> "$LOG_FILE"; }
  done
  MD_EMOJI_BRANCH='#1'
  [[ -f "${MD_USER_FONTS_PATH%/}/$MD_EMOJI_FONT_FILE" ]] || { MD_EMOJI_BRANCH='#2'; echo "MD-FONT-DIAG MISSING EMOJI: $MD_EMOJI_FONT_FILE" >> "$LOG_FILE"; }
  MD_FALLBACK_BRANCH='#1'
  [[ -f "${MD_USER_FONTS_PATH%/}/$MD_FALLBACK_FONT_FILE" ]] || { MD_FALLBACK_BRANCH='#2'; echo "MD-FONT-DIAG MISSING FALLBACK: $MD_FALLBACK_FONT_FILE" >> "$LOG_FILE"; }
  cat > "$HEADER" <<EOF_HEADER
% header.tex — generado por md2pdf.sh ------------------------------------

\usepackage{fontspec}
\usepackage{xcolor}
\usepackage{graphicx}
\usepackage{tikz}
\usepackage{accsupp}
\usepackage{fvextra}
\usepackage{needspace}
\usepackage{booktabs} % Reglas para tabular y longtable
\usepackage{calc} % Expresiones de anchura de columnas generadas por Pandoc
\usepackage{enumitem}
% Seis niveles de itemize, incluidos los bloques de etiquetado PDF.
% Solo existe en kernels recientes (TeX Live 2024+); en TL2023 se omite.
\makeatletter
\@ifundefined{c@maxblocklevels}{}{%
  \setcounter{maxblocklevels}{8}%
  \DeclareInstance{block}{listblock-7}{display}{}%
  \DeclareInstance{block}{listblock-8}{display}{}%
}
\makeatother
% El espaciado exterior de listas lo inserta el filtro Lua, como en tablas.
% enumitem solo controla la estructura y el espacio interior.
\setlist[itemize,enumerate,description]{topsep=0pt,partopsep=0pt,itemsep=0pt,parsep=0pt}
\setlistdepth{6}
\renewlist{itemize}{itemize}{6}
% Las listas etiquetadas toman estas macros, no las etiquetas de setlist.
% El sistema latex-lab solo registra itemize-1 a itemize-4.
\makeatletter
\@ifundefined{c@maxblocklevels}{}{%
  \DeclareInstance{list}{itemize-5}{std}{item-label=\labelitemv}%
  \DeclareInstance{list}{itemize-6}{std}{item-label=\labelitemvi}%
}
\makeatother
% Seguimiento independiente de profundidad, sin modificar los entornos ni \item.
\newcount\MDListDepth
\AddToHook{env/itemize/begin}{\global\advance\MDListDepth by 1\relax}
\AddToHook{env/itemize/end}{\global\advance\MDListDepth by -1\relax}
  % Las etiquetas se calculan con las mismas tablas de cobertura del filtro Lua.
  % Los niveles 5 y 6 son instancias propias; no reutilizar labelitemiv.
  \AddToHook{begindocument/end}{%
    \InputIfFileExists{md-list-bullets.tex}{}{}
    \renewcommand{\labelitemi}{\MDListBulletOne}%
    \renewcommand{\labelitemii}{\MDListBulletTwo}%
    \renewcommand{\labelitemiii}{\MDListBulletThree}%
    % Contador propio: enumitem/latex-lab puede saturar @itemdepth en 4.
    \renewcommand{\labelitemiv}{%
      \ifnum\MDListDepth=5 \MDListBulletFive
      \else\ifnum\MDListDepth>5 \MDListBulletSix
      \else \MDListBulletFour \fi\fi
    }%
    \providecommand{\labelitemv}{}%
    \providecommand{\labelitemvi}{}%
    \renewcommand{\labelitemv}{\MDListBulletFive}%
    \renewcommand{\labelitemvi}{\MDListBulletSix}%
  }

% Preferir huecos antes que guiones: menos cortes, más estiramiento
\makeatletter
\@ifpackageloaded{babel}{
  % Si babel ya está cargado, pedir que spanish sea el idioma principal
  \babelprovide[main]{spanish}
}{%
  % Si no está cargado, cargarlo con las opciones deseadas
  \usepackage[spanish,es-noshorthands]{babel}
}
\makeatother

%usepackage[spanish,es-noshorthands]{babel}
%usepackage{microtype} % mejora el espaciado; opcional pero recomendable

% Evitar guiones cortos
\lefthyphenmin=3
\righthyphenmin=3

% Permitir más estiramiento antes que romper con guiones
\tolerance=1500          % default ~200; mayor = acepta peores cajas
\emergencystretch=2em    % permite añadir hasta 3em extra en una línea

% Penalizaciones: valores altos reducen fuertemente la silabación
\hyphenpenalty=2000      % 10000 = no hyphenation; 5000 = muy reacio
\exhyphenpenalty=5000    % para guiones explícitos en palabras compuestas

\newcommand{\MDUserFontsPath}{$MD_USER_FONTS_PATH}
\newcommand{\MDIfMAINFilesTF}[2]{$MD_MAIN_BRANCH}
\newcommand{\MDIfHOneFilesTF}[2]{$MD_H1_BRANCH}
\newcommand{\MDIfHTwoFilesTF}[2]{$MD_H2_BRANCH}
\newcommand{\MDIfHThreeFilesTF}[2]{$MD_H3_BRANCH}
\newcommand{\MDIfHFourFilesTF}[2]{$MD_H4_BRANCH}
\newcommand{\MDIfHFiveFilesTF}[2]{$MD_H5_BRANCH}
\newcommand{\MDIfHSixFilesTF}[2]{$MD_H6_BRANCH}
\newcommand{\MDIfMonoFilesTF}[2]{$MD_MONO_BRANCH}
\newcommand{\MDIfEmojiFileTF}[2]{$MD_EMOJI_BRANCH}
\newcommand{\MDIfFallbackFileTF}[2]{$MD_FALLBACK_BRANCH}

% Main font ----------------------------------------------------------------
\newcommand{\MDApplyMainFont}{%
  \MDIfMAINFilesTF{%
    \setmainfont[
      Path={\MDUserFontsPath},
      UprightFont={$MD_MAIN_FONT_REGULAR_FILE},
      BoldFont={$MD_MAIN_FONT_BOLD_FILE},
      ItalicFont={$MD_MAIN_FONT_ITALIC_FILE},
      BoldItalicFont={$MD_MAIN_FONT_BOLDITALIC_FILE},
      Renderer=HarfBuzz,
      Scale=MatchLowercase
    ]{$MD_MAIN_FONT_NAME}%
    \setsansfont[
      Path={\MDUserFontsPath},
      UprightFont={$MD_MAIN_FONT_REGULAR_FILE},
      BoldFont={$MD_MAIN_FONT_BOLD_FILE},
      ItalicFont={$MD_MAIN_FONT_ITALIC_FILE},
      BoldItalicFont={$MD_MAIN_FONT_BOLDITALIC_FILE},
      Renderer=HarfBuzz,
      Scale=MatchLowercase
    ]{$MD_MAIN_FONT_NAME}%
  }{%
    \IfFontExistsTF{$MD_MAIN_FONT_NAME}{%
	  \setmainfont{$MD_MAIN_FONT_NAME}%
	  \setsansfont{$MD_MAIN_FONT_NAME}%
	}{\relax}%
  }%
}

% Header role fonts v5.1 ------------------------------------------------------
% Cada nivel H1..H6 declara una familia completa Upright/Bold/Italic/BoldItalic.
% En Abyssinica, por defecto, los cuatro estilos apuntan al mismo archivo.
% En Fira, los pares modelan el salto Markdown regular -> bold por contexto.
\MDIfHOneFilesTF{%
  \newfontfamily\MDHOneFont[
    Path = {\MDUserFontsPath},
    UprightFont = {$MD_H1_FONT_REGULAR_FILE},
    BoldFont = {$MD_H1_FONT_BOLD_FILE},
    ItalicFont = {$MD_H1_FONT_ITALIC_FILE},
    BoldItalicFont = {$MD_H1_FONT_BOLDITALIC_FILE},
    Renderer = HarfBuzz,
    Ligatures=TeX,
    RawFeature = {+cv01=1},% Activa cv01 (Latin-style punctuation)
    Scale = MatchLowercase,
    LetterSpace=$MD_H1_FONT_TRACKING
  ]{$MD_H1_FONT_NAME}%
}{%
  \IfFontExistsTF{$MD_H1_FONT_NAME}{%
    \newfontfamily\MDHOneFont[Ligatures=TeX,LetterSpace=$MD_H1_FONT_TRACKING]{$MD_H1_FONT_NAME}%
  }{%
    \newcommand{\MDHOneFont}{\rmfamily}%
  }%
}
\MDIfHTwoFilesTF{%
  \newfontfamily\MDHTwoFont[
    Path={\MDUserFontsPath},
    UprightFont={$MD_H2_FONT_REGULAR_FILE},
    BoldFont={$MD_H2_FONT_BOLD_FILE},
    ItalicFont={$MD_H2_FONT_ITALIC_FILE},
    BoldItalicFont={$MD_H2_FONT_BOLDITALIC_FILE},
    Renderer=HarfBuzz,
    Ligatures=TeX,
    Scale=MatchLowercase,
    LetterSpace=$MD_H2_FONT_TRACKING
  ]{$MD_H2_FONT_NAME}%
}{%
  \IfFontExistsTF{$MD_H2_FONT_NAME}{%
    \newfontfamily\MDHTwoFont[Ligatures=TeX,LetterSpace=$MD_H2_FONT_TRACKING]{$MD_H2_FONT_NAME}%
  }{%
    \newcommand{\MDHTwoFont}{\sffamily}%
  }%
}
\MDIfHThreeFilesTF{%
  \newfontfamily\MDHThreeFont[
    Path={\MDUserFontsPath},
    RawFeature={+cv01=1},% Activa cv01 (Latin-style punctuation)
    UprightFont={$MD_H3_FONT_REGULAR_FILE},
    BoldFont={$MD_H3_FONT_BOLD_FILE},
    ItalicFont={$MD_H3_FONT_ITALIC_FILE},
    BoldItalicFont={$MD_H3_FONT_BOLDITALIC_FILE},
    Renderer=HarfBuzz,
    Ligatures=TeX,
    Scale=MatchLowercase,
    LetterSpace=$MD_H3_FONT_TRACKING
  ]{$MD_H3_FONT_NAME}%
}{%
  \IfFontExistsTF{$MD_H3_FONT_NAME}{%
    \newfontfamily\MDHThreeFont[Renderer=HarfBuzz,Ligatures=TeX,Scale=MatchLowercase,LetterSpace=$MD_H3_FONT_TRACKING]{$MD_H3_FONT_NAME}%
  }{%
    \newcommand{\MDHThreeFont}{\rmfamily}%
  }%
}

\MDIfHFourFilesTF{%
  \newfontfamily\MDHFourFont[
    Path={\MDUserFontsPath},
    UprightFont={$MD_H4_FONT_REGULAR_FILE},
    BoldFont={$MD_H4_FONT_BOLD_FILE},
    ItalicFont={$MD_H4_FONT_ITALIC_FILE},
    BoldItalicFont={$MD_H4_FONT_BOLDITALIC_FILE},
    Renderer=HarfBuzz,
    Ligatures=TeX,
    Scale=MatchLowercase,
    LetterSpace=$MD_H4_FONT_TRACKING
  ]{$MD_H4_FONT_NAME}%
}{%
  \IfFontExistsTF{$MD_H4_FONT_NAME}{%
    \newfontfamily\MDHFourFont[Renderer=HarfBuzz,Ligatures=TeX,Scale=MatchLowercase,LetterSpace=$MD_H4_FONT_TRACKING]{$MD_H4_FONT_NAME}%
  }{%
    \newcommand{\MDHFourFont}{\sffamily}%
  }%
}
\MDIfHFiveFilesTF{%
  \newfontfamily\MDHFiveFont[
    Path={\MDUserFontsPath},
    RawFeature={+cv01=1},% Activa cv01 (Latin-style punctuation)
    UprightFont={$MD_H5_FONT_REGULAR_FILE},
    BoldFont={$MD_H5_FONT_BOLD_FILE},
    ItalicFont={$MD_H5_FONT_ITALIC_FILE},
    BoldItalicFont={$MD_H5_FONT_BOLDITALIC_FILE},
    Renderer=HarfBuzz,
    Ligatures=TeX,
    Scale=MatchLowercase,
    LetterSpace=$MD_H5_FONT_TRACKING
  ]{$MD_H5_FONT_NAME}%
}{%
  \IfFontExistsTF{$MD_H5_FONT_NAME}{%
    \newfontfamily\MDHFiveFont[Renderer=HarfBuzz,Ligatures=TeX,Scale=MatchLowercase,LetterSpace=$MD_H5_FONT_TRACKING]{$MD_H5_FONT_NAME}%
  }{%
    \newcommand{\MDHFiveFont}{\rmfamily}%
  }%
}

\MDIfHSixFilesTF{%
  \newfontfamily\MDHSixFont[
    Path={\MDUserFontsPath},
    UprightFont={$MD_H6_FONT_REGULAR_FILE},
    BoldFont={$MD_H6_FONT_BOLD_FILE},
    ItalicFont={$MD_H6_FONT_ITALIC_FILE},
    BoldItalicFont={$MD_H6_FONT_BOLDITALIC_FILE},
    Renderer=HarfBuzz,
    Ligatures=TeX,
    Scale=MatchLowercase,
    LetterSpace=$MD_H6_FONT_TRACKING
  ]{$MD_H6_FONT_NAME}%
}{%
  \IfFontExistsTF{$MD_H6_FONT_NAME}{%
    \newfontfamily\MDHSixFont[Renderer=HarfBuzz,Scale=MatchLowercase,LetterSpace=$MD_H6_FONT_TRACKING]{$MD_H6_FONT_NAME}%
  }{%
    \newcommand{\MDHSixFont}{\sffamily}%
  }%
}
% Compatibilidad: el rol header para fallback apunta a H1.
\let\MDHeaderSerif\MDHOneFont
\newcommand{\MDUseHeaderFont}[1]{{\MDHeaderSerif #1}}

% Source Mono Font ---------------------------------------------------------
\newcommand{\MDApplyMonoFont}{%
  \MDIfMonoFilesTF{%
    \setmonofont[
      Path={\MDUserFontsPath},
      UprightFont={$MD_MONO_FONT_REGULAR_FILE},
      BoldFont={$MD_MONO_FONT_BOLD_FILE},
      ItalicFont={$MD_MONO_FONT_ITALIC_FILE},
      BoldItalicFont={$MD_MONO_FONT_BOLDITALIC_FILE},
      Renderer=HarfBuzz,
      Scale=$MD_MONO_FONT_SCALE
    ]{$MD_MONO_FONT_NAME}%
  }{%
    \IfFontExistsTF{$MD_MONO_FONT_NAME}{%
      \setmonofont[Renderer=HarfBuzz,Scale=$MD_MONO_FONT_SCALE]{$MD_MONO_FONT_NAME}%
    }{\relax}%
  }%
}

% Emoji ------------------------------------------------------------------
\MDIfEmojiFileTF{%
  \newfontfamily\EmojiTextFont[
    Path={\MDUserFontsPath},
    UprightFont={$MD_EMOJI_FONT_FILE},
    BoldFont={$MD_EMOJI_FONT_FILE},
    ItalicFont={$MD_EMOJI_FONT_FILE},
    BoldItalicFont={$MD_EMOJI_FONT_FILE},
    Renderer=HarfBuzz,
    Scale=MatchLowercase
  ]{$MD_EMOJI_FONT_NAME}%
}{%
  \IfFontExistsTF{$MD_EMOJI_FONT_NAME}{%
    \newfontfamily\EmojiTextFont{$MD_EMOJI_FONT_NAME}%
  }{%
    \newcommand{\EmojiTextFont}{\rmfamily}%
  }%
}

% Fallback Font ------------------------------------------------------------
\MDIfFallbackFileTF{%
  \newfontfamily\MDFallbackFont[
    Path={\MDUserFontsPath},
    UprightFont={$MD_FALLBACK_FONT_FILE},
    BoldFont={$MD_FALLBACK_FONT_FILE},
    ItalicFont={$MD_FALLBACK_FONT_FILE},
    BoldItalicFont={$MD_FALLBACK_FONT_FILE},
    Renderer=HarfBuzz,
    Scale=MatchLowercase
  ]{$MD_FALLBACK_FONT_NAME}%
}{%
  \IfFontExistsTF{$MD_FALLBACK_FONT_NAME}{%
    \newfontfamily\MDFallbackFont{$MD_FALLBACK_FONT_NAME}%
  }{%
    \newcommand{\MDFallbackFont}{\rmfamily}%
  }%
}

\newcommand{\MDHeading}[2]{\fontsize{#1}{#2}\selectfont}
% WordSpace no se declara en fontspec; se aplica con \spaceskip,
% tal como validaron los catálogos de ajuste. Debe ejecutarse tras activar la fuente.
\newcommand{\MDSetWordSpace}[1]{%
  \spaceskip=#1\fontdimen2\font
    plus #1\fontdimen3\font
    minus #1\fontdimen4\font\relax
  \xspaceskip=\spaceskip
}
\definecolor{MDHeadingColor1}{RGB}{${MD_H1_GRAY}}
\definecolor{MDHeadingColor2}{RGB}{${MD_H2_GRAY}}
\definecolor{MDHeadingColor3}{RGB}{${MD_H3_GRAY}}
\definecolor{MDHeadingColor4}{RGB}{${MD_H4_GRAY}}
\definecolor{MDHeadingColor5}{RGB}{${MD_H5_GRAY}}
\definecolor{MDHeadingColor6}{RGB}{${MD_H6_GRAY}}
\newcommand{\MDUseHOneFont}[1]{%
  {\MDHOneFont\MDSetWordSpace{$MD_H1_WORD_SPACE}#1}%
}
\newcommand{\MDUseHTwoFont}[1]{%
  {\MDHTwoFont\MDSetWordSpace{$MD_H2_WORD_SPACE}#1}%
}
\newcommand{\MDUseHThreeFont}[1]{%
  {\MDHThreeFont\MDSetWordSpace{$MD_H3_WORD_SPACE}#1}%
}
\newcommand{\MDUseHFourFont}[1]{%
  {\MDHFourFont\MDSetWordSpace{$MD_H4_WORD_SPACE}#1}%
}
\newcommand{\MDUseHFiveFont}[1]{%
  {\MDHFiveFont\MDSetWordSpace{$MD_H5_WORD_SPACE}#1}%
}
\newcommand{\MDUseHSixFont}[1]{%
  {\MDHSixFont\MDSetWordSpace{$MD_H6_WORD_SPACE}#1}%
}

\newcommand{\MDUseMainFont}[1]{{\rmfamily #1}}
\newcommand{\MDUseQuoteFont}[1]{{\rmfamily\itshape #1}}
\newcommand{\MDUseMonoFont}[1]{{\ttfamily #1}}
\newcommand{\MDUseFallbackFont}[1]{{\MDFallbackFont #1}}

% Font fallback helpers -----------------------------------------------------
\DeclareRobustCommand{\MDActualText}[2]{%
  \BeginAccSupp{method=plain,ActualText={#1}}%
  #2%
  \EndAccSupp{}%
}
\DeclareRobustCommand{\MDWrapFontRun}[1]{\begingroup #1\endgroup\hskip0pt\relax}
\DeclareRobustCommand{\MDMissingGlyph}[2]{%
  % #1 = texto ASCII diagnóstico para ActualText.
  % #2 = representación visual del glifo/cluster, ya con la fuente elegida
  %      o con el tofu de la fuente primaria como último recurso.
  \MDActualText{#1}{%
    \begingroup
    \setlength{\fboxsep}{1pt}%
    \colorbox{magenta!70}{\textcolor{black}{#2}}%
    \endgroup
  }%
}
\usepackage{hyperref}
% Enlaces en monocromo, sin color ni borde de anotacion PDF (pdfborder={0 0 0}).
% El subrayado no lo dibuja hyperref: lo dibuja el filtro Lua underline_links
% (pre_output_filter) con un trazo propio bajo cada segmento de enlace.
% No modifica los glifos ni interfiere con las cascadas Unicode / ActualText.
\hypersetup{colorlinks=false, pdfborder={0 0 0}}
\pdfstringdefDisableCommands{%
  \def\MDMissingGlyph#1#2{#1}%
  \def\MDActualText#1#2{#1}%
  \def\MDSetWordSpace#1{}%
  \def\MDUseHeaderFont#1{#1}%
  \def\MDUseHOneFont#1{#1}%
  \def\MDUseHTwoFont#1{#1}%
  \def\MDUseHThreeFont#1{#1}%
  \def\MDUseHFourFont#1{#1}%
  \def\MDUseHFiveFont#1{#1}%
  \def\MDUseHSixFont#1{#1}%
  \def\MDHOneFont{}%
  \def\MDHTwoFont{}%
  \def\MDHThreeFont{}%
  \def\MDHFourFont{}%
  \def\MDHFiveFont{}%
  \def\MDHSixFont{}%
  \def\MDUseMainFont#1{#1}%
  \def\MDUseQuoteFont#1{#1}%
  \def\MDUseMonoFont#1{#1}%
  \def\MDUseFallbackFont#1{#1}%
  \def\EmojiTextFont#1{#1}%
  \def\EmojiImage#1#2#3{#3}%
  \def\SmartHorizontalRule#1{}%
  \def\DrawSmartHorizontalRule{}%
}

\AtBeginDocument{%
  \MDApplyMainFont
  \MDApplyMonoFont
}


% MD-FONT-DIAG: fuentes realmente activas, sin imprimir texto adicional.
\newcommand{\MDFontProbe}[2]{%
  \begingroup
  #2\relax
  \typeout{MD-FONT-DIAG ACTIVE #1 normal: \fontname\font}%
  \bfseries\selectfont
  \typeout{MD-FONT-DIAG ACTIVE #1 bold: \fontname\font}%
  \mdseries\itshape\selectfont
  \typeout{MD-FONT-DIAG ACTIVE #1 italic: \fontname\font}%
  \bfseries\selectfont
  \typeout{MD-FONT-DIAG ACTIVE #1 bolditalic: \fontname\font}%
  \endgroup
}
\AtBeginDocument{%
  \typeout{MD-FONT-DIAG BEGIN font probes}%
  \MDFontProbe{main-rmfamily}{\rmfamily}%
  \MDFontProbe{H1}{\MDHOneFont}%
  \MDFontProbe{H2}{\MDHTwoFont}%
  \MDFontProbe{H3}{\MDHThreeFont}%
  \MDFontProbe{H4}{\MDHFourFont}%
  \MDFontProbe{H5}{\MDHFiveFont}%
  \MDFontProbe{H6}{\MDHSixFont}%
  \MDFontProbe{header-fallback}{\MDHeaderSerif}%
  \typeout{MD-FONT-DIAG END font probes}%
}

\widowpenalty=10000
\clubpenalty=10000
\displaywidowpenalty=10000
\brokenpenalty=10000
\raggedbottom

\newcommand{\MDCodeFontSize}{$MD_CODE_FONT_SIZE}
\newcommand{\MDCodeLineHeight}{$MD_CODE_LINE_HEIGHT}
\newcommand{\MDCodeBlockSetup}{%
  \ttfamily
  \ifdefined\setstretch\setstretch{1}\fi
  \fontsize{\MDCodeFontSize}{\MDCodeLineHeight}\selectfont
}

\\DefineVerbatimEnvironment{Highlighting}{Verbatim}{breaklines=true,commandchars=\\\\\\{\\},formatcom=\\MDCodeBlockSetup}
\\RecustomVerbatimEnvironment{Verbatim}{Verbatim}{breaklines=true,obeytabs=true,tabsize=$MD_GRID_TABSIZE,formatcom=\\MDCodeBlockSetup}

\newlength{\MDGridCellWidth}
\setlength{\MDGridCellWidth}{$MD_GRID_CELL_WIDTH}
\newlength{\MDGridCellHeight}
\setlength{\MDGridCellHeight}{$MD_GRID_CELL_HEIGHT}
\newcommand{\MDGridCellAlign}{$MD_GRID_CELL_ALIGN}

\newcommand{\MDGridFontSetup}{%
  \ttfamily
  \ifdefined\setstretch\setstretch{1}\fi
  \fontsize{$MD_GRID_FONT_SIZE}{\MDGridCellHeight}\selectfont
}

\DefineVerbatimEnvironment{MDTerminalBlock}{Verbatim}{%
  breaklines=false,
  breakanywhere=false,
  obeytabs=true,
  tabsize=$MD_GRID_TABSIZE,
  xleftmargin=$MD_CODE_INDENT,
  formatcom=\MDGridFontSetup
}

\newenvironment{MDTextGrid}{%
  \par\begingroup
  \MDGridFontSetup
  \parindent=0pt
  \parskip=0pt
  \leftskip=$MD_CODE_INDENT\relax
  \offinterlineskip
  \ignorespaces
}{%
  \par\endgroup\ignorespacesafterend
}

\newcommand{\MDGridCell}[2][1]{%
  \makebox[\dimexpr #1\MDGridCellWidth\relax][\MDGridCellAlign]{#2}%
}
\newcommand{\MDGridRow}[1]{%
  \noindent\hbox{%
    \rule[-0.2\MDGridCellHeight]{0pt}{\MDGridCellHeight}%
    #1%
  }\par\nointerlineskip%
}
% Línea en blanco como pegamento: desaparece si cae al principio de página.
\newcommand{\MDGridBlank}{\par\vskip\MDGridCellHeight\relax}

% Inline code: borde por fragmento de linea; delimitadores sin espacios artificiales.
\usepackage{luacode}
% Enlaces: atributo independiente del contorno de codigo.
\newattribute\MDLinkAttr
\newbox\MDLinkMaskBox
\newcount\MDLinkMaskBoxNum \MDLinkMaskBoxNum=\MDLinkMaskBox
\newcount\MDLinkSerial
\DeclareRobustCommand{\MDLinkBegin}{\leavevmode\begingroup\global\advance\MDLinkSerial by 1\MDLinkAttr=\number\MDLinkSerial\relax}
\DeclareRobustCommand{\MDLinkEnd}{\endgroup}
\newattribute\MDInlineAttr
\newcount\MDInlineSerial
\def\MDInlineBegin{\leavevmode\begingroup\global\advance\MDInlineSerial by 1\MDInlineAttr=\number\MDInlineSerial\relax}
\def\MDInlineEnd{\endgroup}
\DeclareRobustCommand{\MDInlineWord}[1]{\hbox{\kern$MD_INLINE_CODE_PAD_X\strut\ttfamily #1\kern$MD_INLINE_CODE_PAD_X}}
\begin{luacode*}
local attr = luatexbase.attributes.MDInlineAttr
local linkattr = luatexbase.attributes.MDLinkAttr
local link_offset = tex.sp("$MD_LINK_UNDERLINE_OFFSET")
local link_thickness = tex.sp("$MD_LINK_UNDERLINE_THICKNESS")
local link_skip_mode = "$MD_LINK_SKIP_MODE"
local link_halo_width = tex.sp("$MD_LINK_HALO_WIDTH")
local link_halo_color = "$MD_LINK_HALO_COLOR"
local link_form_margin = tex.sp("$MD_LINK_FORM_MARGIN")
local link_halo_mark = "$MD_LINK_HALO_MARK"
local link_debug = "$MD_LINK_DEBUG" == "1"
local link_skip_margin = tex.sp("$MD_LINK_SKIP_MARGIN")
local sp = 65781.76
local padtop = tex.sp("$MD_INLINE_CODE_PAD_TOP")
local padbottom = tex.sp("$MD_INLINE_CODE_PAD_BOTTOM")
local radius = tex.sp("$MD_INLINE_CODE_RADIUS")
local function bp(x) return string.format("%.5f", x/sp) end
local function width(n, line)
  if n.id == node.id("glue") then
    local w = n.width
    if line.glue_sign == 1 and n.stretch_order == line.glue_order then
      w = w + n.stretch * line.glue_set
    elseif line.glue_sign == 2 and n.shrink_order == line.glue_order then
      w = w - n.shrink * line.glue_set
    end
    return w
  end
  return n.width or 0
end
local function outline(w, h, d)
  -- Ajuste optico v2.5.4: contraer solo el contorno, no la caja tipografica.
  local left, right = tex.sp("1pt"), w - tex.sp("1pt")
  local bottom, top = -d + padbottom + tex.sp("2pt"), h + padtop - tex.sp("1pt")
  local r = math.max(0, math.min(radius, (right-left)/2, (top-bottom)/2))
  local c = 0.55228475 * r
  local path = string.format(
    "q 0.72 G 0.4 w %s %s m %s %s l %s %s %s %s %s %s c %s %s l %s %s %s %s %s %s c %s %s l %s %s %s %s %s %s c %s %s l %s %s %s %s %s %s c h S Q",
    bp(left+r),bp(bottom), bp(right-r),bp(bottom),
    bp(right-r+c),bp(bottom),bp(right),bp(bottom+r-c),bp(right),bp(bottom+r),
    bp(right),bp(top-r),
    bp(right),bp(top-r+c),bp(right-r+c),bp(top),bp(right-r),bp(top),
    bp(left+r),bp(top),
    bp(left+r-c),bp(top),bp(left),bp(top-r+c),bp(left),bp(top-r),
    bp(left),bp(bottom+r),
    bp(left),bp(bottom+r-c),bp(left+r-c),bp(bottom),bp(left+r),bp(bottom))
  local literal = node.new("whatsit", "pdf_literal")
  literal.mode = 0 -- setorigin: coordenadas relativas a la posicion del nodo
  literal.data = path
  return literal
end
local function decorate(head)
  local function visit(box)
    local line = box
    -- Solo cajas que contienen palabras MDInlineWord directamente.
    -- Evita decorar los glifos internos de cada palabra.
    local contains_words = false
    for child in node.traverse(line.head or line.list) do
      if child.id == node.id("hlist") and (node.has_attribute(child,attr) or 0) > 0 then
        contains_words = true; break
      end
    end
    if contains_words then
    local first, last, runid, w, h, d = nil,nil,nil,0,0,0
    local n = line.head or line.list
    local function flush()
      if first then
        local lit = outline(w,h,d)
        line.head = node.insert_before(line.head or line.list, first, lit)
        first,last,runid,w,h,d = nil,nil,nil,0,0,0
      end
    end
    while n do
      local nextnode = n.next
      local id = node.has_attribute(n,attr)
      if id and id > 0 then
        if runid and runid ~= id then flush() end
        if not first then first = n; runid = id end
        last=n; w=w+width(n,line)
        h=math.max(h,n.height or 0);d=math.max(d,n.depth or 0)
      elseif runid and n.id == node.id("glue") and nextnode and node.has_attribute(nextnode,attr) == runid then
        w=w+width(n,line)
      else
        flush()
      end
      n=nextnode
    end
    flush()
    end
    for child in node.traverse(line.head or line.list) do
      if child.id == node.id("hlist") or child.id == node.id("vlist") then
        visit(child)
      end
    end
  end
  for n in node.traverse(head) do
    if n.id == node.id("hlist") or n.id == node.id("vlist") then visit(n) end
  end
  return head
end
-- Subrayado de enlaces: un segmento por linea, independiente de las anotaciones PDF.
-- Agrupa los nodos con el mismo atributo MDLinkAttr; el origen del trazo es local a la
-- hlist (literal pdf en modo origen) y la longitud se mide con node.dimensions.
-- Tramos (x0, x1) de la línea que quedan libres. Aproximación de "skip ink": bajo cada glifo
-- cuya profundidad (según la métrica de la fuente) llega al trazo se omite todo su avance
-- más un margen; no se mira el contorno real del glifo.
local function link_segments(box, first, last)
  local gs, gsign, gord = box.glue_set, box.glue_sign, box.glue_order
  local stop = last.next
  local total = node.dimensions(gs, gsign, gord, first, stop)
  if total <= 0 then return {} end
  if link_skip_mode ~= "advance" then return { {0, total} } end
  local threshold = link_offset - link_thickness / 2
  local gaps, n = {}, first
  while n and n ~= stop do
    if n.id == node.id("glyph") then
      local tfm = font.getfont(n.font)
      local ch = tfm and tfm.characters and tfm.characters[n.char]
      if ch and (ch.depth or 0) > threshold then
        local x0 = node.dimensions(gs, gsign, gord, first, n)
        local w  = node.dimensions(gs, gsign, gord, n, n.next)
        gaps[#gaps + 1] = { x0 - link_skip_margin, x0 + w + link_skip_margin }
      end
    end
    n = n.next
  end
  local segs, pos = {}, 0
  for _, g in ipairs(gaps) do
    local a, b = math.max(g[1], 0), math.min(g[2], total)
    if a - pos >= link_thickness then segs[#segs + 1] = { pos, a } end
    if b > pos then pos = b end
  end
  if total - pos >= link_thickness then segs[#segs + 1] = { pos, total } end
  return segs
end

-- Modo halo: copia sin posición (caja de anchura cero) de los glifos del enlace, pintada con trazo
-- (Tr 1) y marcada con ActualText vacío o como Artifact (MD_LINK_HALO_MARK). Va entre la línea y el
-- texto, que se pinta después. Para que la copia coincida con el original: el glue se convierte en un
-- kern de su anchura efectiva tras la justificación, de los discretionary se copia la parte sin salto
-- (replace), y los emojis (hlist, rule) se sustituyen por un kern de su anchura. Corrección de Samuel.
local function link_halo(box, first, last)
  local G, H, R = node.id("glyph"), node.id("hlist"), node.id("rule")
  local S, K = node.id("glue"), node.id("kern")
  local D = node.id("disc")

  local list, tail

  local function push(n)
    if not list then
      list, tail = n, n
    else
      list, tail = node.insert_after(list, tail, n)
    end
  end

  -- Anchura efectiva de un glue después de la justificación.
  local function effective_glue(n)
    local width = n.width

    if box.glue_sign == 1 and
       n.stretch_order == box.glue_order then
      width = width + box.glue_set * n.stretch

    elseif box.glue_sign == 2 and
           n.shrink_order == box.glue_order then
      width = width - box.glue_set * n.shrink
    end

    return width
  end

  -- Contar glifos en una lista de nodos.
  local function count_glyphs(head)
    local count = 0

    if head then
      for n in node.traverse(head) do
        if n.id == G then
          count = count + 1
        end
      end
    end

    return count
  end

  -- Activar halo.
  local lit_on = node.new("whatsit", "pdf_literal")
  lit_on.mode = 0

  local begin_mark =
    (link_halo_mark == "artifact")
    and "/Artifact BMC"
    or "/Span <</ActualText <FEFF>>> BDC"

  lit_on.data = string.format(
    "%s %s RG %s w 1 J 1 j 1 Tr",
    begin_mark,
    link_halo_color,
    bp(link_halo_width)
  )

  push(lit_on)

  -- Copiar los nodos del enlace.
  local n, stop = first, last.next

  while n and n ~= stop do
    local c

    if n.id == G then
      c = node.copy(n)

      if link_debug then
        texio.write_nl("term and log", string.format("[HALO] glyph char=%s font=%s expansion=%s",
          tostring(n.char), tostring(n.font), tostring(n.expansion)))
      end

    elseif n.id == K then
      c = node.copy(n)

    elseif n.id == S then
      c = node.new("kern")
      c.kern = math.floor(effective_glue(n) + 0.5)

    elseif n.id == H or n.id == R then
      c = node.new("kern")
      c.kern = n.width

  elseif n.id == D then
    -- Copiar los glifos de la alternativa sin salto.
    if n.replace then
    for r in node.traverse(n.replace) do
      if r.id == G or r.id == K then
      local copy = node.copy(r)
      node.unset_attribute(copy, linkattr)
      node.unset_attribute(copy, attr)
      push(copy)
      end
    end
    end

    else
      -- Diagnóstico de otros nodos descartados.
      if link_debug then
        texio.write_nl("term and log", string.format("[HALO] Nodo omitido: %s (subtype=%s)",
          node.type(n.id), tostring(n.subtype)))
      end
    end

    if c then
      node.unset_attribute(c, linkattr)
      node.unset_attribute(c, attr)
      push(c)
    end

    n = n.next
  end

  -- Desactivar halo.
  local lit_off = node.new("whatsit", "pdf_literal")
  lit_off.mode = 0
  lit_off.data = "0 Tr 0 G 1 w 0 J 0 j EMC"

  push(lit_off)

  -- Caja de anchura cero.
  local h = node.new("hlist")

  h.head = list
  h.width, h.height, h.depth = 0, 0, 0

  h.glue_set   = box.glue_set
  h.glue_sign  = box.glue_sign
  h.glue_order = box.glue_order

  return h
end

-- Modo mask: dos formularios por segmento. El de máscara contiene un rectángulo blanco y los glifos en
-- negro con trazo; el de subrayado dibuja la línea con un ExtGState cuyo SMask (luminosidad) apunta a él.
-- El número de objeto de la máscara es pdf.maxobjnum()+1 justo antes de guardarla de forma inmediata.
local function link_mask_underline(box, first, last, total)
  local G, H, R = node.id("glyph"), node.id("hlist"), node.id("rule")
  local S, K = node.id("glue"), node.id("kern")
  local reg = tex.count["MDLinkMaskBoxNum"]
  -- Ambos formularios tienen el origen a la altura de la línea y sin profundidad (así LuaTeX no
  -- desplaza su contenido y la máscara y el subrayado comparten el mismo espacio): la línea se
  -- dibuja a y = grosor, dentro de una banda de 2*grosor; los glifos de la máscara se elevan
  -- offset+grosor, y el conjunto se baja esa misma cantidad al colocarlo en la línea.
  local band = 2 * link_thickness
  local drop = link_offset + link_thickness
  local function lit(data)
    local l = node.new("whatsit", "pdf_literal"); l.mode = 0; l.data = data; return l
  end
  local list, tail
  local function push(n)
    if not list then list, tail = n, n else list, tail = node.insert_after(list, tail, n) end
  end
  local begin_mark = (link_halo_mark == "artifact") and "/Artifact BMC" or "/Span <</ActualText <FEFF>>> BDC"
  push(lit(string.format("%s 0 g 0 G %s w 1 J 1 j 2 Tr", begin_mark, bp(link_halo_width))))
  local n, stop = first, last.next
  while n and n ~= stop do
    local c
    if n.id == G or n.id == S or n.id == K then
      c = node.copy(n)
    elseif n.id == H or n.id == R then
      c = node.new("kern"); c.kern = n.width
    end
    if c then
      node.unset_attribute(c, linkattr); node.unset_attribute(c, attr)
      push(c)
    end
    n = n.next
  end
  push(lit("0 Tr EMC"))
  local run = node.new("hlist")
  run.head = list
  run.width, run.height, run.depth = 0, 0, 0
  run.glue_set, run.glue_sign, run.glue_order = box.glue_set, box.glue_sign, box.glue_order
  run.shift = -drop
  local bg = lit(string.format("1 g 0 0 %s %s re f", bp(total), bp(band)))
  bg.next = run; run.prev = bg
  local mbox = node.new("hlist")
  mbox.head = bg
  mbox.width, mbox.height, mbox.depth = total, band, 0
  tex.setbox("global", reg, mbox)
  local mask_obj = pdf.maxobjnum() + 1
  tex.saveboxresource(reg, "/Group << /S /Transparency /CS /DeviceGray >>", "", true)
  local ubox = node.new("hlist")
  ubox.head = lit(string.format("/MDGS gs 0 G %s w 0 %s m %s %s l S",
    bp(link_thickness), bp(link_thickness), bp(total), bp(link_thickness)))
  ubox.width, ubox.height, ubox.depth = total, band, 0
  tex.setbox("global", reg, ubox)
  local uidx = tex.saveboxresource(reg, "",
    string.format("/ExtGState << /MDGS << /Type /ExtGState /SMask << /Type /Mask /S /Luminosity /G %d 0 R >> >> >>", mask_obj),
    true)
  tex.setbox("global", reg, nil)
  local use = tex.useboxresource(uidx)
  local holder = node.new("hlist")
  holder.head = use
  holder.width, holder.height, holder.depth = 0, 0, 0
  holder.shift = drop
  return holder
end

-- Modo form: los nodos reales del enlace (no copias) se empaquetan en un formulario PDF que se coloca dos
-- veces: en una caja de anchura cero, con trazo (halo) y ActualText vacío, y después con su anchura real.
-- Las marcas de anotación o destino (whatsit que no es pdf_literal) deben quedar fuera: si el tramo las
-- contiene no se aplica. Devuelve true si transformó el tramo.
local function link_form_apply(box, first, last)
  local Wt, lit_sub = node.id("whatsit"), node.subtype("pdf_literal")
  local n = first
  while n do
    if n.id == Wt and n.subtype ~= lit_sub then return false end
    if n == last then break end
    n = n.next
  end
  local reg = tex.count["MDLinkMaskBoxNum"]
  local prev, nxt = first.prev, last.next
  last.next = nil; first.prev = nil
  if prev then prev.next = nxt else box.head = nxt end
  if nxt then nxt.prev = prev end
  local seg = node.new("hlist")
  seg.head = first
  seg.width = node.dimensions(box.glue_set, box.glue_sign, box.glue_order, first, nil)
  seg.height, seg.depth = box.height, box.depth
  seg.glue_set, seg.glue_sign, seg.glue_order = box.glue_set, box.glue_sign, box.glue_order
  tex.setbox("global", reg, seg)
  local idx = tex.saveboxresource(reg, "", "", true, nil, link_form_margin)
  tex.setbox("global", reg, nil)
  local function lit(d) local l = node.new("whatsit", "pdf_literal"); l.mode = 0; l.data = d; return l end
  local begin_mark = (link_halo_mark == "artifact") and "/Artifact BMC" or "/Span <</ActualText <FEFF>>> BDC"
  local on = lit(string.format("%s %s RG %s w 1 J 1 j 1 Tr", begin_mark, link_halo_color, bp(link_halo_width)))
  local off = lit("0 Tr EMC")
  local use1 = tex.useboxresource(idx)
  on.next = use1; use1.prev = on; use1.next = off; off.prev = use1
  local halo = node.new("hlist")
  halo.head = on
  halo.width, halo.height, halo.depth = 0, 0, 0
  local solid = tex.useboxresource(idx)
  halo.next = solid; solid.prev = halo
  solid.next = nxt; if nxt then nxt.prev = solid end
  if prev then prev.next = halo; halo.prev = prev else box.head = halo; halo.prev = nil end
  return true
end

local function underline_links(head)
  local H, V = node.id("hlist"), node.id("vlist")
  local G, R = node.id("glyph"), node.id("rule")
  local S, K = node.id("glue"), node.id("kern")
  local P, D, W = node.id("penalty"), node.id("disc"), node.id("whatsit")
  local function link_id(n)
    local id = node.has_attribute(n, linkattr)
    return (id and id > 0) and id or nil
  end
  local function visit(box)
    local list = box.head or box.list
    if not list then return end
    if box.id == H then
      local first, last, active = nil, nil, nil
      local function flush()
        if first and last and link_skip_mode == "mask" then
          local total = node.dimensions(box.glue_set, box.glue_sign, box.glue_order, first, last.next)
          if total > 0 then
            box.head = node.insert_before(box.head or box.list, first,
              link_mask_underline(box, first, last, total))
          end
        elseif first and last then
          local ops = {}
          for _, seg in ipairs(link_segments(box, first, last)) do
            ops[#ops + 1] = string.format("%s %s m %s %s l S",
              bp(seg[1]), bp(-link_offset), bp(seg[2]), bp(-link_offset))
          end
          if #ops > 0 then
            local lit = node.new("whatsit", "pdf_literal")
            lit.mode = 0
            lit.data = string.format("q 0 G %s w %s Q", bp(link_thickness), table.concat(ops, " "))
            box.head = node.insert_before(box.head or box.list, first, lit)
            if link_skip_mode == "halo" then
              box.head = node.insert_before(box.head or box.list, first, link_halo(box, first, last))
            elseif link_skip_mode == "form" then
              link_form_apply(box, first, last)
            elseif link_skip_mode == "paint" then
              local on = node.new("whatsit", "pdf_literal")
              on.mode = 2 -- direct: no cambia el origen ni cierra el objeto de texto
              on.data = string.format("%s RG %s w 2 Tr", link_halo_color, bp(link_halo_width))
              local off = node.new("whatsit", "pdf_literal")
              off.mode = 2
              off.data = "0 Tr"
              box.head = node.insert_before(box.head or box.list, first, on)
              node.insert_after(box.head or box.list, last, off)
            end
          end
        end
        first, last, active = nil, nil, nil
      end
      local n = list
      while n do
        local nextnode = n.next
        local visible = n.id == G or n.id == H or n.id == R
        if visible then
          local id = link_id(n)
          if id then
            if active and active ~= id then flush() end
            if not first then first, active = n, id end
            last = n
          else
            flush()
          end
        elseif active and (n.id == S or n.id == K or n.id == P or
                           n.id == D or n.id == W) then
          local probe = nextnode
          while probe and (probe.id == S or probe.id == K or
                           probe.id == P or probe.id == D or probe.id == W) do
            probe = probe.next
          end
          if not probe or link_id(probe) ~= active then flush() end
        else
          flush()
        end
        n = nextnode
      end
      flush()
    end
    for child in node.traverse(box.head or box.list) do
      -- Las hlist con atributo de enlace se miden como una unidad.
      local atomic = child.id == H and link_id(child) ~= nil
      if (child.id == H or child.id == V) and not atomic then
        visit(child)
      end
    end
  end
  for n in node.traverse(head) do
    if n.id == H or n.id == V then visit(n) end
  end
  return head
end
luatexbase.add_to_callback("pre_output_filter", underline_links, "md2pdf.link.underlines")
-- En shipout ya existen tanto las lineas de parrafo como las celdas de tabla.
luatexbase.add_to_callback("pre_output_filter",decorate,"md2pdf.inline.contours")
\end{luacode*}
% Citas: sangria compacta; la fuente se selecciona por contexto Lua.
\renewenvironment{quote}{%
  \list{}{\setlength{\leftmargin}{$MD_QUOTE_INDENT}%
           \setlength{\rightmargin}{0pt}}%
  \item\relax
}{\endlist}

% Smart horizontal rules / smart-lines ---------------------------------------
\newlength{\SmartHRTopThreshold}
\setlength{\SmartHRTopThreshold}{0.5\baselineskip}
\definecolor{SmartHRGray}{gray}{$SMART_HR_GRAY}
\newlength{\SmartHRWidth}
\setlength{\SmartHRWidth}{$SMART_HR_WIDTH}
\newlength{\SmartHRThickness}
\setlength{\SmartHRThickness}{$SMART_HR_THICKNESS}
\DeclareRobustCommand{\DrawSmartHorizontalRule}{%
  \noindent
  \makebox[\linewidth][c]{\textcolor{SmartHRGray}{\rule{\SmartHRWidth}{\SmartHRThickness}}}%
  \par
}
\DeclareRobustCommand{\SmartHorizontalRule}[1][$SMART_HR_KEEP_LINES]{%
  \par
  \Needspace{\dimexpr #1\baselineskip + $SMART_HR_NEEDSPACE_EXTRA\relax}%
  \ifdim\pagetotal<\SmartHRTopThreshold
    \relax
  \else
    \nobreak
    \DrawSmartHorizontalRule
    \nobreak
  \fi
}

\DeclareRobustCommand{\SmartBeforeCodeBlock}{%
  \ifnum\MDVerticalMatrix=0\relax\par\addvspace{\dimexpr\parskip+$MD_CODE_SPACE_BEFORE\relax}\fi%
}
\DeclareRobustCommand{\SmartAfterCodeBlock}[1][${SMART_CODE_AFTER_LINES}]{%
  \ifnum\MDVerticalMatrix=0\relax\par\addvspace{\dimexpr\parskip+$MD_CODE_SPACE_AFTER\relax}\fi%
  \Needspace{\dimexpr #1\baselineskip\relax}%
}


% Matriz como unico espaciado exterior: las restricciones de pagina siguen independientes.
% longtable solo define LTpre/LTpost cuando se carga el paquete.
% Los documentos sin tablas no deben fallar al comenzar.
\AtBeginDocument{%
  \ifdefined\LTpre\setlength{\LTpre}{0pt}\fi
  \ifdefined\LTpost\setlength{\LTpost}{0pt}\fi
}
\AtBeginDocument{\KOMAoptions{parskip=false}\setlength{\parskip}{0pt}\setlength{\parindent}{0pt}}
\makeatletter
\def\MDZeroListGlue{\topsep=0pt\partopsep=0pt\parsep=0pt\itemsep=0pt}
\AddToHook{env/quote/begin}{\MDZeroListGlue}
\makeatother
\newcount\MDVerticalMatrix
\MDVerticalMatrix=$MD_VERTICAL_MATRIX\relax
\DeclareRobustCommand{\MDTransitionSpace}[1]{\par\addvspace{#1}}
% Separacion exterior de listas de primer nivel (filtro Lua).
\DeclareRobustCommand{\MDListBefore}{%
  \ifnum\MDVerticalMatrix=0\relax\par\addvspace{\dimexpr\parskip+$MD_LIST_SPACE_BEFORE\relax}\fi%
}
\DeclareRobustCommand{\MDListAfter}{%
  \ifnum\MDVerticalMatrix=0\relax\par\addvspace{\dimexpr\parskip+$MD_LIST_SPACE_AFTER\relax}\fi%
}
% Separacion exterior de tablas: no cambia la division interna de longtable.
\DeclareRobustCommand{\MDTableBefore}{%
  \ifnum\MDVerticalMatrix=0\relax\par\addvspace{\dimexpr\parskip+$MD_TABLE_SPACE_BEFORE\relax}\fi%
}
\DeclareRobustCommand{\MDTableAfter}{%
  \ifnum\MDVerticalMatrix=0\relax\par\addvspace{\dimexpr\parskip+$MD_TABLE_SPACE_AFTER\relax}\fi%
}
% Emoji color vectorial OpenMoji/PDF + ActualText ----------------------------
\newsavebox{\EmojiImageBox}
\DeclareRobustCommand{\EmojiImage}[3]{%
  \sbox{\EmojiImageBox}{\raisebox{-0.3em}{\includegraphics[height=1.4em]{#1}}}%
  \hbox{%
  \BeginAccSupp{method=hex,unicode,ActualText=#2}%
    \makebox[0pt][l]{\usebox{\EmojiImageBox}}%
    \makebox[\wd\EmojiImageBox][c]{%
      \begingroup
        \EmojiTextFont
        \pdfextension literal direct {3 Tr}%
        #3%
        \pdfextension literal direct {0 Tr}%
      \endgroup
    }%
  \EndAccSupp{}%
  }%
}

% Heading styling (KOMA) ---------------------------------------------------
% v4: cada nivel activa su rol tipográfico completo; WordSpace se aplica con \spaceskip. No se fuerza \bfseries:
% Markdown ** / * / *** selecciona BoldFont / ItalicFont / BoldItalicFont
% dentro de la familia del propio header.
\RedeclareSectionCommand[
  font=\normalfont\MDHOneFont\MDSetWordSpace{$MD_H1_WORD_SPACE}\color{MDHeadingColor1}\MDHeading{$MD_H1_SIZE}{$MD_H1_BASELINE},
  beforeskip=0pt,
  afterskip=1sp,
  runin=false,
  afterindent=false
]{section}

\RedeclareSectionCommand[
  font=\normalfont\MDHTwoFont\MDSetWordSpace{$MD_H2_WORD_SPACE}\color{MDHeadingColor2}\MDHeading{$MD_H2_SIZE}{$MD_H2_BASELINE},
  beforeskip=0pt,
  afterskip=1sp,
  runin=false,
  afterindent=false
]{subsection}

\RedeclareSectionCommand[
  font=\normalfont\MDHThreeFont\MDSetWordSpace{$MD_H3_WORD_SPACE}\color{MDHeadingColor3}\MDHeading{$MD_H3_SIZE}{$MD_H3_BASELINE},
  beforeskip=0pt,
  afterskip=1sp,
  runin=false,
  afterindent=false
]{subsubsection}

\RedeclareSectionCommand[
  font=\normalfont\MDHFourFont\MDSetWordSpace{$MD_H4_WORD_SPACE}\color{MDHeadingColor4}\MDHeading{$MD_H4_SIZE}{$MD_H4_BASELINE},
  beforeskip=0pt,
  afterskip=1sp,
  runin=false,
  afterindent=false
]{paragraph}

\RedeclareSectionCommand[
  font=\normalfont\MDHFiveFont\MDSetWordSpace{$MD_H5_WORD_SPACE}\color{MDHeadingColor5}\MDHeading{$MD_H5_SIZE}{$MD_H5_BASELINE},
  indent=0pt,
  beforeskip=0pt,
  afterskip=1sp,
  runin=false,
  afterindent=false
]{subparagraph}

\ifcsname DeclareNewSectionCommand\endcsname
  \DeclareNewSectionCommand[
    style=section,
    level=6,
    indent=0pt,
    beforeskip=0pt,
    afterskip=1sp,
    runin=false,
    afterindent=false,
    font=\normalfont\MDHSixFont\MDSetWordSpace{$MD_H6_WORD_SPACE}\color{MDHeadingColor6}\MDHeading{$MD_H6_SIZE}{$MD_H6_BASELINE},
    tocindent=10em,
    tocnumwidth=5em
  ]{subsubparagraph}
\fi

EOF_HEADER
}

generate_lua_filter() {
  cat > "$LUA_FILTER" <<'EOF_LUA'
  local font_ranges = {
  -- Roles de header v3. Los rangos son aproximaciones lógicas para la cascada;
  -- la cobertura real la decide la fuente en LuaLaTeX/fontspec.
  main = {
    {0x0020,0x007E},
    {0x00A0,0x00AC},
    {0x00AE,0x02B2},
    {0x02B4,0x02B4},
    {0x02B7,0x02BC},
    {0x02BF,0x02C0},
    {0x02C6,0x02C8},
    {0x02CA,0x02CC},
    {0x02CE,0x02D1},
    {0x02D4,0x02D4},
    {0x02D6,0x02DE},
    {0x02E0,0x02E9},
    {0x02EE,0x02EE},
    {0x0300,0x030D},
    {0x030F,0x030F},
    {0x0311,0x0313},
    {0x0316,0x0321},
    {0x0323,0x032D},
    {0x032F,0x0332},
    {0x0334,0x0336},
    {0x0339,0x033D},
    {0x0342,0x0342},
    {0x0345,0x0345},
    {0x035C,0x035C},
    {0x0361,0x0361},
    {0x0370,0x0377},
    {0x037A,0x037F},
    {0x0384,0x038A},
    {0x038C,0x038C},
    {0x038E,0x03A1},
    {0x03A3,0x03E1},
    {0x03F0,0x0479},
    {0x048A,0x052F},
    {0x0E3F,0x0E3F},
    {0x1D4A,0x1D4A},
    {0x1D6C,0x1D76},
    {0x1D7B,0x1D7B},
    {0x1D91,0x1D91},
    {0x1DBF,0x1DBF},
    {0x1DC4,0x1DC9},
    {0x1E02,0x1E05},
    {0x1E0A,0x1E0F},
    {0x1E12,0x1E13},
    {0x1E1E,0x1E1F},
    {0x1E24,0x1E25},
    {0x1E2E,0x1E2F},
    {0x1E36,0x1E37},
    {0x1E3C,0x1E41},
    {0x1E44,0x1E47},
    {0x1E4A,0x1E4D},
    {0x1E50,0x1E57},
    {0x1E5A,0x1E5B},
    {0x1E60,0x1E63},
    {0x1E6A,0x1E71},
    {0x1E78,0x1E79},
    {0x1E80,0x1E85},
    {0x1E92,0x1E93},
    {0x1E9E,0x1E9E},
    {0x1EA0,0x1EF9},
    {0x1F00,0x1F15},
    {0x1F18,0x1F1D},
    {0x1F20,0x1F45},
    {0x1F48,0x1F4D},
    {0x1F50,0x1F57},
    {0x1F59,0x1F59},
    {0x1F5B,0x1F5B},
    {0x1F5D,0x1F5D},
    {0x1F5F,0x1F7D},
    {0x1F80,0x1FB4},
    {0x1FB6,0x1FC4},
    {0x1FC6,0x1FD3},
    {0x1FD6,0x1FDB},
    {0x1FDD,0x1FEF},
    {0x1FF2,0x1FF4},
    {0x1FF6,0x1FFE},
    {0x2007,0x2008},
    {0x2010,0x2016},
    {0x2018,0x201A},
    {0x201C,0x201E},
    {0x2020,0x2022},
    {0x2026,0x2026},
    {0x2030,0x2030},
    {0x2039,0x203A},
    {0x203F,0x203F},
    {0x2044,0x2044},
    {0x204A,0x204A},
    {0x2070,0x2070},
    {0x2074,0x208E},
    {0x20A1,0x20A1},
    {0x20A6,0x20A6},
    {0x20A9,0x20AC},
    {0x20AF,0x20AF},
    {0x20B4,0x20B4},
    {0x20B9,0x20BA},
    {0x20BD,0x20BD},
    {0x210A,0x210A},
    {0x2113,0x2113},
    {0x2116,0x2116},
    {0x2122,0x2122},
    {0x2126,0x2126},
    {0x212E,0x212E},
    {0x2153,0x215F},
    {0x2190,0x2199},
    {0x21E6,0x21EA},
    {0x2202,0x2202},
    {0x2205,0x2206},
    {0x220F,0x220F},
    {0x2211,0x2212},
    {0x2215,0x2215},
    {0x2219,0x221A},
    {0x221E,0x221E},
    {0x222B,0x222B},
    {0x2248,0x2248},
    {0x2260,0x2260},
    {0x2264,0x2265},
    {0x22C5,0x22C5},
    {0x2326,0x2328},
    {0x232B,0x232B},
    {0x23CE,0x23CE},
    {0x23FB,0x23FE},
    {0x25AF,0x25AF},
    {0x25B2,0x25B2},
    {0x25B4,0x25B4},
    {0x25B6,0x25B6},
    {0x25B8,0x25B8},
    {0x25BA,0x25BA},
    {0x25BC,0x25BC},
    {0x25BE,0x25BE},
    {0x25C0,0x25C0},
    {0x25C2,0x25C2},
    {0x25C4,0x25C4},
    {0x25CA,0x25CA},
    {0x25CF,0x25CF},
    {0x27A1,0x27A1},
    {0x2981,0x2981},
    {0x2B05,0x2B07},
    {0x2B58,0x2B58},
    {0x2C64,0x2C66},
    {0x2C6D,0x2C6D},
    {0x2C71,0x2C73},
    {0xA789,0xA78D},
    {0xA7AA,0xA7AA},
    {0xA7AD,0xA7AE},
    {0xA7B2,0xA7B7},
    {0xAB53,0xAB53},
    {0xFB01,0xFB02},
    {0x01F310,0x01F310},
  },
  header = {
    {0x0020,0x007E},
    {0x00A0,0x00AC},
    {0x00AE,0x00FF},
    {0x0131,0x0131},
    {0x0152,0x0153},
    {0x0160,0x0161},
    {0x0178,0x0178},
    {0x017D,0x017E},
    {0x0192,0x0192},
    {0x02C6,0x02C7},
    {0x02C9,0x02C9},
    {0x02D0,0x02D0},
    {0x02D8,0x02DD},
    {0x0300,0x0304},
    {0x0307,0x0308},
    {0x030B,0x030C},
    {0x030F,0x030F},
    {0x034F,0x034F},
    {0x03C0,0x03C0},
    {0x1200,0x1248},
    {0x124A,0x124D},
    {0x1250,0x1256},
    {0x1258,0x1258},
    {0x125A,0x125D},
    {0x1260,0x1288},
    {0x128A,0x128D},
    {0x1290,0x12B0},
    {0x12B2,0x12B5},
    {0x12B8,0x12BE},
    {0x12C0,0x12C0},
    {0x12C2,0x12C5},
    {0x12C8,0x12D6},
    {0x12D8,0x1310},
    {0x1312,0x1315},
    {0x1318,0x135A},
    {0x135D,0x137C},
    {0x1380,0x1399},
    {0x2000,0x200A},
    {0x2010,0x2015},
    {0x2018,0x201A},
    {0x201C,0x201E},
    {0x2020,0x2022},
    {0x2026,0x2029},
    {0x202F,0x2030},
    {0x2039,0x203B},
    {0x2044,0x2044},
    {0x2070,0x2070},
    {0x2074,0x2079},
    {0x2080,0x2089},
    {0x20AC,0x20AC},
    {0x2122,0x2122},
    {0x2126,0x2126},
    {0x2202,0x2202},
    {0x2205,0x2206},
    {0x220F,0x220F},
    {0x2211,0x2212},
    {0x2219,0x221A},
    {0x221E,0x221E},
    {0x222B,0x222B},
    {0x2248,0x2248},
    {0x2260,0x2260},
    {0x2264,0x2265},
    {0x2423,0x2423},
    {0x2460,0x2468},
    {0x25CA,0x25CA},
    {0x25CC,0x25CC},
    {0x2713,0x2713},
    {0x2D80,0x2D96},
    {0x2DA0,0x2DA6},
    {0x2DA8,0x2DAE},
    {0x2DB0,0x2DB6},
    {0x2DB8,0x2DBE},
    {0x2DC0,0x2DC6},
    {0x2DC8,0x2DCE},
    {0x2DD0,0x2DD6},
    {0x2DD8,0x2DDE},
    {0xAB01,0xAB06},
    {0xAB09,0xAB0E},
    {0xAB11,0xAB16},
    {0xAB20,0xAB26},
    {0xAB28,0xAB2E},
    {0xE494,0xE494},
    {0xE496,0xE496},
    {0xFB01,0xFB02},
    {0xFE00,0xFE0F},
    {0xFFFC,0xFFFD},
    {0x01E7E0,0x01E7E6},
    {0x01E7E8,0x01E7EB},
    {0x01E7ED,0x01E7EE},
    {0x01E7F0,0x01E7FE},
  },
  mono = {
    {0x0020,0x007E},
    {0x00A0,0x00AC},
    {0x00AE,0x024F},
    {0x0292,0x0292},
    {0x02BC,0x02BC},
    {0x02C6,0x02C7},
    {0x02C9,0x02C9},
    {0x02D8,0x02DD},
    {0x0311,0x0311},
    {0x0384,0x0386},
    {0x0388,0x038A},
    {0x038C,0x038C},
    {0x038E,0x03A1},
    {0x03A3,0x03CE},
    {0x0400,0x045F},
    {0x0462,0x0463},
    {0x0472,0x0475},
    {0x048A,0x04F9},
    {0x1E80,0x1E85},
    {0x1EF2,0x1EF3},
    {0x1F00,0x1F15},
    {0x1F18,0x1F1D},
    {0x1F20,0x1F45},
    {0x1F48,0x1F4D},
    {0x1F50,0x1F57},
    {0x1F59,0x1F59},
    {0x1F5B,0x1F5B},
    {0x1F5D,0x1F5D},
    {0x1F5F,0x1F7D},
    {0x1F80,0x1FB4},
    {0x1FB6,0x1FC4},
    {0x1FC6,0x1FD3},
    {0x1FD6,0x1FDB},
    {0x1FDD,0x1FEF},
    {0x1FF2,0x1FF4},
    {0x1FF6,0x1FFE},
    {0x2013,0x2015},
    {0x2018,0x201A},
    {0x201C,0x201E},
    {0x2020,0x2022},
    {0x2026,0x2026},
    {0x2030,0x2030},
    {0x2039,0x203A},
    {0x2044,0x2044},
    {0x2070,0x2070},
    {0x2074,0x2079},
    {0x2080,0x2089},
    {0x20AC,0x20AC},
    {0x20AE,0x20AE},
    {0x20B4,0x20B4},
    {0x20B9,0x20B9},
    {0x2113,0x2113},
    {0x2116,0x2116},
    {0x2122,0x2122},
    {0x2126,0x2126},
    {0x212E,0x212E},
    {0x2153,0x215E},
    {0x2202,0x2202},
    {0x2206,0x2206},
    {0x220F,0x220F},
    {0x2211,0x2212},
    {0x2215,0x2215},
    {0x2219,0x221A},
    {0x221E,0x221E},
    {0x222B,0x222B},
    {0x2248,0x2248},
    {0x2260,0x2260},
    {0x2264,0x2265},
    {0x2500,0x2500},
    {0x2502,0x2502},
    {0x250C,0x250C},
    {0x2510,0x2510},
    {0x2514,0x2514},
    {0x2518,0x2518},
    {0x251C,0x251C},
    {0x2524,0x2524},
    {0x252C,0x252C},
    {0x2534,0x2534},
    {0x253C,0x253C},
    {0x2550,0x256C},
    {0x2588,0x2588},
    {0x2591,0x2593},
    {0x25CA,0x25CA},
    {0xE0FF,0xE0FF},
    {0xEFFD,0xEFFD},
    {0xF000,0xF002},
    {0xF506,0xF511},
    {0xF80A,0xF81D},
    {0xFB01,0xFB02},
    {0xFFFD,0xFFFD},
  },
  emojifont = {
    {0x0020,0x0020},
    {0x0023,0x0023},
    {0x002A,0x002A},
    {0x002D,0x002D},
    {0x0030,0x0039},
    {0x00A9,0x00A9},
    {0x00AE,0x00AE},
    {0x203C,0x203C},
    {0x2049,0x2049},
    {0x20E3,0x20E3},
    {0x2117,0x2117},
    {0x2120,0x2120},
    {0x2122,0x2122},
    {0x2139,0x2139},
    {0x2194,0x2199},
    {0x21A9,0x21AA},
    {0x229C,0x229C},
    {0x231A,0x231B},
    {0x2328,0x2328},
    {0x23CF,0x23CF},
    {0x23E9,0x23F3},
    {0x23F8,0x23FE},
    {0x24C2,0x24C2},
    {0x25A1,0x25A1},
    {0x25AA,0x25AE},
    {0x25B6,0x25B6},
    {0x25C0,0x25C0},
    {0x25C9,0x25C9},
    {0x25D0,0x25D1},
    {0x25E7,0x25EA},
    {0x25ED,0x25EE},
    {0x25FB,0x25FE},
    {0x2600,0x2605},
    {0x260E,0x260E},
    {0x2611,0x2611},
    {0x2614,0x2615},
    {0x2618,0x2618},
    {0x261D,0x261D},
    {0x2620,0x2620},
    {0x2622,0x2623},
    {0x2626,0x2626},
    {0x262A,0x262A},
    {0x262E,0x262F},
    {0x2638,0x263A},
    {0x2640,0x2640},
    {0x2642,0x2642},
    {0x2648,0x2660},
    {0x2663,0x2663},
    {0x2665,0x2666},
    {0x2668,0x2668},
    {0x267B,0x267B},
    {0x267E,0x267F},
    {0x2692,0x2697},
    {0x2699,0x2699},
    {0x269B,0x269C},
    {0x26A0,0x26A1},
    {0x26A7,0x26A7},
    {0x26AA,0x26AB},
    {0x26B0,0x26B1},
    {0x26BD,0x26BE},
    {0x26C4,0x26C5},
    {0x26C8,0x26C8},
    {0x26CE,0x26CF},
    {0x26D1,0x26D1},
    {0x26D3,0x26D4},
    {0x26E9,0x26EA},
    {0x26F0,0x26F5},
    {0x26F7,0x26FA},
    {0x26FD,0x26FD},
    {0x2702,0x2702},
    {0x2705,0x2705},
    {0x2708,0x270D},
    {0x270F,0x270F},
    {0x2712,0x2712},
    {0x2714,0x2714},
    {0x2716,0x2716},
    {0x271D,0x271D},
    {0x2721,0x2721},
    {0x2728,0x2728},
    {0x2733,0x2734},
    {0x2744,0x2744},
    {0x2747,0x2747},
    {0x274C,0x274C},
    {0x274E,0x274E},
    {0x2753,0x2755},
    {0x2757,0x2757},
    {0x2763,0x2764},
    {0x2795,0x2797},
    {0x27A1,0x27A1},
    {0x27B0,0x27B0},
    {0x27BF,0x27BF},
    {0x2934,0x2935},
    {0x2B05,0x2B07},
    {0x2B0C,0x2B0D},
    {0x2B1B,0x2B1C},
    {0x2B1F,0x2B24},
    {0x2B2E,0x2B2F},
    {0x2B50,0x2B50},
    {0x2B55,0x2B55},
    {0x2B58,0x2B58},
    {0x2B8F,0x2B8F},
    {0x2BBA,0x2BBC},
    {0x2BC3,0x2BC4},
    {0x2BEA,0x2BEB},
    {0x3030,0x3030},
    {0x303D,0x303D},
    {0x3297,0x3297},
    {0x3299,0x3299},
    {0xE000,0xE004},
    {0xE006,0xE009},
    {0xE010,0xE011},
    {0xE040,0xE070},
    {0xE080,0xE09C},
    {0xE09E,0xE0B4},
    {0xE0C0,0xE0CC},
    {0xE0FF,0xE10D},
    {0xE140,0xE14A},
    {0xE150,0xE157},
    {0xE181,0xE189},
    {0xE1C0,0xE1C4},
    {0xE1C6,0xE1DA},
    {0xE200,0xE216},
    {0xE240,0xE269},
    {0xE280,0xE283},
    {0xE2C0,0xE2C4},
    {0xE2C6,0xE2DA},
    {0xE300,0xE303},
    {0xE305,0xE30F},
    {0xE312,0xE316},
    {0xE318,0xE322},
    {0xE324,0xE329},
    {0xE32B,0xE32B},
    {0xE340,0xE348},
    {0xE380,0xE381},
    {0xE420,0xE435},
    {0xF000,0xF000},
    {0xF77A,0xF77A},
    {0xF8FF,0xF8FF},
    {0xFE0F,0xFE0F},
    {0x01F004,0x01F004},
    {0x01F0CF,0x01F0CF},
    {0x01F10D,0x01F10F},
    {0x01F12F,0x01F12F},
    {0x01F16D,0x01F171},
    {0x01F17E,0x01F17F},
    {0x01F18E,0x01F18E},
    {0x01F191,0x01F19A},
    {0x01F1E6,0x01F1FF},
    {0x01F201,0x01F202},
    {0x01F21A,0x01F21A},
    {0x01F22F,0x01F22F},
    {0x01F232,0x01F23A},
    {0x01F250,0x01F251},
    {0x01F260,0x01F265},
    {0x01F300,0x01F321},
    {0x01F324,0x01F393},
    {0x01F396,0x01F397},
    {0x01F399,0x01F39B},
    {0x01F39E,0x01F3F0},
    {0x01F3F3,0x01F3F5},
    {0x01F3F7,0x01F4FD},
    {0x01F4FF,0x01F53D},
    {0x01F549,0x01F54E},
    {0x01F550,0x01F567},
    {0x01F56F,0x01F570},
    {0x01F573,0x01F57A},
    {0x01F587,0x01F587},
    {0x01F58A,0x01F58D},
    {0x01F590,0x01F590},
    {0x01F595,0x01F596},
    {0x01F5A4,0x01F5A5},
    {0x01F5A8,0x01F5A8},
    {0x01F5B1,0x01F5B2},
    {0x01F5BC,0x01F5BC},
    {0x01F5C2,0x01F5C4},
    {0x01F5D1,0x01F5D3},
    {0x01F5DC,0x01F5DE},
    {0x01F5E1,0x01F5E1},
    {0x01F5E3,0x01F5E3},
    {0x01F5E8,0x01F5E8},
    {0x01F5EF,0x01F5EF},
    {0x01F5F3,0x01F5F3},
    {0x01F5FA,0x01F64F},
    {0x01F680,0x01F6C5},
    {0x01F6CB,0x01F6D2},
    {0x01F6D5,0x01F6D8},
    {0x01F6DC,0x01F6E5},
    {0x01F6E9,0x01F6E9},
    {0x01F6EB,0x01F6EC},
    {0x01F6F0,0x01F6F0},
    {0x01F6F3,0x01F6FC},
    {0x01F7E0,0x01F7EB},
    {0x01F7F0,0x01F7F0},
    {0x01F90C,0x01F93A},
    {0x01F93C,0x01F945},
    {0x01F947,0x01F9FF},
    {0x01FA70,0x01FA7C},
    {0x01FA80,0x01FA8A},
    {0x01FA8E,0x01FAC6},
    {0x01FAC8,0x01FAC8},
    {0x01FACD,0x01FADC},
    {0x01FADF,0x01FAEA},
    {0x01FAEF,0x01FAF8},
    {0x01FBC5,0x01FBC9},
  },
  fallback = {{0x0000,0x10FFFF}},
}
  -- Las viñetas reutilizan la tabla font_ranges y la cascada del cuerpo.
  -- Generar las definiciones antes de compilar, sin comprobaciones de glifos en TeX.
  local function md_write_bullet_fonts()
    local path = os.getenv("MD_BULLET_TEX_FILE")
    if not path or path == "" then return end
    local names = {"One", "Two", "Three", "Four", "Five", "Six"}
    local fonts = {main="\\rmfamily", header="\\MDHOneFont",
                   emojifont="\\EmojiTextFont", fallback="\\MDFallbackFont"}
    local chain = {"main", "header", "emojifont", "fallback"}
    local f = assert(io.open(path, "wb"))
    for i, name in ipairs(names) do
      local hex = assert(os.getenv("MD_BULLET_" .. i), "Falta MD_BULLET_" .. i)
      local cp = assert(tonumber(hex, 16), "Viñeta Unicode incorrecta")
      local chosen = "fallback"
      for _, role in ipairs(chain) do
        for _, range in ipairs(font_ranges[role] or {}) do
          if cp >= range[1] and cp <= range[2] then chosen = role; break end
        end
        if chosen == role then break end
      end
      f:write("\\expandafter\\def\\csname MDListBullet", name,
              "\\endcsname{{", fonts[chosen], [[\char"]], hex, "}}\n")
    end
    f:close()
  end
  md_write_bullet_fonts()
font_ranges.h1 = font_ranges.header
font_ranges.h2 = font_ranges.main
font_ranges.h3 = font_ranges.header
font_ranges.h4 = font_ranges.main
font_ranges.h5 = font_ranges.header
font_ranges.h6 = font_ranges.main
EOF_LUA

  cat >> "$LUA_FILTER" <<'EOF_LUA'
local function has_class(el, name)
  for _, cls in ipairs(el.classes or {}) do
    if cls == name then return true end
  end
  return false
end

local function is_terminal_block(el)
  return has_class(el, "terminal") or has_class(el, "console")
      or has_class(el, "output") or has_class(el, "shell")
      or has_class(el, "session")
end

local function is_grid_block(el)
  return has_class(el, "grid") or has_class(el, "textgrid")
      or has_class(el, "screen")
end

local function normalize_newlines(text)
  return text:gsub("\r\n", "\n"):gsub("\r", "\n")
end

local function latex_escape(s)
  -- U+E000: marcador temporal en Private Use Area.
  -- Sirve para proteger las contrabarras reales del texto mientras escapamos
  -- los caracteres especiales de LaTeX.
  local BACKSLASH_SENTINEL = utf8.char(0xE000)

  -- 1. Proteger contrabarras literales del texto original.
  s = s:gsub("\\", BACKSLASH_SENTINEL)

  -- 2. Escapar caracteres especiales reales del texto original.
  s = s:gsub("([%%#%$&_{}])", "\\%1")
  s = s:gsub("~", "\\textasciitilde{}")
  s = s:gsub("%^", "\\textasciicircum{}")

  -- 3. Restaurar contrabarras como macro LaTeX segura.
  -- Importante: esto va al final para que las llaves de \textbackslash{}
  -- no sean escapadas por la regla anterior.
  s = s:gsub(BACKSLASH_SENTINEL, "\\textbackslash{}")

  return s
end
-- Contextual font fallback -------------------------------------------------

local fallback_policy = os.getenv("MD_FONT_FALLBACK_POLICY") or "off"

local function split_csv(s)
  local out = {}
  for item in tostring(s or ""):gmatch("[^,%s]+") do
    table.insert(out, item)
  end
  return out
end

local font_chains = {
  h1 = split_csv(os.getenv("MD_H1_FONT_CHAIN") or "h1,header_sans,emojifont,fallback"),
  h2 = split_csv(os.getenv("MD_H2_FONT_CHAIN") or "h2,header_serif,emojifont,fallback"),
  h3 = split_csv(os.getenv("MD_H3_FONT_CHAIN") or "h3,header_sans,emojifont,fallback"),
  h4 = split_csv(os.getenv("MD_H4_FONT_CHAIN") or "h4,header_serif,emojifont,fallback"),
  h5 = split_csv(os.getenv("MD_H5_FONT_CHAIN") or "h5,header_sans,emojifont,fallback"),
  h6 = split_csv(os.getenv("MD_H6_FONT_CHAIN") or "h6,header_serif,emojifont,fallback"),

--  header_serif = split_csv(os.getenv("MD_HEADER_SERIF_FONT_CHAIN")
--      or os.getenv("MD_HEADER_FONT_CHAIN")
--      or "header,main,emojifont,fallback"),
--
--  header_sans = split_csv(os.getenv("MD_HEADER_SANS_FONT_CHAIN")
--      or "main,header,emojifont,fallback"),

  quote = split_csv(os.getenv("MD_BODY_FONT_CHAIN")
      or "main,header,emojifont,fallback"),

  body = split_csv(os.getenv("MD_BODY_FONT_CHAIN")
      or "main,header,emojifont,fallback"),

  code = split_csv(os.getenv("MD_CODE_FONT_CHAIN")
      or "mono,emojifont,fallback"),

  grid = split_csv(os.getenv("MD_GRID_FONT_CHAIN")
      or "mono,emojifont,fallback"),
}

local function cp_in_ranges(cp, ranges)
  for _, r in ipairs(ranges or {}) do
    if cp >= r[1] and cp <= r[2] then return true end
  end
  return false
end

local function is_combining_for_fallback(cp)
  return (cp >= 0x0300 and cp <= 0x036F)
      or (cp >= 0x1AB0 and cp <= 0x1AFF)
      or (cp >= 0x1DC0 and cp <= 0x1DFF)
      or (cp >= 0x20D0 and cp <= 0x20FF)
      or (cp >= 0xFE20 and cp <= 0xFE2F)
      or cp == 0x0E31
      or (cp >= 0x0E34 and cp <= 0x0E3A)
      or (cp >= 0x0E47 and cp <= 0x0E4E)
end

local function logical_font_supports_cluster(logical_font, cluster)
  -- openmoji queda reservado para un renderer especial futuro.
  -- emojifont sí es una fuente real y puede participar en la cascada.
  if logical_font == "openmoji" then return false end

  local ranges = font_ranges[logical_font]
  if not ranges then return false end

  for _, cp in utf8.codes(cluster) do
    if cp ~= 0xFE0E
        and cp ~= 0xFE0F
        and cp ~= 0x200D then
      if not cp_in_ranges(cp, ranges) then
        return false
      end
    end
  end

  return true
end

local function cluster_label(text)
  local parts = {}
  for _, cp in utf8.codes(text) do
    table.insert(parts, string.format("U+%04X", cp))
  end
  return "MDMissingGlyph: " .. table.concat(parts, " ")
end

local function font_macro_for(logical_font)
  if logical_font == "header" then return "MDUseHeaderFont" end
  if logical_font == "h1" then return "MDUseHOneFont" end
  if logical_font == "h2" then return "MDUseHTwoFont" end
  if logical_font == "h3" then return "MDUseHThreeFont" end
  if logical_font == "h4" then return "MDUseHFourFont" end
  if logical_font == "h5" then return "MDUseHFiveFont" end
  if logical_font == "h6" then return "MDUseHSixFont" end
  if logical_font == "main" then return "MDUseMainFont" end
  if logical_font == "mono" then return "MDUseMonoFont" end
  if logical_font == "emojifont" then return "EmojiTextFont" end
  if logical_font == "fallback" then return "MDUseFallbackFont" end
  return nil
end

local function is_regional_indicator(cp)
  return cp >= 0x1F1E6 and cp <= 0x1F1FF
end

local function split_clusters(text)
  local clusters = {}
  local current = nil
  local prev_was_zwj = false
  local regional_count = 0

  for _, cp in utf8.codes(text) do
    local ch = utf8.char(cp)
    local is_ri = is_regional_indicator(cp)

    if current and (
        is_combining_for_fallback(cp)
        or cp == 0xFE0E
        or cp == 0xFE0F
        or cp == 0x200D
        or prev_was_zwj
        or (is_ri and regional_count == 1)
      ) then

      current = current .. ch

      if is_ri then
        regional_count = regional_count + 1
      end
    else
      if current then
        table.insert(clusters, current)
      end

      current = ch

      if is_ri then
        regional_count = 1
      else
        regional_count = 0
      end
    end

    if not is_ri and cp ~= 0x200D then
      regional_count = 0
    end

    if regional_count >= 2 then
      regional_count = 0
    end

    prev_was_zwj = (cp == 0x200D)
  end

  if current then
    table.insert(clusters, current)
  end

  return clusters
end

local function header_context_for_level(level)
  -- v3: cada nivel tiene contexto propio para preservar su familia completa
  -- regular/bold/italic/bolditalic cuando Pandoc genera * / ** / ***.
  if level == 1 then return "h1" end
  if level == 2 then return "h2" end
  if level == 3 then return "h3" end
  if level == 4 then return "h4" end
  if level == 5 then return "h5" end
  if level == 6 then return "h6" end
  return "body"
end

local function primary_font_for_context(context)
  local chain = font_chains[context] or font_chains.body

  for _, name in ipairs(chain) do
    if name ~= "emojifont" and name ~= "openmoji" then
      return name
    end
  end

  return "fallback"
end

local function is_special_joiner_or_variation(cp)
  return cp == 0xFE0E or cp == 0xFE0F or cp == 0x200D
end

local function cp_supported_by_logical_font(logical_font, cp)
  -- openmoji queda reservado para un renderer PNG/color futuro.
  -- emojifont es fuente real y sí puede cubrir codepoints.
  if logical_font == "openmoji" then
    return false
  end

  -- ZWJ / variation selectors no deben decidir cobertura de fuente.
  if is_special_joiner_or_variation(cp) then
    return true
  end

  local ranges = font_ranges[logical_font]
  if not ranges then return false end

  return cp_in_ranges(cp, ranges)
end

local function cluster_supported_exactly_by(logical_font, cluster)
  -- Cobertura estricta del cluster completo:
  -- base + combinantes. Solo se ignoran ZWJ/VS.
  for _, cp in utf8.codes(cluster) do
    if not is_special_joiner_or_variation(cp) then
      if not cp_supported_by_logical_font(logical_font, cp) then
        return false
      end
    end
  end

  return true
end

local function find_exact_cluster_font(cluster, context)
  local chain = font_chains[context] or font_chains.body

  for _, logical_font in ipairs(chain) do
    if logical_font ~= "openmoji"
        and cluster_supported_exactly_by(logical_font, cluster) then
      return logical_font
    end
  end

  return nil
end

-- Color emoji v5.1 -----------------------------------------------------------
-- El color no decide si algo es emoji: primero decide la cascada tipográfica.
-- Sólo si el cluster ha sido seleccionado por emojifont, y no estamos en code/grid,
-- se intenta promocionar visualmente a OpenMoji PDF color. Si no hay PDF, queda
-- el glifo normal de OpenMoji Black / EmojiTextFont.
local color_emoji_enabled = (os.getenv("MD_COLOR_EMOJI") or "1") == "1"
local openmoji_dir = os.getenv("OPENMOJI_IMG_DIR") or ""
openmoji_dir = openmoji_dir:gsub("[\\/]+$", "")
local emoji_list_path = os.getenv("EMOJI_LIST") or ""
local used_openmoji_assets = {}

local function strip_variation_selectors_hex(hex)
  local out = {}

  for part in tostring(hex):gmatch("[^%-]+") do
    local up = string.upper(part)

    if up ~= "FE0F" and up ~= "FE0E" then
      table.insert(out, up)
    end
  end

  return table.concat(out, "-")
end

local function pad_low_codepoints_4_hex(hex)
  local out = {}
  for part in tostring(hex):gmatch("[^%-]+") do
    local cp = tonumber(part, 16)
    if cp and cp < 0x10000 then
      table.insert(out, string.format("%04X", cp))
    else
      table.insert(out, string.upper(part))
    end
  end
  return table.concat(out, "-")
end

local function file_exists(path)
  local f = io.open(path, "rb")
  if f then f:close(); return true end
  return false
end

local function emoji_hex_name(cluster)
  local parts = {}
  for _, cp in utf8.codes(cluster) do
    table.insert(parts, string.format("%X", cp))
  end
  return table.concat(parts, "-")
end

local function openmoji_asset_hex_for_cluster(cluster)
  if not color_emoji_enabled then return nil end
  if openmoji_dir == "" then return nil end

  local hex = emoji_hex_name(cluster)
  local padded = pad_low_codepoints_4_hex(hex)
  local candidates = {
    hex,
    strip_variation_selectors_hex(hex),
    padded,
    strip_variation_selectors_hex(padded),
  }

  local tried = {}
  for _, candidate in ipairs(candidates) do
    if candidate ~= "" and not tried[candidate] then
      tried[candidate] = true
      if file_exists(openmoji_dir .. "/" .. candidate .. ".pdf") then
        return candidate
      end
    end
  end

  return nil
end

local function emoji_asset_name_from_hex(asset_hex)
  return "emj" .. asset_hex:gsub("%-", "x") .. ".pdf"
end

local function utf16be_hex_with_bom(text)
  local out = {"FEFF"}
  for _, cp in utf8.codes(text) do
    if cp <= 0xFFFF then
      table.insert(out, string.format("%04X", cp))
    else
      cp = cp - 0x10000
      local hi = 0xD800 + math.floor(cp / 0x400)
      local lo = 0xDC00 + (cp % 0x400)
      table.insert(out, string.format("%04X%04X", hi, lo))
    end
  end
  return table.concat(out)
end

local function emoji_chars_latex(text)
  local out = {}
  for _, cp in utf8.codes(text) do
    table.insert(out, string.format("\\char\"%X{}", cp))
  end
  return table.concat(out)
end

local function render_color_emoji(run)
  local asset_hex = run.asset_hex
  local file = emoji_asset_name_from_hex(asset_hex)
  used_openmoji_assets[asset_hex] = file

  local actual = utf16be_hex_with_bom(run.text)
  local chars = emoji_chars_latex(run.text)
  return "\\texorpdfstring{\\EmojiImage{" .. file .. "}{" .. actual .. "}{" .. chars .. "}}{" .. latex_escape(run.text) .. "}"
end

local function write_used_openmoji_assets()
  if not color_emoji_enabled then return end
  if emoji_list_path == "" then return end

  local f = io.open(emoji_list_path, "wb")
  if not f then return end

  local keys = {}
  for asset_hex, _ in pairs(used_openmoji_assets) do
    table.insert(keys, asset_hex)
  end
  table.sort(keys)

  for _, asset_hex in ipairs(keys) do
    f:write(asset_hex, "\t", used_openmoji_assets[asset_hex], "\n")
  end

  f:close()
end


local function render_with_logical_font(logical_font, raw_text)
  local escaped = latex_escape(raw_text)
  local macro = font_macro_for(logical_font)

  if not macro then
    return escaped
  end

  return "\\" .. macro .. "{" .. escaped .. "}"
end

local function wrap_font_run_latex(visual_latex)
  return "\\MDWrapFontRun{" .. visual_latex .. "}"
end

-- Run grouping --------------------------------------------------------------
--
-- Cada run representa una secuencia consecutiva de clusters con:
--   * la misma fuente efectiva
--   * el mismo tipo lógico de salida
--
-- En resilient:
--   - primary    => fuente explícita, sin envoltorio
--   - secundaria => fuente explícita + MDWrapFontRun
--   - sin fuente => plain, sin envoltorio
--
-- En strict:
--   - primary    => fuente explícita, sin diagnóstico
--   - secundaria => MDMissingGlyph{label}{fuente explícita}
--   - sin fuente => MDMissingGlyph{label}{plain}
--
-- El envoltorio MDWrapFontRun se aplica solo en resilient y solo cuando
-- el run no usa la fuente primaria del contexto.

local function classify_cluster(cluster, context)
  local primary = primary_font_for_context(context)
  local selected = find_exact_cluster_font(cluster, context)

  if selected == "emojifont"
      and context ~= "code"
      and context ~= "grid"
      and color_emoji_enabled then
    local asset_hex = openmoji_asset_hex_for_cluster(cluster)
    if asset_hex then
      return {
        kind = "emoji_color",
        font = "emojifont",
        asset_hex = asset_hex,
        primary = primary,
        context = context,
        text = cluster,
      }
    end
  end

  if fallback_policy == "resilient" then
    if selected then
      return {
        kind = "font",
        font = selected,
        primary = primary,
        context = context,
        text = cluster,
      }
    end

    return {
      kind = "plain",
      font = nil,
      primary = primary,
      context = context,
      text = cluster,
    }
  end

  if fallback_policy == "strict" then
    if selected then
      if selected == primary then
        return {
          kind = "font",
          font = selected,
          primary = primary,
          context = context,
          text = cluster,
        }
      end

      return {
        kind = "diagnostic",
        font = selected,
        primary = primary,
        context = context,
        text = cluster,
      }
    end

    return {
      kind = "diagnostic",
      font = nil,
      primary = primary,
      context = context,
      text = cluster,
    }
  end

  return {
    kind = "plain",
    font = nil,
    primary = primary,
    context = context,
    text = cluster,
  }
end

local function run_needs_wrap(run)
  return fallback_policy == "resilient"
      and run.kind == "font"
      and run.font ~= nil
      and run.font ~= run.primary
end

local function same_run_style(a, b)
  if not a or not b then return false end
  if a.kind == "emoji_color" or b.kind == "emoji_color" then return false end

  return a.kind == b.kind
     and a.font == b.font
     and a.primary == b.primary
     and a.context == b.context
     and run_needs_wrap(a) == run_needs_wrap(b)
end

local function append_or_merge_run(runs, run)
  local last = runs[#runs]

  if same_run_style(last, run) then
    last.text = last.text .. run.text
  else
    table.insert(runs, run)
  end
end

local function render_run(run)
  if run.kind == "emoji_color" then
    return render_color_emoji(run)
  end

  if run.kind == "plain" then
    return latex_escape(run.text)
  end

  if run.kind == "font" then
    local visual = render_with_logical_font(run.font, run.text)
    if run.context == "quote" and run.font == "main" then
      visual = "\\MDUseQuoteFont{" .. latex_escape(run.text) .. "}"
    end

    if run_needs_wrap(run) then
      return wrap_font_run_latex(visual)
    end

    return visual
  end

  if run.kind == "diagnostic" then
    local visual

    if run.font then
      visual = render_with_logical_font(run.font, run.text)
    else
      visual = latex_escape(run.text)
    end

    return "\\MDMissingGlyph{"
        .. latex_escape(cluster_label(run.text))
        .. "}{"
        .. visual
        .. "}"
  end

  return latex_escape(run.text or "")
end

local function render_text_with_policy(text, context)
  if fallback_policy == "off" then
    return latex_escape(text)
  end

  local runs = {}

  for _, cluster in ipairs(split_clusters(text)) do
    local run = classify_cluster(cluster, context)
    append_or_merge_run(runs, run)
  end

  local out = {}
  for _, run in ipairs(runs) do
    table.insert(out, render_run(run))
  end

  return table.concat(out)
end

local function transform_inlines_with_policy(inlines, context)
  if fallback_policy == "off" then return inlines end

  local out = {}

  for _, inline in ipairs(inlines) do
    if inline.t == "Str" then
      table.insert(
        out,
        pandoc.RawInline("latex", render_text_with_policy(inline.text, context))
      )

    elseif inline.t == "Emph"
        or inline.t == "Strong"
        or inline.t == "SmallCaps"
        or inline.t == "Span"
        or inline.t == "Quoted"
        or inline.t == "Link" then
      inline.content = transform_inlines_with_policy(inline.content, context)
      table.insert(out, inline)

    else
      table.insert(out, inline)
    end
  end

  return out
end

local function transform_blocks_with_policy(blocks, context)
  if fallback_policy == "off" then return blocks end

  local function transform_table_rows(rows)
    for _, row in ipairs(rows or {}) do
      for _, cell in ipairs(row.cells or {}) do
        cell.contents = transform_blocks_with_policy(cell.contents, "body")
      end
    end
  end

  for _, block in ipairs(blocks) do
    if block.t == "Para" or block.t == "Plain" then
      block.content = transform_inlines_with_policy(block.content, context or "body")

    elseif block.t == "Header" then
      -- Headers are handled by Header(el) so visual fallback can be separated
      -- from bookmark text, which must stay equivalent to off mode.

    elseif block.t == "BulletList" or block.t == "OrderedList" then
      for _, item in ipairs(block.content) do
        transform_blocks_with_policy(item, context)
      end

    elseif block.t == "BlockQuote" or block.t == "Div" then
      block.content = transform_blocks_with_policy(block.content, block.t == "BlockQuote" and "quote" or context)

    elseif block.t == "Table" then
      -- Cabecera, cuerpos (incluidas cabeceras intermedias) y pie.
      if block.head then transform_table_rows(block.head.rows) end
      for _, body in ipairs(block.bodies or {}) do
        transform_table_rows(body.head)
        transform_table_rows(body.body)
      end
      if block.foot then transform_table_rows(block.foot.rows) end
      -- La leyenda tambien puede contener Unicode y formato Markdown.
      if block.caption then
        if block.caption.short then
          block.caption.short = transform_inlines_with_policy(block.caption.short, "body")
        end
        if block.caption.long then
          block.caption.long = transform_blocks_with_policy(block.caption.long, "body")
        end
      end

    elseif block.t == "DefinitionList" then
      for _, def in ipairs(block.content) do
        def[1] = transform_inlines_with_policy(def[1], "body")
        for _, blocks2 in ipairs(def[2]) do
          transform_blocks_with_policy(blocks2)
        end
      end
    end
  end

  return blocks
end

local function is_combining(cp)
  return (cp >= 0x0300 and cp <= 0x036F)
      or (cp >= 0x1AB0 and cp <= 0x1AFF)
      or (cp >= 0x1DC0 and cp <= 0x1DFF)
      or (cp >= 0x20D0 and cp <= 0x20FF)
      or (cp >= 0xFE20 and cp <= 0xFE2F)
      or cp == 0x0E31
      or (cp >= 0x0E34 and cp <= 0x0E3A)
      or (cp >= 0x0E47 and cp <= 0x0E4E)
end

local function is_wide(cp)
  return (cp >= 0x1100 and cp <= 0x115F)
      or cp == 0x2329 or cp == 0x232A
      or (cp >= 0x2E80 and cp <= 0xA4CF)
      or (cp >= 0xAC00 and cp <= 0xD7A3)
      or (cp >= 0xF900 and cp <= 0xFAFF)
      or (cp >= 0xFE10 and cp <= 0xFE19)
      or (cp >= 0xFE30 and cp <= 0xFE6F)
      or (cp >= 0xFF00 and cp <= 0xFF60)
      or (cp >= 0xFFE0 and cp <= 0xFFE6)
      or (cp >= 0x1F300 and cp <= 0x1FAFF)
end

local function cluster_display_width(cluster)
  local width = 0
  local has_vs16 = false
  local has_zwj = false

  for _, cp in utf8.codes(cluster) do
    if cp == 0xFE0F then
      has_vs16 = true

    elseif cp == 0x200D then
      has_zwj = true

    elseif cp == 0xFE0E or is_combining(cp) then
      -- Variation selector text y combinantes no añaden columna.

    else
      width = width + (is_wide(cp) and 2 or 1)
    end
  end

  -- Secuencias ZWJ se comportan visualmente como un único emoji.
  if has_zwj then
    return 2
  end

  -- Símbolos con VS16 fuerzan presentación emoji; en grid conviene reservar 2.
  if has_vs16 then
    return math.max(width, 2)
  end

  return width
end

local function line_to_grid_cells(line, tabstop, font_context)
  -- font_context controla selección de fuente.
  -- La rejilla solo controla presentación.
  font_context = font_context or "code"

  local cells = {}
  local col = 0

  for _, cluster in ipairs(split_clusters(line)) do
    if cluster == "\t" then
      local n = tabstop - (col % tabstop)

      for _ = 1, n do
        table.insert(cells, { text = " ", width = 1 })
      end

      col = col + n

    else
      local w = cluster_display_width(cluster)

      if w > 0 then
        table.insert(cells, { text = cluster, width = w })
        col = col + w
      end
    end
  end

  local out = {}

  for _, cell in ipairs(cells) do
    table.insert(
      out,
      "\\MDGridCell[" .. tostring(cell.width) .. "]{" ..
      render_text_with_policy(cell.text, font_context) ..
      "}"
    )
  end

  return table.concat(out)
end

local function render_terminal_block(text)
  text = normalize_newlines(text)

  if text:find("\\end", 1, true) then
    return nil
  end

  return table.concat({
    "\\SmartBeforeCodeBlock",
    "\\begin{MDTerminalBlock}",
    text,
    "\\end{MDTerminalBlock}",
    "\\SmartAfterCodeBlock"
  }, "\n")
end

local function render_grid_block(text, font_context)
  -- font_context controla selección de fuente.
  -- MDTextGrid solo controla presentación.
  font_context = font_context or "code"

  local tabstop = tonumber(os.getenv("MD_GRID_TABSIZE") or "4") or 4
  text = normalize_newlines(text)

  if text:sub(-1) ~= "\n" then
    text = text .. "\n"
  end

  local out = {"\\SmartBeforeCodeBlock", "\\begin{MDTextGrid}"}

  local lines = {}
  for line in text:gmatch("(.-)\n") do lines[#lines+1] = line end

  local smart = (os.getenv("MD_CODE_SMART_BREAKS") or "1") == "1"
  local base  = tonumber(os.getenv("MD_BREAK_BASE") or "300") or 300
  local boxp  = tonumber(os.getenv("MD_BREAK_BOX") or "5000") or 5000

  local function is_blank(l) return l ~= nil and l:match("^%s*$") ~= nil end
  -- U+2500..U+259F (trazos de caja y bloques): E2 94..96 xx
  local function has_box(l) return l ~= nil and l:find("\226[\148-\150][\128-\191]") ~= nil end

  -- Penalización entre la fila i y la i+1.
  local function gap_penalty(i)
    local a, b = lines[i], lines[i+1]
    if is_blank(a) and is_blank(b) then return 10000 end
    if is_blank(b) then
      -- Párrafo de una sola fila o que termina en ":" (rótulo): pegado al siguiente.
      local single = (i == 1 or is_blank(lines[i-1]))
      if single or a:match(":%s*$") then return 10000 end
      return 0                              -- corte natural: antes del blanco
    end
    if is_blank(a) then return 10000 end    -- no cortar justo después del blanco
    local p = base
    -- huérfana: i es la primera fila de su párrafo
    if i == 1 or is_blank(lines[i-1]) then p = 10000 end
    -- viuda: i+1 es la última fila de su párrafo
    if i + 1 == #lines or is_blank(lines[i+2]) then p = 10000 end
    if has_box(a) and has_box(b) and p < boxp then p = boxp end
    return p
  end

  for i, line in ipairs(lines) do
    if smart and is_blank(line) then
      table.insert(out, "\\MDGridBlank%")
    else
      table.insert(
        out,
        "\\MDGridRow{" .. line_to_grid_cells(line, tabstop, font_context) .. "}%"
      )
    end
    if smart and i < #lines then
      -- El pegamento fil tras la penalización hace que TeX vea la página como
      -- estirable (badness 0) y elija el corte de menor penalización; sin él,
      -- toda página incompleta cuesta lo mismo y se llena hasta el máximo.
      table.insert(out, "\\penalty" .. gap_penalty(i) .. "\\vskip0pt plus.0001fil\\relax%")
    end
  end

  table.insert(out, "\\end{MDTextGrid}")
  table.insert(out, "\\SmartAfterCodeBlock")

  return table.concat(out, "\n")
end

function Link(el)
  return {pandoc.RawInline("latex", "\\MDLinkBegin{}"), el,
          pandoc.RawInline("latex", "\\MDLinkEnd{}")}
end

function Code(el)
  if fallback_policy == "off" then
    return nil
  end

  local pieces = {"\\MDInlineBegin{}"}
  local tokens = {}
  -- Separar por blancos ASCII: %S puede fragmentar UTF-8 segun locale.
  for token in el.text:gmatch("[^ \t\r\n\f\v]+") do tokens[#tokens+1] = token end
  for i, token in ipairs(tokens) do
    if i > 1 then pieces[#pieces+1] = "\\penalty0\\hskip0pt plus 0pt " end
    pieces[#pieces+1] = "\\MDInlineWord{" .. render_text_with_policy(token, "code") .. "}"
  end
  pieces[#pieces+1] = "\\MDInlineEnd{}"
  return pandoc.RawInline("latex", table.concat(pieces))
end

function CodeBlock(el)
  -- Terminal/grid/code-block son presentaciones distintas,
  -- pero la selección de fuente para texto de código debe ser siempre "code".

  if is_terminal_block(el) then
    if fallback_policy == "off" then
      local rendered = render_terminal_block(el.text)

      if rendered then
        return pandoc.RawBlock("latex", rendered)
      end
    end

    return pandoc.RawBlock("latex", render_grid_block(el.text, "code"))
  end

  if is_grid_block(el) then
    return pandoc.RawBlock("latex", render_grid_block(el.text, "code"))
  end

  if fallback_policy ~= "off" then
    return pandoc.RawBlock("latex", render_grid_block(el.text, "code"))
  end

  return { pandoc.RawBlock("latex", "\\SmartBeforeCodeBlock"), el, pandoc.RawBlock("latex", "\\SmartAfterCodeBlock") }
end

-- Salto de pagina editorial: solo div vacio con clase pagebreak.
function Div(el)
  if has_class(el, "pagebreak") and #el.content == 0 then
    return pandoc.RawBlock("latex", "\\newpage")
  end
  return nil
end

function HorizontalRule(_)
  return pandoc.RawBlock("latex", "\\SmartHorizontalRule")
end

local function md_latex_inlines(inlines)
  local doc = pandoc.Pandoc({ pandoc.Plain(inlines) })
  local s = pandoc.write(doc, "latex")
  s = s:gsub("^%s+", ""):gsub("%s+$", "")
  return s
end

local header_commands = {
  [1] = "section",
  [2] = "subsection",
  [3] = "subsubsection",
  [4] = "paragraph",
  [5] = "subparagraph",
  [6] = "subsubparagraph",
}

local function bookmark_text_from_inlines(inlines)
  -- Bookmark text must reflect the original Markdown header, independently of
  -- visual font fallback policy. This is intentionally equivalent to off mode.
  return latex_escape(pandoc.utils.stringify(inlines))
end

function Header(el)
  local cmd = header_commands[el.level]

  if not cmd then
    return nil
  end

  -- H1-H5 in off mode are best left to Pandoc's stock writer.
  -- H6 still needs the custom KOMA command introduced by the cleanroom script.
  if fallback_policy == "off" and el.level ~= 6 then
    return nil
  end

  local bookmark_title = bookmark_text_from_inlines(el.content)
  local header_context = header_context_for_level(el.level)

  local visual_inlines

  if fallback_policy == "off" then
    visual_inlines = el.content
  else
    visual_inlines = transform_inlines_with_policy(el.content, header_context)
  end

  local visual_title = md_latex_inlines(visual_inlines)

  local label = ""
  if el.identifier and el.identifier ~= "" then
    label = "\\label{" .. tostring(el.identifier) .. "}"
  end

  return pandoc.RawBlock(
    "latex",
    "\\" .. cmd .. "{\\texorpdfstring{" ..
    visual_title ..
    "}{" ..
    bookmark_title ..
    "}}" ..
    label
  )
end

-- Smart tables: proteger el inicio de longtable contra encabezados huerfanos.
-- Si un titulo H1-H6 precede inmediatamente a la tabla, reservar antes del titulo.
-- No encerrar la tabla: longtable sigue pudiendo dividirse entre paginas.
local function smart_table_guards(blocks)
  local out = {}
  local keep = tonumber(os.getenv("SMART_TABLE_KEEP_LINES") or "8") or 8
  keep = math.max(1, math.min(keep, 100))
  local guard = "\\Needspace{" .. tostring(math.floor(keep)) .. "\\baselineskip}"
  for _, block in ipairs(blocks) do
    if block.t == "Table" then
      local previous = out[#out]
      local heading = previous and (
        previous.t == "Header" or
        (previous.t == "RawBlock" and previous.format == "latex" and
         previous.text:match("^\\[%a]+%s*%{") ~= nil)
      )
      if heading then
        table.insert(out, #out, pandoc.RawBlock("latex", guard))
      else
        table.insert(out, pandoc.RawBlock("latex", guard))
      end
    end
    table.insert(out, block)
  end
  return out
end
-- Tablas sencillas de hasta cinco filas: una sola caja, sin salto de pagina.
local function smart_atomic_tables(blocks)
  local limit = tonumber(os.getenv("SMART_TABLE_MAX_ATOMIC_ROWS") or "5") or 5
  limit = math.max(0, math.floor(limit))
  for i, block in ipairs(blocks) do
    if block.t == "Table" then
      local count = 0
      for _, body in ipairs(block.bodies or {}) do
        count = count + #(body.head or {}) + #(body.body or {})
      end
      local simple = not block.caption or
        ((not block.caption.short or #block.caption.short == 0) and
         (not block.caption.long or #block.caption.long == 0))
      for _, body in ipairs(block.bodies or {}) do
        if #(body.head or {}) > 0 or (body.row_head_columns or 0) > 0 then simple = false end
      end
      if simple and count <= limit then
        local tex = pandoc.write(pandoc.Pandoc({block}), "latex")
        local a, b
        tex, a = tex:gsub("\\begin{longtable}%[%]%s*{", "\\begin{tabular}{")
        tex, b = tex:gsub("\\end{longtable}", "\\end{tabular}")
        if a == 1 and b == 1 and not tex:find("\\caption", 1, true)
           and not tex:find("\\multirow", 1, true) then
          tex = tex:gsub("\\endfirsthead%s*", "")
          tex = tex:gsub("\\endhead%s*", "")
          local rule = tex:match("(\\bottomrule\\noalign%s*%{%})%s*\\endlastfoot")
          if rule then
            tex = tex:gsub("\\bottomrule\\noalign%s*%{%}%s*\\endlastfoot", "")
            tex = tex:gsub("\\end{tabular}", rule .. "\\end{tabular}")
          end
          tex = tex:gsub("\\endfirstfoot%s*", "")
          tex = tex:gsub("\\endlastfoot%s*", "")
          tex = tex:gsub("\\endfoot%s*", "")
          blocks[i] = pandoc.RawBlock("latex", "\\par\\begingroup\\centering\n" .. tex .. "\n\\par\\endgroup")
        end
      end
    end
  end
  return blocks
end
-- Smart quotes: proteger la introduccion breve y el comienzo de la cita.
-- Cuenta caracteres Unicode del texto original, antes del fallback tipografico.
-- No encierra la cita: las citas largas pueden seguir en la pagina siguiente.
local function smart_heading_level(block)
  if not block then return nil end
  if block.t == "Header" then return block.level end
  if block.t ~= "RawBlock" or block.format ~= "latex" then return nil end
  local cmd = block.text:match("^\\([%a]+)%s*%{")
  local levels = {section=1, subsection=2, subsubsection=3,
                  paragraph=4, subparagraph=5, subsubparagraph=6}
  return levels[cmd]
end
local function smart_quote_guards(blocks)
  local max_chars = tonumber(os.getenv("SMART_QUOTE_MAX_CHARS") or "150") or 150
  local keep = tonumber(os.getenv("SMART_QUOTE_KEEP_LINES") or "6") or 6
  max_chars = math.max(0, math.floor(max_chars))
  keep = math.max(1, math.min(100, math.floor(keep)))
  local guards = {}
  for i, block in ipairs(blocks) do
    local following = blocks[i + 1]
    if block.t == "Para" and following and following.t == "BlockQuote" then
      local text = pandoc.utils.stringify(block.content)
      local length = utf8.len(text)
      if length and length > 0 and length < max_chars then
        local start, count, level = i, 0, 7
        while start > 1 do
          local previous = smart_heading_level(blocks[start - 1])
          if not previous or previous >= level then break end
          start, count, level = start - 1, count + 1, previous
        end
        -- Reservar antes de los encabezados; nunca entre encabezado y texto.
        -- Solo el caso combinado requiere margen adicional.
        local lines = math.min(100, keep + 2 * count)
        guards[start] = math.max(guards[start] or 0, lines)
      end
    end
  end
  local out = {}
  for i, block in ipairs(blocks) do
    if guards[i] then
      table.insert(out, pandoc.RawBlock("latex",
        "\\Needspace{" .. tostring(guards[i]) .. "\\baselineskip}"))
    end
    table.insert(out, block)
  end
  return out
end
-- Smart headings v2.4.3: KOMA-Script impide el salto tras el encabezado.
-- La proteccion de las dos primeras lineas de cualquier parrafo
-- corresponde a \clubpenalty=10000 (en el header LaTeX).
-- No insertar Needspace fijo: provocaba saltos anticipados.
-- MATRIZ EDITORIAL ESTATICA: 14 roles, 193 transiciones explicitas en pt.
-- Primera calibracion tipografica: separacion de secciones, afinidad titulo/contenido,
-- y ritmo moderado para codigo, listas, citas y tablas. Sin calculos en tiempo de ejecucion.
-- UL->UL, OL->OL, DL->DL omitidas: Pandoc fusiona listas consecutivas iguales.
local vertical_matrix = {
  P = {P="7pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="4pt", OL="4pt", DL="5pt", CODE="5pt", TABLE="7pt", QUOTE="5pt", HR="10pt"},
  H1 = {P="8pt", H1="20pt", H2="6pt", H3="13pt", H4="11pt", H5="9pt", H6="8pt", UL="8pt", OL="8pt", DL="8pt", CODE="9pt", TABLE="9pt", QUOTE="8pt", HR="9pt"},
  H2 = {P="6pt", H1="20pt", H2="16pt", H3="4pt", H4="11pt", H5="9pt", H6="7pt", UL="6pt", OL="6pt", DL="6pt", CODE="7pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
  H3 = {P="5pt", H1="20pt", H2="16pt", H3="13pt", H4="5pt", H5="9pt", H6="7pt", UL="5pt", OL="5pt", DL="5pt", CODE="6pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
  H4 = {P="4pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="4pt", H6="7pt", UL="5pt", OL="5pt", DL="5pt", CODE="5pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
  H5 = {P="3pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="3pt", UL="5pt", OL="5pt", DL="5pt", CODE="4pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
  H6 = {P="4pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="5pt", OL="5pt", DL="5pt", CODE="4pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
  UL = {P="6pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", OL="5pt", DL="5pt", CODE="6pt", TABLE="9pt", QUOTE="7pt", HR="9pt"}, -- listas consecutivas fusionadas
  OL = {P="6pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="5pt", DL="5pt", CODE="6pt", TABLE="9pt", QUOTE="7pt", HR="9pt"}, -- listas consecutivas fusionadas
  DL = {P="6pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="5pt", OL="5pt", CODE="6pt", TABLE="9pt", QUOTE="7pt", HR="9pt"}, -- listas consecutivas fusionadas
  CODE = {P="6pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="6pt", OL="6pt", DL="5pt", CODE="7pt", TABLE="10pt", QUOTE="7pt", HR="9pt"},
  TABLE = {P="6pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="7pt", OL="7pt", DL="7pt", CODE="9pt", TABLE="11pt", QUOTE="7pt", HR="9pt"},
  QUOTE = {P="7pt", H1="20pt", H2="16pt", H3="13pt", H4="11pt", H5="9pt", H6="7pt", UL="6pt", OL="6pt", DL="6pt", CODE="6pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
  HR = {P="8pt", H1="13pt", H2="10pt", H3="8pt", H4="11pt", H5="9pt", H6="7pt", UL="7pt", OL="7pt", DL="7pt", CODE="7pt", TABLE="9pt", QUOTE="7pt", HR="9pt"},
}
-- Sin espacio extra al inicio del documento.
local vertical_initial = { P="0pt", H1="0pt", H2="0pt", H3="0pt", H4="0pt", H5="0pt", H6="0pt", UL="0pt", OL="0pt", DL="0pt", CODE="0pt", TABLE="0pt", QUOTE="0pt", HR="0pt" }
local function vertical_kind(block)
  if block.t == "Para" or block.t == "Plain" then return "P" end
  if block.t == "Header" then return "H" .. tostring(block.level) end
  if block.t == "BulletList" then return "UL" end
  if block.t == "OrderedList" then return "OL" end
  if block.t == "DefinitionList" then return "DL" end
  if block.t == "BlockQuote" then return "QUOTE" end
  if block.t == "Table" then return "TABLE" end
  if block.t == "CodeBlock" then return "CODE" end
  if block.t == "RawBlock" and block.format == "latex" then
    if block.text:find("\\SmartHorizontalRule",1,true) then return "HR" end
    if block.text:find("\\begin{tabular}",1,true) or block.text:find("\\begin{longtable}",1,true) then return "TABLE" end
    if block.text:find("\\begin{MDTextGrid}",1,true) then return "CODE" end
    if block.text:find("\\begin{quote}",1,true) then return "QUOTE" end
    if block.text:find("\\begin{description}",1,true) then return "DL" end
    if block.text:find("\\section{",1,true) then return "H1" end
    if block.text:find("\\subsection{",1,true) then return "H2" end
    if block.text:find("\\subsubsection{",1,true) then return "H3" end
    if block.text:find("\\subsubparagraph{",1,true) then return "H6" end
    if block.text:find("\\subparagraph{",1,true) then return "H5" end
    if block.text:find("\\paragraph{",1,true) then return "H4" end
  end
  return nil
end
function Pandoc(doc)
  doc.blocks = smart_quote_guards(doc.blocks)
  doc.blocks = smart_table_guards(doc.blocks)
  doc.blocks = transform_blocks_with_policy(doc.blocks)
    doc.blocks = smart_atomic_tables(doc.blocks)
    local spaced = {}
    local previous_kind = nil
    for _,block in ipairs(doc.blocks) do
      local kind = vertical_kind(block)
      if kind then
        local points
        if previous_kind then
          points = vertical_matrix[previous_kind] and vertical_matrix[previous_kind][kind]
          if not points then
            error("Transicion vertical sin definir: " .. previous_kind .. " -> " .. kind)
          end
        else
          points = vertical_initial[kind]
        end
        table.insert(spaced,pandoc.RawBlock("latex","\\MDTransitionSpace{" .. points .. "}"))
        previous_kind = kind
      end
      table.insert(spaced,block)
    end
    doc.blocks = spaced
    write_used_openmoji_assets()
  return doc
end
EOF_LUA
}

# Título para los metadatos del PDF cuando el .md no trae título en el YAML:
# primer encabezado de nivel 1 (fuera de bloques de código) y, si no hay, el
# nombre del fichero. Se limpia el marcado y se quitan los caracteres fuera del
# plano básico (emojis), que no son seguros en las cadenas de metadatos.
derive_title_meta() {
  perl -CSD -Mutf8 -e '
    use strict; use warnings; use utf8;
    my ($file, $fallback) = @ARGV;
    open my $fh, "<:encoding(UTF-8)", $file or die "Cannot open $file: $!";
    my ($fence, $title) = (undef, "");
    while (my $l = <$fh>) {
      chomp $l; $l =~ s/\r$//;
      if ($l =~ /^\s*(`{3,}|~{3,})/) {
        my $f = substr($1, 0, 1);
        if (!defined $fence) { $fence = $f } elsif ($fence eq $f) { $fence = undef }
        next;
      }
      next if defined $fence;
      if ($l =~ /^#\s+(.+?)\s*#*\s*$/) { $title = $1; last }
    }
    $title =~ s/\[([^\]]*)\]\([^)]*\)/$1/g;
    $title =~ s/[`*_]//g;
    $title =~ s/[^\x{0000}-\x{FFFF}\x{200D}\x{FE0F}]//g;
    $title =~ s/[\x{200D}\x{FE0F}]//g;
    $title =~ s/\s+/ /g; $title =~ s/^\s+|\s+$//g;
    print length($title) ? $title : $fallback;
  ' "$MD" "$BASE"
}

run_pandoc() {
  local title_args=()
  # Sin título en el YAML, pandoc no escribiría pdftitle: se deriva uno.
  # title-meta rellena el metadato sin imprimir bloque de título en el documento.
  if [ -z "$(yaml_scalar title)" ]; then
    title_args=(-M "title-meta=$(derive_title_meta)")
  fi
  pandoc -s "$MD" \
    ${title_args[@]+"${title_args[@]}"} \
    -f markdown+definition_lists+fenced_code_blocks+backtick_code_blocks+smart \
    -t latex \
    --pdf-engine=lualatex \
    --lua-filter="$LUA_FILTER" \
    -H "$HEADER" \
    --syntax-highlighting=none \
    -V geometry:"$PANDOC_GEOMETRY" \
    -V papersize:"$PANDOC_PAPERSIZE" \
    -V documentclass:"$PANDOC_DOCUMENTCLASS" \
    -o "$TEX"
}


inject_preamble_into_tex() {
  local tmp_tex
  tmp_tex="${TEX}.with-preamble"

  # selnolig se conserva por defecto (MD_SELNOLIG=0 lo quita). En TL2023 su
  # lua emite avisos con caracteres fuera del BMP; ver compile_pdf.
  {
    cat "$PREAMBLE"
    printf '\n'
    if [[ "${MD_SELNOLIG:-1}" == "1" ]]; then
      cat "$TEX"
    else
      sed '/^[[:space:]]*\\usepackage{selnolig}/d' "$TEX"
    fi
  } > "$tmp_tex"

  mv "$tmp_tex" "$TEX"
  fix_pdf_metadata_strings
  # Pandoc agrega hidelinks al final del preambulo y anula el subrayado.
  # Sustituir solo esa opcion, sin modificar enlaces ni marcadores.
  sed -i -E '/^[[:space:]]*hidelinks,[[:space:]]*$/c\    colorlinks=false, pdfborder={0 0 0},' "$TEX"
}

# hyperref (TL2023 + \DocumentMetadata) no expande \textgreater{} & co. dentro de
# pdftitle/pdfauthor/pdfsubject/pdfkeywords y los deja literales en /Info y XMP.
# Se sustituyen por el carácter real solo en esas líneas del hypersetup.
fix_pdf_metadata_strings() {
  sed -i -E '/^[[:space:]]*pdf(title|author|subject|keywords)=/{
    s/\\textgreater\{\}/>/g
    s/\\textless\{\}/</g
    s/\\textbar\{\}/|/g
    s/\\textasciitilde\{\}/~/g
    s/\\textasciicircum\{\}/^/g
  }' "$TEX"
}

compile_pdf() {
  (
    cd "$TMPDIR"

    local pass rc log="${BASE}.log"
    for pass in 1 2; do
      rc=0
      lualatex -interaction=nonstopmode "$(basename "$TEX")" || rc=$?
      if (( rc != 0 )); then
        # Regla fija: código != 0 solo se tolera si no hay errores TeX ("! ...")
        # y se generó el PDF; los avisos de selnolig/ligkern entran aquí.
        if grep -q '^!' "$log" || [[ ! -f "${BASE}.pdf" ]]; then
          echo "lualatex pasada $pass: código $rc con errores TeX" >&2
          return "$rc"
        fi
        echo "MD-NOTE pasada $pass: código $rc sin errores TeX (avisos Lua); se continúa." >&2
      fi
    done
  )
}

publish_pdf() {
  local generated="$TMPDIR/${BASE}.pdf"
  [ -f "$generated" ] || fail "No se generó el PDF esperado: $generated"
  mv -f "$generated" "$OUT_PDF"
}

font_diagnostics() {
  {
    echo "===== MD-FONT-DIAG CONFIG ====="
    echo "DEBUG=$DEBUG VERBOSE=$VERBOSE PDF_A_MODE=$PDF_A_MODE"
    echo "MD_USER_FONTS_PATH=$MD_USER_FONTS_PATH"
    echo "MD_FONT_FALLBACK_POLICY=${MD_FONT_FALLBACK_POLICY:-off}"
    for role in MAIN H1 H2 H3 H4 H5 H6; do
      for kind in NAME REGULAR_FILE BOLD_FILE ITALIC_FILE BOLDITALIC_FILE; do
        var="MD_${role}_FONT_${kind}"
        echo "$var=${!var:-<unset>}"
        if [[ "$kind" == *_FILE ]]; then
          path="${MD_USER_FONTS_PATH%/}/${!var:-}"
          if [ -f "$path" ]; then echo "  FILE=present $path"; else echo "  FILE=missing $path"; fi
        fi
      done
    done
    echo "===== MD-FONT-DIAG TOOLS ====="
    command -v lualatex || true
    command -v pandoc || true
    command -v pdffonts || true
  } >> "$LOG_FILE" 2>&1
}

embedded_font_diagnostics() {
  local pdf="$OUT_PDF"
  {
    echo "===== MD-FONT-DIAG EMBEDDED ====="
    if command -v pdffonts >/dev/null 2>&1; then
      pdffonts "$pdf" || true
    else
      echo "pdffonts not installed; inspect PDF font properties manually"
    fi
    echo "===== MD-FONT-DIAG TEX LOG EXTRACT ====="
    if [ -f "$TMPDIR/${BASE}.log" ]; then
      grep 'MD-FONT-DIAG' "$TMPDIR/${BASE}.log" || true
    fi
  } >> "$LOG_FILE" 2>&1
}

# Main
# -----------------------------------------------------------------------------
STEP_TOTAL_SECONDS=0
PIPELINE_START_SECONDS=$SECONDS

if [ "$PDF_A_MODE" -eq 1 ]; then
  echo "Generando PDF/A: $OUT_PDF"
else
  echo "Generando PDF: $OUT_PDF"
fi

if [ "$PDF_A_MODE" -eq 1 ]; then
  run_step "Preparando metadatos PDF/A" create_pdfa_xmpdata
fi
run_step "Diagnostico de fuentes" font_diagnostics
run_step "Generando preambulo LaTeX" generate_preamble
run_step "Generando header LaTeX" generate_header
run_step "Generando filtro Lua" generate_lua_filter
run_step "Generando TeX con Pandoc" run_pandoc
if [ "${MD_COLOR_EMOJI:-1}" -eq 1 ]; then
  run_step "Copiando assets OpenMoji usados" copy_emoji_assets
fi
run_step "Uniendo preambulo y TeX" inject_preamble_into_tex
run_step "Compilando PDF con LuaLaTeX" compile_pdf
run_step "Publicando PDF final" publish_pdf
run_step "Inspeccionando fuentes incrustadas" embedded_font_diagnostics

#echo "⏱️ Tiempo acumulado de pasos: ${STEP_TOTAL_SECONDS}s"
echo "🕑 Tiempo total de reloj: $((SECONDS - PIPELINE_START_SECONDS))s"
echo "🆗 PDF generado: $OUT_PDF"


# ISSUE
# Revisar por qué cuando el markdown, contiene horizontal line, tipo:
#
# Un parafo
# ----
# Otro parrafo
#
# Falla al parsearlo como si fuera el yaml, de metadata
#
# Sin embargo:
#
# Un parafo
#
# ----
#
# Otro parrafo
#
# Funciona perfectamente.
