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
#   MD_CODE_SMART_BREAKS=1     cortes de página en bloques de código por línea en blanco.
#   MD_BREAK_BASE=300          penalización entre filas de un mismo párrafo.
#   MD_BREAK_BOX=5000          penalización entre filas con trazos de caja.
#   PDF_A_MODE=1               genera PDF/A; por defecto 1.
#   PDF_A_STANDARD=a-2u        a-1b (PDF 1.4), a-2u, a-3u (PDF 1.7); por defecto a-2u.
#   PDF_A_LANG=es-ES           idioma XMP; por defecto es-ES.
#   MD_VERAPDF=0|1            valida al final con veraPDF (por defecto 0).
#   VERAPDF=verapdf           ejecutable de veraPDF o ruta a su lanzador.
#   PANDOC_GEOMETRY=margin=2.5cm
#   PANDOC_PAPERSIZE=a4
#   PANDOC_DOCUMENTCLASS=scrartcl
#   MD_HEADER_FOOTER_COPY=0|1         0 = encabezados y pies como formas (por defecto), 1 = texto.
#   MD_HEADER_{ODD,EVEN}_{INNER,CENTER,OUTER} / MD_FOOTER_{ODD,EVEN}_{INNER,CENTER,OUTER}: ver docs/encabezados-y-pies.md.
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
#   MD_MATH_FONT_NAME=Fira Math
#   MD_MATH_FONT_FILE=FiraMath-Regular.otf
#
# Código (ver docs/codigo-y-enlaces.md):
#   MD_CODE_COPY=0|1           1 = código como formas y copia por el ancla (ActualText).
#   MD_CODE_ANCHOR=│           ancla del margen; vacío o 0 = sin ancla.
#   MD_CODE_LINENUMBERS=0|1    números de línea (siempre forma, nunca se copian).
#   MD_CODE_WRAP_INDENT=8      sangría de las filas de continuación; MD_CODE_WRAP_MARK=↳ marca en el margen.
#   MD_CODE_HIGHLIGHT=mono    resaltado; old-terminal usa únicamente colores.
#
# Nota: emoji color vectorial OpenMoji/PDF opcional con ActualText;
# sólo promociona clusters seleccionados por emojifont y nunca en bloques de código.

set -euo pipefail
export LANG="${LANG:-C.UTF-8}"
export LC_ALL="${LC_ALL:-C.UTF-8}"
SCRIPT_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(dirname "$SCRIPT_PATH")"
source "$SCRIPT_DIR/bash/pipeline.sh"
source "$SCRIPT_DIR/bash/render-template.sh"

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
[[ "$PDF_A_STANDARD" =~ ^a-(1[ab]|2[abu]|3[abu])$ ]] || { echo "PDF_A_STANDARD=$PDF_A_STANDARD no válido (a-1a a-1b a-2a a-2b a-2u a-3a a-3b a-3u)" >&2; exit 1; }
PDFA_LABEL="PDF/A-${PDF_A_STANDARD#a-}"                           # PDF/A-2u
PDFA_VERSION=1.7; [[ "$PDF_A_STANDARD" == a-1* ]] && PDFA_VERSION=1.4
PDF_A_LANG="${PDF_A_LANG:-es-ES}"
MD_VERAPDF="${MD_VERAPDF:-0}"
VERAPDF="${VERAPDF:-verapdf}"
[[ "$MD_VERAPDF" =~ ^[01]$ ]] || { echo "MD_VERAPDF debe ser 0 o 1" >&2; exit 1; }
VERAPDF_STEP="Validando $PDFA_LABEL (veraPDF)"
if [[ "$MD_VERAPDF" == 0 || "$PDF_A_MODE" != 1 ]]; then
  VERAPDF_STEP="Validación veraPDF (desactivada)"
fi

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

# Matemáticas: un único fichero OpenType con tabla MATH (lo usa unicode-math).
MD_MATH_FONT_NAME="${MD_MATH_FONT_NAME:-Fira Math}"
MD_MATH_FONT_FILE="${MD_MATH_FONT_FILE:-FiraMath-Regular.otf}"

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
# Campos de formulario ([[___]]): caja tenue con solo el borde inferior. La fuente va completa en el PDF.
MD_FIELD_FONT_FILE="${MD_FIELD_FONT_FILE:-$MD_MONO_FONT_REGULAR_FILE}"
MD_FIELD_FILL_GRAY="${MD_FIELD_FILL_GRAY:-0.95}"
MD_FIELD_BORDER_GRAY="${MD_FIELD_BORDER_GRAY:-0.45}"
MD_FIELD_BORDER_WIDTH="${MD_FIELD_BORDER_WIDTH:-0.5pt}"
# Enlaces (efecto fx "link"): subrayado y halo. Solo colores sólidos y clips, sin transparencia.
# El halo es el trazo blanco que sale de los glifos y corta el subrayado bajo los descendentes.
MD_LINK_UNDERLINE_OFFSET="${MD_LINK_UNDERLINE_OFFSET:-1.2pt}"      # distancia de la línea a la línea base
MD_LINK_UNDERLINE_THICKNESS="${MD_LINK_UNDERLINE_THICKNESS:-0.28pt}"
MD_LINK_UNDERLINE_COLOR="${MD_LINK_UNDERLINE_COLOR:-0}"            # gris "g" o "r g b" (0-1)
MD_LINK_HALO_OFFSET="${MD_LINK_HALO_OFFSET:-0.9pt}"                # distancia del halo a la envolvente del glifo; 0pt = sin halo
MD_LINK_HALO_COLOR="${MD_LINK_HALO_COLOR:-1}"                      # color del papel (blanco); "0.95 0.65 0.90" para depurar
MD_LINK_COPY="${MD_LINK_COPY:-0}"                                  # 1 = al copiar un enlace [texto](url) se pega con su destino (ActualText en la primera y la última palabra)
# Encabezados y pies: texto LaTeX de una línea; vacío desactiva la zona.
# Exterior/interior se reflejan según la paridad; no se modifican los márgenes del cuerpo.
MD_HEADER_FOOTER_COPY="${MD_HEADER_FOOTER_COPY:-0}"                              # 0 = formas; 1 = texto copiable (encabezados y pies)
[[ "$MD_HEADER_FOOTER_COPY" =~ ^[01]$ ]] || { echo "MD_HEADER_FOOTER_COPY debe ser 0 o 1" >&2; exit 1; }
MD_HEADER_ODD_OUTER="${MD_HEADER_ODD_OUTER-}"
MD_HEADER_ODD_CENTER="${MD_HEADER_ODD_CENTER-}"
MD_HEADER_ODD_INNER="${MD_HEADER_ODD_INNER-}"
MD_HEADER_EVEN_OUTER="${MD_HEADER_EVEN_OUTER-}"
MD_HEADER_EVEN_CENTER="${MD_HEADER_EVEN_CENTER-}"
MD_HEADER_EVEN_INNER="${MD_HEADER_EVEN_INNER-}"
MD_FOOTER_ODD_OUTER="${MD_FOOTER_ODD_OUTER-\\pagemark}"
MD_FOOTER_ODD_CENTER="${MD_FOOTER_ODD_CENTER-}"
MD_FOOTER_ODD_INNER="${MD_FOOTER_ODD_INNER-}"
MD_FOOTER_EVEN_OUTER="${MD_FOOTER_EVEN_OUTER-\\pagemark}"
MD_FOOTER_EVEN_CENTER="${MD_FOOTER_EVEN_CENTER-}"
MD_FOOTER_EVEN_INNER="${MD_FOOTER_EVEN_INNER-}"
# Separadores: grosor 0pt = sin línea; la separación es respecto a la caja
# tipográfica de la cabecera/pie. Colores RGB de 0 a 255, como MD_Hn_GRAY.
MD_HEADER_COLOR="${MD_HEADER_COLOR:-0,0,0}"
MD_HEADER_RULE="${MD_HEADER_RULE:-0pt}"
MD_HEADER_RULE_COLOR="${MD_HEADER_RULE_COLOR:-120,120,120}"
MD_HEADER_RULE_GAP="${MD_HEADER_RULE_GAP:-2pt}"
MD_FOOTER_COLOR="${MD_FOOTER_COLOR:-0,0,0}"
MD_FOOTER_RULE="${MD_FOOTER_RULE:-0pt}"
MD_FOOTER_RULE_COLOR="${MD_FOOTER_RULE_COLOR:-120,120,120}"
MD_FOOTER_RULE_GAP="${MD_FOOTER_RULE_GAP:-2pt}"
# No alterar la generación habitual de los títulos si no se usan marcas.
MD_RUNNING_MARKS=0
for kind in HEADER FOOTER; do
  for parity in ODD EVEN; do
    for zone in INNER CENTER OUTER; do
      field="MD_${kind}_${parity}_${zone}"
      case "${!field}" in
        *'\leftmark'*|*'\rightmark'*) MD_RUNNING_MARKS=1 ;;
      esac
    done
  done
done
export MD_RUNNING_MARKS
MD_CODE_ANCHOR="${MD_CODE_ANCHOR-│}"                              # ancla en el margen de cada línea de código; vacío o 0 = sin ancla. Con MD_CODE_COPY=1 es texto y lleva el ActualText de la línea (se copia); con MD_CODE_COPY=0 se dibuja como forma, no seleccionable
MD_CODE_ANCHOR_COLOR="${MD_CODE_ANCHOR_COLOR:-0.6}"                # gris "g" o "r g b" (0-1) del ancla y de los números de línea
MD_CODE_LINENUMBERS="${MD_CODE_LINENUMBERS:-0}"                    # 1 = números de línea: siempre se dibujan como forma, nunca se copian
MD_CODE_LINENUMBER_SIZE="${MD_CODE_LINENUMBER_SIZE:-}"             # vacío = tamaño del código menos 2pt
MD_CODE_WRAP_INDENT="${MD_CODE_WRAP_INDENT:-8}"                    # celdas que sangran el texto de las filas de continuación, además de la sangría de la propia línea
MD_CODE_WRAP_MARK="${MD_CODE_WRAP_MARK-↳}"                        # marca de continuación en el margen, junto a los números (forma, no seleccionable, color del ancla); vacío = sin marca; sin margen (sin ancla ni números) no se dibuja
MD_ATTACH_SOURCE="${MD_ATTACH_SOURCE:-0}"                          # 1 = adjunta el Markdown original (PDF/A-2 solo admite adjuntos PDF/A: usa PDF_A_STANDARD=a-3u)
[ -n "$MD_CODE_LINENUMBER_SIZE" ] || MD_CODE_LINENUMBER_SIZE='\dimexpr\MDCodeFontSize-2pt\relax'
if [ "$MD_ATTACH_SOURCE" = 1 ] && [ "$PDF_A_MODE" = 1 ] && [[ "$PDF_A_STANDARD" == a-1* || "$PDF_A_STANDARD" == a-2* ]]; then
  echo "Aviso: MD_ATTACH_SOURCE=1 con $PDF_A_STANDARD: PDF/A-1 no admite adjuntos y PDF/A-2 solo PDF/A; usa PDF_A_STANDARD=a-3u" >&2
fi
# /CIDSet: LuaTeX lo escribe sin el CID 0 y veraPDF lo rechaza en PDF/A-2 y -3, donde es opcional: se omite.
# En PDF/A-1 se deja: allí es obligatorio para los subconjuntos CID (veraPDF 1.30 lo da por bueno).
MD_OMIT_CIDSET=1; [ "$PDF_A_MODE" = 1 ] && [[ "$PDF_A_STANDARD" == a-1* ]] && MD_OMIT_CIDSET=0
MD_CODE_COPY="${MD_CODE_COPY:-0}"                                  # cómo se copia el código: 0 = texto del PDF; 1 = el código se dibuja como formas y cada línea se copia por su ancla (ActualText)
# Ancla (glifo del margen): se dibuja siempre salvo MD_CODE_ANCHOR vacío o 0. MD_CODE_COPY decide su función:
# forma -> ancla de texto con ActualText (MD_ANCHOR_ON=1); texto -> ancla como forma, sin ActualText.
# Con ancla o con números hay margen (gutter) y las líneas en blanco son filas numeradas.
MD_ANCHOR_SHOW=1; { [ -z "$MD_CODE_ANCHOR" ] || [ "$MD_CODE_ANCHOR" = 0 ]; } && MD_ANCHOR_SHOW=0
MD_ANCHOR_ON=0; [ "$MD_CODE_COPY" = 1 ] && [ "$MD_ANCHOR_SHOW" = 1 ] && MD_ANCHOR_ON=1
MD_GUTTER_ON=$MD_ANCHOR_SHOW; [ "$MD_CODE_LINENUMBERS" = 1 ] && MD_GUTTER_ON=1
if [ "$MD_CODE_COPY" = 1 ] && [ "$MD_ANCHOR_SHOW" = 0 ] && [ "$MD_ATTACH_SOURCE" != 1 ]; then
  echo "Aviso: MD_CODE_COPY=1 sin ancla: el código no se podrá copiar (sin texto ni ActualText)" >&2
fi
MD_LINK_UNDERLINE_SKIP="${MD_LINK_UNDERLINE_SKIP:-1}"              # 1 = el subrayado se interrumpe donde toca el halo (salto de tinta)
MD_LINK_HALO_CROWN_WIDTH="${MD_LINK_HALO_CROWN_WIDTH:-0pt}"        # ancho del anillo exterior del halo (corona); 0pt = sin corona
MD_LINK_HALO_CROWN_COLOR="${MD_LINK_HALO_CROWN_COLOR:-0}"          # color de la corona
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

# Cortes de página inteligentes en bloques de código: 1 = penalizaciones por fila.
# El corte preferido es una línea en blanco (penalización 0).
MD_CODE_SMART_BREAKS="${MD_CODE_SMART_BREAKS:-1}"
MD_BREAK_BASE="${MD_BREAK_BASE:-300}"    # entre filas de un mismo párrafo
MD_BREAK_BOX="${MD_BREAK_BOX:-5000}"     # entre filas con caracteres de caja
export MD_LINK_COPY MD_CODE_SMART_BREAKS MD_BREAK_BASE MD_BREAK_BOX MD_ANCHOR_ON MD_GUTTER_ON MD_CODE_WRAP_MARK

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
# Sin elección expresa y sin los PDF de OpenMoji, se usa la negra.
if [[ -z "${MD_COLOR_EMOJI:-}" ]]; then
  if [[ -d "$OPENMOJI_IMG_DIR" ]]; then
    MD_COLOR_EMOJI=1
  else
    MD_COLOR_EMOJI=0
    echo "Emojis en blanco y negro: no están los PDF de color en $OPENMOJI_IMG_DIR" >&2
  fi
fi
export MD_COLOR_EMOJI OPENMOJI_IMG_DIR EMOJI_LIST

# Smart horizontal rules / smart-lines.
SMART_HR_KEEP_LINES="${SMART_HR_KEEP_LINES:-10}"
# Smart tables: lineas reservadas antes de titulo/cabecera de tabla.
SMART_TABLE_KEEP_LINES="${SMART_TABLE_KEEP_LINES:-8}"
SMART_TABLE_MAX_ATOMIC_ROWS="${SMART_TABLE_MAX_ATOMIC_ROWS:-5}"
export SMART_TABLE_KEEP_LINES SMART_TABLE_MAX_ATOMIC_ROWS
# Tablas editoriales: dimensiones en pt y colores PDF gris/RGB 0–1.
MD_TABLE_EDITORIAL="${MD_TABLE_EDITORIAL:-1}"
MD_TABLE_MIN_FRACTION="${MD_TABLE_MIN_FRACTION:-0.48}"
MD_TABLE_MAX_FRACTION="${MD_TABLE_MAX_FRACTION:-0.94}"
MD_TABLE_MIN_COLUMN="${MD_TABLE_MIN_COLUMN:-35pt}"
MD_TABLE_PADDING_X="${MD_TABLE_PADDING_X:-8pt}"
MD_TABLE_RADIUS="${MD_TABLE_RADIUS:-4pt}"
MD_TABLE_BORDER_WIDTH="${MD_TABLE_BORDER_WIDTH:-0.45pt}"
MD_TABLE_BORDER_COLOR="${MD_TABLE_BORDER_COLOR:-0.27}"
MD_TABLE_RULE_WIDTH="${MD_TABLE_RULE_WIDTH:-0.35pt}"
MD_TABLE_RULE_COLOR="${MD_TABLE_RULE_COLOR:-0.27}"
MD_TABLE_HEADER_FILL="${MD_TABLE_HEADER_FILL:-none}"
MD_TABLE_ODD_FILL="${MD_TABLE_ODD_FILL:-none}"
MD_TABLE_EVEN_FILL="${MD_TABLE_EVEN_FILL:-0.965}"
MD_TABLE_BODY_SIZE="${MD_TABLE_BODY_SIZE:-9.5pt}"
MD_TABLE_HEADER_SIZE="${MD_TABLE_HEADER_SIZE:-10.5pt}"
MD_TABLE_LINE_HEIGHT="${MD_TABLE_LINE_HEIGHT:-12.8pt}"
MD_TABLE_ROW_STRETCH="${MD_TABLE_ROW_STRETCH:-1.35}"
export MD_TABLE_EDITORIAL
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

export MD_FONT_FALLBACK_POLICY MD_HEADER_FONT_CHAIN MD_H1_FONT_CHAIN MD_H2_FONT_CHAIN MD_H3_FONT_CHAIN MD_H4_FONT_CHAIN MD_H5_FONT_CHAIN MD_H6_FONT_CHAIN MD_BODY_FONT_CHAIN MD_CODE_FONT_CHAIN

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
  local rc=$?
  if [[ "$DEBUG" -eq 0 && "$rc" -eq 0 ]]; then
    rm -rf "$TMPDIR"
  else
    echo
    echo "⚪ DEBUG=$DEBUG"
    echo "temporales conservados en:"
    echo "  $TMPDIR"
    echo "Log completo:"
    echo "  $LOG_FILE"
  fi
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
if [[ "$MD_VERAPDF" == 1 && "$PDF_A_MODE" == 1 ]]; then
  need_cmd "$VERAPDF"
fi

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
  [[ -f "${MD_USER_FONTS_PATH}${MD_MATH_FONT_FILE}" ]]     || missing+=("${MD_USER_FONTS_PATH}${MD_MATH_FONT_FILE}")
  if [[ "${MD_COLOR_EMOJI}" == "1" && ! -d "$OPENMOJI_IMG_DIR" ]]; then
    missing+=("$OPENMOJI_IMG_DIR (carpeta; o usa MD_COLOR_EMOJI=0)")
  fi
  if (( ${#missing[@]} )); then
    mapfile -t missing < <(printf '%s\n' "${missing[@]}" | sort -u)
    echo "❌ Faltan recursos requeridos (${#missing[@]}):" >&2
    printf '   %s\n' "${missing[@]}" >&2
    if [[ "$MD_FONT_FILES" == "strict" ]]; then
      echo "   Carpeta de fuentes: $MD_USER_FONTS_PATH  (cámbiala con MD_USER_FONTS_PATH)" >&2
      echo "   Para descargarlas: fonts/get-fonts.sh, en el repositorio de md2pdf" >&2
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
TMPDIR="$(mktemp -d "${MD_TMP_ROOT%/}/md2pdf-${TS}-${BASE_SAFE}-$$-XXXXXXXX")"
TMPDIR="$(cd "$TMPDIR" && pwd)"
LOG_FILE="$TMPDIR/pipeline.log"
: > "$LOG_FILE"
trap cleanup EXIT

RESOURCE_DIR="$SCRIPT_DIR"
LATEX_DIR="$RESOURCE_DIR/latex"

# Código Lua (filtro de pandoc y librería fx) en ficheros aparte, junto al script.
LUA_DIR="${MD2PDF_LUA_DIR:-$RESOURCE_DIR/lua}"
[[ -f "$LUA_DIR/filter.lua" && -f "$LUA_DIR/ansi-art.lua" && -f "$LUA_DIR/fxlib.lua" && -f "$LUA_DIR/ttfglyph.lua" && -f "$LUA_DIR/codecopy.lua" && -f "$LUA_DIR/gridwrap.lua" && -f "$LUA_DIR/linkcopy.lua" && -f "$LUA_DIR/formfield.lua" ]] || fail "No encuentro los ficheros Lua en $LUA_DIR (filter.lua, ansi-art.lua, fxlib.lua, ttfglyph.lua, codecopy.lua, gridwrap.lua, linkcopy.lua, formfield.lua)"

MD="$TMPDIR/${BASE}.md"
PREAMBLE="$TMPDIR/preamble-md2pdf.tex"
HEADER="$TMPDIR/header-md2pdf.tex"
TEX="$TMPDIR/${BASE}.tex"
LUA_FILTER="$LUA_DIR/filter.lua"
[[ -f "$LUA_DIR/tablefx.lua" ]] || fail "No encuentro tablefx.lua en $LUA_DIR"
EMOJI_LIST="$TMPDIR/${BASE}.emoji-list"
  export MD_BULLET_TEX_FILE="$TMPDIR/md-list-bullets.tex"
PDFA_XMPDATA="$TMPDIR/${BASE}.xmpdata"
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

  keywords="Markdown\\sep Pandoc\\sep LuaLaTeX\\sep $PDFA_LABEL"
  creator="LaTeX via pandoc"
  producer="LuaTeX-1.24.0"

  render_template "$LATEX_DIR/xmpdata.tex.in" > "$PDFA_XMPDATA"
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

    if [[ "$PDF_A_STANDARD" == a-1* ]]; then
      # PARCHE (deuda técnica). PDF/A-1 prohíbe grupos de transparencia en los XObject de formulario y LuaTeX
      # copia el /Group de la página incluida; los PDF de OpenMoji lo traen (resto del generador) aunque sean
      # rellenos planos. Aquí se renombra la clave, con la misma longitud, y el PDF sigue siendo válido.
      # Los PDF de OpenMoji son PDF 1.5 con flujos de objetos: el /Group va comprimido y hay que descomprimirlo (qpdf).
      # Solución buena: regenerar la carpeta openmoji-pdf-rgb sin grupo de página y quitar este parche (y qpdf).
      command -v qpdf >/dev/null 2>&1 || fail "PDF/A-1 con emoji en color necesita qpdf (parche del /Group de OpenMoji)"
      qpdf --object-streams=disable --stream-data=preserve "$src" "$out.plain" \
        && LC_ALL=C sed 's#/Group#/Grxxp#g' "$out.plain" > "$out" && rm -f "$out.plain"
    else
      cp "$src" "$out"
    fi
    echo "Asset emoji copiado: $out_name desde ${asset_hex}.pdf"
  done < "$EMOJI_LIST"
}

generate_preamble() {
  local MD_PDFA_SUFFIX="${PDF_A_STANDARD#a}"
  render_template "$LATEX_DIR/preamble.tex.in" > "$PREAMBLE"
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
  MD_MATH_BRANCH='#1'
  [[ -f "${MD_USER_FONTS_PATH%/}/$MD_MATH_FONT_FILE" ]] || { MD_MATH_BRANCH='#2'; echo "MD-FONT-DIAG MISSING MATH: $MD_MATH_FONT_FILE" >> "$LOG_FILE"; }
  local MD_ATTACH_SOURCE_TEX="" MD_LINK_UNDERLINE_SKIP_BOOL=false
  if [[ "$MD_ATTACH_SOURCE" == 1 ]]; then
    MD_ATTACH_SOURCE_TEX="$(printf '%s\n%s\n' '\usepackage{embedfile}' "\\AtBeginDocument{\\embedfile[desc={Markdown original}]{$(basename "$MD")}}")"
  fi
  [[ "$MD_LINK_UNDERLINE_SKIP" != 1 ]] || MD_LINK_UNDERLINE_SKIP_BOOL=true
  render_template "$LATEX_DIR/header.tex.in" > "$HEADER"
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
  # Trixie trae Pandoc 3.1.11.1; la opción nueva llegó después.
  # El filtro Lua genera el código, por lo que ambos escritores deben
  # desactivar el lexer nativo de LaTeX.
  local pandoc_help highlight_args
  pandoc_help="$(pandoc --help)" || return
  highlight_args=(--no-highlight)
  [[ "$pandoc_help" != *"--syntax-highlighting"* ]] || highlight_args=(--syntax-highlighting=none)
  local source_env=()
  [ "$MD_CODE_COPY" = 1 ] && source_env=(MD_SOURCE_MD="$MD")
  env "${source_env[@]}" pandoc -s "$MD" \
    ${title_args[@]+"${title_args[@]}"} \
    -f markdown+definition_lists+fenced_code_blocks+backtick_code_blocks+smart \
    -t latex \
    --pdf-engine=lualatex \
    --lua-filter="$LUA_FILTER" \
    -H "$HEADER" \
    "${highlight_args[@]}" \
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

# Resumen de los errores de TeX para run_step: uno por lugar del .tex, sin la
# cascada que provoca el primero. Devuelve 1 (y run_step muestra el log) si no
# hay nada que resumir.
compile_pdf_failure() {
  local texlog="$TMPDIR/${BASE}.log" body_line=0
  [[ -f "$texlog" ]] && grep -q '^!' "$texlog" || return 1
  body_line="$(grep -n -m1 '\\begin{document}' "$TEX" | cut -d: -f1 || true)"
  TEXLOG="$texlog" MD_SRC="$INPUT_ABS" BODY_LINE="${body_line:-0}" perl -e '
    local $/; open my $f, "<", $ENV{TEXLOG} or exit 1; my $log = <$f>; close $f;
    open my $s, "<", $ENV{MD_SRC}; my @md = do { local $/ = "\n"; $s ? <$s> : () };
    my @err;
    while ($log =~ /^! ([^\n]*)\n(?:(?!l\.\d|! )[^\n]*\n){0,8}l\.(\d+) ([^\n]*)\n([^\n]*)\n/mg) {
      my ($msg, $n, $ctx, $rest) = ($1, $2, $3, $4);
      if (@err && $err[-1]{n} == $n) { $err[-1]{extra}++; next }
      push @err, { msg => $msg, n => $n, ctx => $ctx, rest => $rest, extra => 0 };
    }
    exit 1 unless @err;
    printf "\nLuaLaTeX no pudo componer el documento: %d problema%s\n", scalar @err, @err == 1 ? "" : "s";
    my $i = 0;
    for my $e (@err) {
      my ($what, $macro);
      if ($e->{msg} =~ /^Undefined control sequence/) {
        ($macro) = $e->{ctx} =~ /(\\[A-Za-z@]+)\s*$/;
        $what = "Comando desconocido " . ($macro // "");
      } elsif ($e->{msg} =~ /^Missing \$ inserted/) {
        $what = "Fórmula sin cerrar o símbolo matemático fuera de una fórmula";
      } elsif ($e->{msg} =~ /extra \}|Missing \} inserted|Too many \}|Paragraph ended before/) {
        $what = "Llaves sin cerrar o de más";
      } else {
        $what = $e->{msg};
      }
      my $snippet = "$e->{ctx} $e->{rest}";
      $snippet =~ s/\\MDUseMainFont\s*\{([^{}]*)\}/$1/g;   # envoltorio interno de md2pdf
      $snippet =~ s/\\MDUseMainFont\s*//g;
      $snippet =~ s/\s+/ /g; $snippet =~ s/^ | $//g;
      $snippet = substr($snippet, 0, 97) . "..." if length $snippet > 100;
      my $where = $e->{n} < $ENV{BODY_LINE} ? "en la plantilla de md2pdf (línea $e->{n} del .tex), no en el documento"
                : ($snippet =~ /\\[(\[]/ ? "en una fórmula" : "cerca de") . ": $snippet";
      printf "  %d. %s — %s%s\n", ++$i, $what, $where, $e->{extra} ? " (+$e->{extra} errores en cascada)" : "";
      if ($macro && @md) {
        my @lines = grep { $md[$_] =~ /\Q$macro\E(?![A-Za-z@])/ } 0 .. $#md;
        printf "     Probablemente en la línea %s del .md\n", join(", ", map { $_ + 1 } @lines[0 .. ($#lines < 2 ? $#lines : 2)]) if @lines;
      }
    }
    print "  Log de TeX: $ENV{TEXLOG}\n";
  ' && return 0
  # LuaLaTeX también se cae si a una fuente solo se le piden símbolos que no tiene.
  check_missing_glyphs >/dev/null && return 1
  check_missing_glyphs_failure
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

# LuaLaTeX no falla ante un símbolo que su fuente no tiene: lo omite y lo anota en
# su log. Aquí se convierte en un fallo, para no publicar un PDF incompleto.
# Los caracteres invisibles (ZWJ, selectores de variante...) no cuentan.
check_missing_glyphs() {
  perl -CS -ne '
    next unless /^Missing character: There is no .* \(U\+([0-9A-F]+)\) in font/;
    print "$1\n" unless $seen{$1}++ || chr(hex $1) =~ /[\p{Default_Ignorable_Code_Point}\p{Cc}]/;
  ' "$TMPDIR/${BASE}.log" > "$TMPDIR/glifos-ausentes.txt"
  [[ ! -s "$TMPDIR/glifos-ausentes.txt" ]] || return 1
  echo "Todos los símbolos del documento tienen dibujo."
}

check_missing_glyphs_failure() {
  report_missing_glyphs "$TMPDIR/glifos-ausentes.txt" "$INPUT_ABS" || return 1
  echo "❌ PDF no publicado. Temporales: $TMPDIR"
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

validate_pdfa() {
  if [[ "$MD_VERAPDF" == 0 || "$PDF_A_MODE" != 1 ]]; then
    echo "Validación omitida (MD_VERAPDF=$MD_VERAPDF, PDF_A_MODE=$PDF_A_MODE)"
    return 0
  fi

  # No autodetectar el perfil a partir de los metadatos: contrastar el PDF
  # con el estándar solicitado por el usuario. Se valida el PDF de los
  # temporales: si no cumple, no se publica.
  local pdf="$TMPDIR/${BASE}.pdf" report="$TMPDIR/verapdf.xml" rc=0
  [ -f "$pdf" ] || fail "No se generó el PDF esperado: $pdf"
  echo "Validando $pdf con el perfil $PDFA_LABEL"
  "$VERAPDF" --format xml --flavour "${PDF_A_STANDARD#a-}" "$pdf" > "$report" || rc=$?
  cat "$report"
  echo "Informe XML: $report"
  if [[ "$rc" == 1 ]]; then
    echo "El PDF no cumple $PDFA_LABEL."
  elif (( rc != 0 )); then
    echo "veraPDF no pudo completar la validación (código $rc)."
  # Defensa adicional para lanzadores externos que no propagan el código
  # de salida: no declarar conformidad sin el resultado positivo en XML.
  elif [[ ! -s "$report" ]] || ! perl -0777 -ne '
    exit !(/<validationReport\b(?=[^>]*\bjobEndStatus="normal")(?=[^>]*\bisCompliant="true")[^>]*>/s)
  ' "$report"; then
    echo "veraPDF no confirmó la conformidad en su informe XML."
    rc=1
  fi
  return "$rc"
}

# Resume en pantalla las reglas incumplidas del informe de veraPDF y dice dónde
# queda el PDF, que no se publica.
validate_pdfa_failure() {
  local pdf="$TMPDIR/${BASE}.pdf" report="$TMPDIR/verapdf.xml"
  [[ -s "$report" ]] || return 1
  PDFA_LABEL="$PDFA_LABEL" perl -0777 -ne '
    my $n = 0;
    while (/<rule\b([^>]*\bstatus="failed"[^>]*)>\s*<description>(.*?)<\/description>/sg) {
      my ($a, $d) = ($1, $2);
      my ($c) = $a =~ /clause="([^"]*)"/;
      my ($t) = $a =~ /testNumber="([^"]*)"/;
      my ($f) = $a =~ /failedChecks="([^"]*)"/;
      $d =~ s/&quot;/"/g; $d =~ s/&lt;/</g; $d =~ s/&gt;/>/g; $d =~ s/&amp;/&/g; $d =~ s/\s+/ /g;
      print "⚠️ El PDF no cumple $ENV{PDFA_LABEL}:\n" unless $n++;
      print "   $c-$t (×$f): $d\n";
    }
    exit($n ? 0 : 1);
  ' "$report" || return 1
  echo "❌ PDF no publicado; queda en los temporales: $pdf"
  echo "   Informe completo: $report"
}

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

# --- Pipeline ---
pipeline_start
STEP_ENABLED[create_pdfa_xmpdata]="$PDF_A_MODE"
STEP_ENABLED[copy_emoji_assets]="$MD_COLOR_EMOJI"

if [ "$PDF_A_MODE" -eq 1 ]; then
  echo "Generando PDF/A: $OUT_PDF"
else
  echo "Generando PDF: $OUT_PDF"
fi

run_step "Preparando metadatos PDF/A" create_pdfa_xmpdata
run_step "Diagnostico de fuentes" font_diagnostics
run_step "Generando preambulo LaTeX" generate_preamble
run_step "Generando header LaTeX" generate_header
run_step "Generando TeX con Pandoc" run_pandoc
run_step "Copiando assets OpenMoji usados" copy_emoji_assets
run_step "Uniendo preambulo y TeX" inject_preamble_into_tex
run_step "Compilando PDF con LuaLaTeX" compile_pdf
run_step "Comprobando símbolos sin dibujo" check_missing_glyphs
run_step "$VERAPDF_STEP" validate_pdfa
run_step "Publicando PDF final" publish_pdf
run_step "Inspeccionando fuentes incrustadas" embedded_font_diagnostics

#echo "⏱️ Tiempo acumulado de pasos: ${STEP_TOTAL_SECONDS}s"
echo "🕑 Tiempo total de reloj: $((SECONDS - PIPELINE_START_SECONDS))s"
echo "🆗 PDF generado: $OUT_PDF"
