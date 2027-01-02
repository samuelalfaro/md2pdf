#!/usr/bin/env bash
# md2pdf_v3.sh — backend HTML5 / Chromium.
# Bash conserva la orquestación; Chromium imprime HTML5 directamente.
# Uso: md2pdf_v3.sh fichero.md [salida.pdf]
# MD_CHROMIUM_HIGHLIGHT=monochrome|none|nombre|ruta.theme
#   por defecto: tema editorial junto al script, si existe.
# MD_CODE_LINENUMBERS=0|1     numeración CSS para todos los bloques de código.
# MD_CODE_FONT_SIZE=10pt, MD_CODE_LINE_HEIGHT=10.25pt, MD_CODE_INDENT=15pt,
# MD_CODE_WRAP_INDENT=8      sobreescrituras opcionales del CSS (unidades explícitas).
# MD_CODE_TRACKING=-0.25pt    espaciado entre caracteres; 0pt lo desactiva.
# MD_CODE_EXTRA_WIDTH=0pt    anchura extra hacia el margen derecho (solo bloques).
# MD_CODE_WRAP_MARK=↳         0 o vacío oculta la marca visual de continuación.
# MD_COLOR_EMOJI=0|1         OpenMoji Black (0) o COLRv0 (1, por defecto); código siempre negro.
# MD_QPDF=0|1                postprocesado estructural (1 por defecto).
# QPDF=qpdf                  ejecutable alternativo de QPDF.

set -euo pipefail
export LANG="${LANG:-C.UTF-8}"
export LC_ALL="${LC_ALL:-C.UTF-8}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/bash/pipeline.sh"

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    MD_PLATFORM=windows
    : "${MD_TMP_ROOT:=/c/TMP}"
    : "${MD_USER_FONTS_PATH:=$(cygpath -m "${LOCALAPPDATA:-$HOME/AppData/Local}")/Microsoft/Windows/Fonts/}"
    DEFAULT_CSS=C:/Trabajo/md2pdf-chromium.css
    ;;
  *)
    MD_PLATFORM=linux
    : "${MD_TMP_ROOT:=${TMPDIR:-/tmp}}"
    : "${MD_USER_FONTS_PATH:=${XDG_DATA_HOME:-$HOME/.local/share}/md2pdf/fonts/}"
    DEFAULT_CSS="${XDG_DATA_HOME:-$HOME/.local/share}/md2pdf/md2pdf-chromium.css"
    ;;
esac
MD_USER_FONTS_PATH="${MD_USER_FONTS_PATH%/}/"

DEBUG="${DEBUG:-1}"
VERBOSE="${VERBOSE:-0}"
SPINNER="${SPINNER:-1}"
PANDOC="${PANDOC:-pandoc}"
CHROMIUM="${CHROMIUM:-chromium}"
QPDF="${QPDF:-qpdf}"
MD_QPDF="${MD_QPDF:-1}"
MD_COLOR_EMOJI="${MD_COLOR_EMOJI:-1}"
MD_CODE_LINENUMBERS="${MD_CODE_LINENUMBERS:-0}"
[[ "$MD_CODE_LINENUMBERS" == 0 || "$MD_CODE_LINENUMBERS" == 1 ]] || { echo "MD_CODE_LINENUMBERS debe ser 0 o 1" >&2; exit 1; }

fail() { echo "❌ $*" >&2; exit 1; }
need_cmd() { command -v "$1" >/dev/null 2>&1 || fail "No encuentro el comando requerido: $1"; }
usage() { echo "Uso: $(basename "$0") fichero.md [salida.pdf]"; }

# Título del documento, igual que v5: title del YAML; si no hay, primer encabezado
# de nivel 1 (fuera de bloques de código) y, si no, el nombre del fichero.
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
  ' "$key" "$INPUT_ABS"
}

derive_title() {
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
  ' "$INPUT_ABS" "$BASE"
}

INPUT="${1:-}"
[[ -n "$INPUT" ]] || { usage; exit 1; }
[[ -f "$INPUT" ]] || fail "No existe el fichero: $INPUT"

need_cmd "$PANDOC"
need_cmd perl
need_cmd "$CHROMIUM"
[[ "$MD_COLOR_EMOJI" == 0 || "$MD_COLOR_EMOJI" == 1 ]] || fail "MD_COLOR_EMOJI debe ser 0 o 1"
[[ "$MD_QPDF" == 0 || "$MD_QPDF" == 1 ]] || fail "MD_QPDF debe ser 0 o 1"
if [[ "$MD_QPDF" == 1 ]]; then
  need_cmd "$QPDF"
fi

INPUT_ABS="$(cd "$(dirname "$INPUT")" && pwd)/$(basename "$INPUT")"
OUT_DIR="$(dirname "$INPUT_ABS")"
BASE="$(basename "$INPUT_ABS")"
BASE="${BASE%.*}"
BASE_SAFE="$(printf '%s' "$BASE" | tr -c '[:alnum:]_.-' '_')"
TS="$(date +%Y%m%d_%H%M%S)"

mkdir -p "$MD_TMP_ROOT"
TMPDIR="$(mktemp -d "${MD_TMP_ROOT%/}/md2pdf-${TS}-${BASE_SAFE}-$$-XXXXXXXX")"
mkdir -p "$TMPDIR/fonts"
TMPDIR="$(cd "$TMPDIR" && pwd)"
LOG_FILE="$TMPDIR/pipeline.log"
HTML="$TMPDIR/${BASE}.html"
GENERATED_PDF="$TMPDIR/${BASE}.pdf"
POSTPROCESSED_PDF="$TMPDIR/${BASE}.qpdf.pdf"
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
: > "$LOG_FILE"

cleanup() {
  local rc=$?
  if [[ "$DEBUG" -eq 0 && "$rc" -eq 0 ]]; then
    rm -rf "$TMPDIR"
  else
    echo
    echo "⚪ DEBUG=$DEBUG"
    echo "Temporales conservados en: $TMPDIR"
    echo "Log completo: $LOG_FILE"
  fi
}
trap cleanup EXIT

RESOURCE_DIR="$SCRIPT_DIR"
MD_CHROMIUM_CSS_SOURCE="${MD_CHROMIUM_CSS_SOURCE:-$DEFAULT_CSS}"
LUA_DIR="${MD2PDF_LUA_DIR:-$RESOURCE_DIR/lua}"
DEFAULT_HIGHLIGHT=monochrome
CSS_DIR="$(dirname "$MD_CHROMIUM_CSS_SOURCE")"
if [[ -f "$CSS_DIR/md2pdf-monochrome.theme" ]]; then
  DEFAULT_HIGHLIGHT="$CSS_DIR/md2pdf-monochrome.theme"
elif [[ -f "$RESOURCE_DIR/md2pdf-monochrome.theme" ]]; then
  DEFAULT_HIGHLIGHT="$RESOURCE_DIR/md2pdf-monochrome.theme"
fi
export MD_CHROMIUM_HIGHLIGHT="${MD_CHROMIUM_HIGHLIGHT:-$DEFAULT_HIGHLIGHT}"
[[ -f "$MD_CHROMIUM_CSS_SOURCE" ]] || fail "No encuentro el CSS: $MD_CHROMIUM_CSS_SOURCE"
[[ -f "$LUA_DIR/chromium-code.lua" && -f "$LUA_DIR/ansi-art.lua" ]] || fail "No encuentro chromium-code.lua o ansi-art.lua en $LUA_DIR"

# Chromium en Linux resuelve las fuentes con fontconfig. Se le da una configuración
# que solo ve las fuentes copiadas arriba: lo que no cubran sale como glifo vacío
# en vez de resolverse en silencio con una fuente del sistema (p. ej. emojis de
# Noto). MD_ISOLATE_FONTS=0 lo desactiva. En Windows no aplica (DirectWrite).
MD_ISOLATE_FONTS="${MD_ISOLATE_FONTS:-1}"
FONTCONFIG_ISOLATED=""
if [[ "$MD_PLATFORM" == "linux" && "$MD_ISOLATE_FONTS" == "1" ]]; then
  mkdir -p "$TMPDIR/fontcache"
  cat > "$TMPDIR/fonts.conf" <<EOF_FONTCONF
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<fontconfig>
  <dir>$TMPDIR/fonts</dir>
  <cachedir>$TMPDIR/fontcache</cachedir>
  <!-- COLRv0 sólo se carga por @font-face, no como fallback global de código. -->
  <selectfont><rejectfont><pattern><patelt name="color"><bool>true</bool></patelt></pattern></rejectfont></selectfont>
</fontconfig>
EOF_FONTCONF
  FONTCONFIG_ISOLATED="$TMPDIR/fonts.conf"
fi
# La cara de texto usa COLRv0 por defecto; la de código siempre usa Black.
# En blanco y negro sólo se cambia la referencia COLRv0 en el CSS temporal.
if [[ "$MD_COLOR_EMOJI" == 1 ]]; then
  grep -Fq 'url("fonts/OpenMoji-color-glyf_colr_0.ttf")' "$MD_CHROMIUM_CSS_SOURCE" &&
    grep -Fq 'url("fonts/OpenMoji-black-glyf.ttf")' "$MD_CHROMIUM_CSS_SOURCE" ||
    fail "MD_COLOR_EMOJI=1 requiere el CSS actualizado con las dos caras OpenMoji: $MD_CHROMIUM_CSS_SOURCE"
  cp "$MD_CHROMIUM_CSS_SOURCE" "$CHROMIUM_CSS"
else
  sed 's|url("fonts/OpenMoji-color-glyf_colr_0\.ttf")|url("fonts/OpenMoji-black-glyf.ttf")|g' \
    "$MD_CHROMIUM_CSS_SOURCE" > "$CHROMIUM_CSS"
fi

# El CSS efectivo declara los ficheros: color + negro o sólo negro,
# sin duplicar la lista de recursos.
mapfile -t FONT_FILES < <(sed -nE 's/.*url\("fonts\/([^"]+)"\).*/\1/p' "$CHROMIUM_CSS" | sort -u)
((${#FONT_FILES[@]} > 0)) || fail "El CSS no declara fuentes locales: $MD_CHROMIUM_CSS_SOURCE"

# Los parámetros sólo sobreescriben la copia temporal del CSS.
# No cambian el Markdown ni el fichero CSS de origen.
if [[ "$MD_CODE_LINENUMBERS" == 1 ]]; then
  printf '\n:root { --code-wrap-mark-display: block; --code-number-content: counter(md-source-line); --code-number-gutter: 19pt; --code-rule-width: 0.35pt; --code-rule-gap: 7pt; }\n' >> "$CHROMIUM_CSS"
fi
if [[ "${MD_CODE_WRAP_MARK-↳}" == 0 || -z "${MD_CODE_WRAP_MARK-↳}" ]]; then
  printf '\n:root { --code-wrap-mark-content: none; }\n' >> "$CHROMIUM_CSS"
fi
for setting in MD_CODE_FONT_SIZE:code-size MD_CODE_LINE_HEIGHT:code-leading MD_CODE_INDENT:code-indent MD_CODE_EXTRA_WIDTH:code-extra-width; do
  name="${setting%%:*}"; property="${setting#*:}"; value="${!name:-}"
  if [[ -n "$value" ]]; then
    [[ "$value" =~ ^[0-9]+([.][0-9]+)?(pt|px|mm|cm|em|rem)$ ]] || fail "Longitud CSS no válida: $name=$value"
    printf '\n:root { --%s: %s; }\n' "$property" "$value" >> "$CHROMIUM_CSS"
  fi
done
if [[ -n "${MD_CODE_TRACKING:-}" ]]; then
  [[ "$MD_CODE_TRACKING" =~ ^-?[0-9]+([.][0-9]+)?(pt|px|mm|cm|em|rem)$ ]] || fail "Longitud CSS no válida: MD_CODE_TRACKING=$MD_CODE_TRACKING"
  printf '\n:root { --code-tracking: %s; }\n' "$MD_CODE_TRACKING" >> "$CHROMIUM_CSS"
fi
if [[ -n "${MD_CODE_WRAP_INDENT:-}" ]]; then
  [[ "$MD_CODE_WRAP_INDENT" =~ ^[0-9]+$ ]] || fail "MD_CODE_WRAP_INDENT debe ser un entero no negativo"
  printf '\n:root { --code-wrap-indent: %sch; }\n' "$MD_CODE_WRAP_INDENT" >> "$CHROMIUM_CSS"
fi

# La presentación editorial de tablas puede ajustarse desde el CSS o
# mediante las mismas variables dimensionales/colores que usa v5.
for setting in MD_TABLE_RADIUS:table-radius MD_TABLE_BORDER_WIDTH:table-border-width MD_TABLE_RULE_WIDTH:table-rule-width MD_TABLE_PADDING_X:table-pad-x MD_TABLE_BODY_SIZE:table-body-size MD_TABLE_HEADER_SIZE:table-header-size MD_TABLE_LINE_HEIGHT:table-leading; do
  name="${setting%%:*}"; property="${setting#*:}"; value="${!name:-}"
  if [[ -n "$value" ]]; then
    [[ "$value" =~ ^[0-9]+([.][0-9]+)?(pt|px|mm|cm|em|rem)$ ]] || fail "Longitud CSS no válida: $name=$value"
    printf '\n:root { --%s: %s; }\n' "$property" "$value" >> "$CHROMIUM_CSS"
  fi
done
for setting in MD_TABLE_MIN_FRACTION:table-min-width MD_TABLE_MAX_FRACTION:table-max-width; do
  name="${setting%%:*}"; property="${setting#*:}"; value="${!name:-}"
  if [[ -n "$value" ]]; then
    css_value=$(LC_ALL=C awk -v v="$value" 'BEGIN { if(v !~ /^([0-9]+([.][0-9]+)?|[.][0-9]+)$/ || v<=0 || v>1) exit 1; printf "%.6g%%", v*100 }') || fail "Fracción CSS no válida: $name=$value"
    printf '\n:root { --%s: %s; }\n' "$property" "$css_value" >> "$CHROMIUM_CSS"
  fi
done
for setting in MD_TABLE_BORDER_COLOR:table-border-color MD_TABLE_RULE_COLOR:table-rule-color MD_TABLE_HEADER_FILL:table-header-fill MD_TABLE_ODD_FILL:table-odd-fill MD_TABLE_EVEN_FILL:table-even-fill; do
  name="${setting%%:*}"; property="${setting#*:}"; value="${!name:-}"
  if [[ -n "$value" ]]; then
    css_value=$(LC_ALL=C awk -v v="$value" -v fill="$property" '
      BEGIN {
        if(v=="none" || v=="transparent") { print "transparent"; exit }
        gsub(/^ +| +$/, "",v); n=split(v,a,/ +/); if(n!=1 && n!=3) exit 1
        for(i=1;i<=n;i++) if(a[i] !~ /^([0-9]+([.][0-9]+)?|[.][0-9]+)$/ || a[i]<0 || a[i]>1) exit 1
        if(n==1) a[2]=a[3]=a[1]
        if(fill ~ /-fill$/ && a[1]==1 && a[2]==1 && a[3]==1) { print "transparent"; exit }
        printf "rgb(%.6g%%, %.6g%%, %.6g%%)",a[1]*100,a[2]*100,a[3]*100
      }') || fail "Color CSS no válido: $name=$value"
    printf '\n:root { --%s: %s; }\n' "$property" "$css_value" >> "$CHROMIUM_CSS"
  fi
done


markdown_to_HTML5() {
  local title_args=() highlight_args=()
  # La opción antigua permanece compatible con Pandoc 3.1 y 3.15.
  if [[ "$MD_CHROMIUM_HIGHLIGHT" == none ]]; then
    # El filtro antepone default: sin tokens de estilo, pero con filas HTML.
    highlight_args=(--highlight-style=pygments)
  else
    highlight_args=(--highlight-style="$MD_CHROMIUM_HIGHLIGHT")
  fi
  # Con title en el YAML, pandoc lo usa para <title> (metadato Title del PDF).
  # Sin él se deriva uno; pagetitle no imprime bloque de título.
  if [[ -z "$(yaml_scalar title)" ]]; then
    title_args=(--metadata "pagetitle=$(derive_title)")
  fi
  "$PANDOC" \
  --from='markdown+definition_lists+fenced_code_blocks+backtick_code_blocks+smart' \
  --to=html5 --standalone --mathml \
  --lua-filter="$LUA_DIR/chromium-code.lua" \
  --css="$CHROMIUM_CSS" \
  "${highlight_args[@]}" \
  ${title_args[@]+"${title_args[@]}"} \
  --output="$HTML" "$INPUT_ABS"
}

HTML5_to_PDF() {
  # Ruta absoluta con barras normales (cygpath -m en Windows) y URL file://
  local html_path url
  if [[ "$MD_PLATFORM" == "windows" ]]; then
    html_path="$(cygpath -m "$HTML")"; url="file:///${html_path// /%20}"
  else
    html_path="$(cd "$(dirname "$HTML")" && pwd)/$(basename "$HTML")"; url="file://${html_path// /%20}"
  fi
  local pdf_path="$GENERATED_PDF"
  [[ "$MD_PLATFORM" == "windows" ]] && pdf_path="$(cygpath -m "$GENERATED_PDF")"
  local args=(
    --headless --no-sandbox --disable-gpu --disable-dev-shm-usage
    --disable-background-networking --disable-extensions --no-first-run
    --no-pdf-header-footer "--print-to-pdf=$pdf_path" "$url"
  )
  if [[ -n "$FONTCONFIG_ISOLATED" ]]; then
    FONTCONFIG_FILE="$FONTCONFIG_ISOLATED" "$CHROMIUM" "${args[@]}" || return $?
  else
    "$CHROMIUM" "${args[@]}" || return $?
  fi
  [[ -s "$GENERATED_PDF" ]] || fail "Chromium no ha generado un PDF válido: $GENERATED_PDF"
}

# Diagnóstico de las fuentes declaradas por el CSS y preparación de los recursos.
# No consulta las fuentes globales: Chromium usa estos ficheros concretos.
font_diagnostics() {
  local file
  local missing=()
  echo "===== MD-FONT-DIAG CONFIG ====="
  echo "MD_USER_FONTS_PATH=$MD_USER_FONTS_PATH"
  echo "MD_ISOLATE_FONTS=$MD_ISOLATE_FONTS"
  echo "Fontconfig=${FONTCONFIG_ISOLATED:-<sistema>}"
  for file in "${FONT_FILES[@]}"; do
    if [[ -f "$MD_USER_FONTS_PATH$file" ]]; then
      echo "FILE=present $MD_USER_FONTS_PATH$file"
      cp "$MD_USER_FONTS_PATH$file" "$TMPDIR/fonts/$file" || return $?
    else
      echo "FILE=missing $MD_USER_FONTS_PATH$file"
      missing+=("$MD_USER_FONTS_PATH$file")
    fi
  done
  if ((${#missing[@]})); then
    printf '❌ Faltan fuentes requeridas por el CSS:\n' >&2
    printf '   %s\n' "${missing[@]}" >&2
    return 1
  fi
  echo "===== MD-FONT-DIAG TOOLS ====="
  command -v "$PANDOC" || true
  command -v "$CHROMIUM" || true
  command -v "$QPDF" || true
  command -v pdffonts || true
}

# Chromium no avisa si ninguna fuente tiene un símbolo: pinta un recuadro. Se
# compara el texto del HTML con los caracteres que cubren las fuentes copiadas.
check_missing_glyphs() {
  if ! command -v fc-scan >/dev/null 2>&1; then
    echo "fc-scan no está instalado; comprobación de símbolos omitida."
    return 0
  fi
  fc-scan --format '%{charset}\n' "$TMPDIR"/fonts/* > "$TMPDIR/glifos-disponibles.txt"
  COVERAGE="$TMPDIR/glifos-disponibles.txt" perl -CSD -0777 -ne '
    open my $f, "<", $ENV{COVERAGE} or die "No se puede leer $ENV{COVERAGE}: $!\n";
    my %has;
    for (split " ", <$f>) {
      my ($from, $to) = split /-/;
      $has{$_} = 1 for hex($from) .. hex($to // $from);
    }
    s/<(head|style|script|annotation)\b.*?<\/\1>//sg; s/<!--.*?-->//sg; s/<[^>]*>//g;
    s/&#x([0-9a-f]+);/chr hex $1/gie; s/&#(\d+);/chr $1/ge;
    for (split //) {
      next if $has{ord $_} || $seen{$_}++ || /[\s\p{Cc}\p{Default_Ignorable_Code_Point}]/;
      printf "%04X\n", ord $_;
    }
  ' "$HTML" > "$TMPDIR/glifos-ausentes.txt"
  [[ ! -s "$TMPDIR/glifos-ausentes.txt" ]] || return 1
  echo "Todos los símbolos del documento tienen dibujo."
}

check_missing_glyphs_failure() {
  report_missing_glyphs "$TMPDIR/glifos-ausentes.txt" "$INPUT_ABS" || return 1
  echo "❌ PDF no publicado; queda en los temporales: $GENERATED_PDF"
}

# Comprueba que todas las fuentes del PDF son de las copiadas en $TMPDIR/fonts y
# están incrustadas. Si Chromium tira de una fuente del sistema para un glifo que
# no cubren las nuestras, el PDF no se publica. Sin pdffonts o fc-scan se omite.
check_pdf_fonts() {
  if ! command -v pdffonts >/dev/null 2>&1 || ! command -v fc-scan >/dev/null 2>&1; then
    echo "pdffonts o fc-scan no están instalados; comprobación de fuentes omitida."
    return 0
  fi
  local allowed="$TMPDIR/fonts-allowed.txt" bad="$TMPDIR/fonts-unexpected.txt"
  fc-scan --format '%{postscriptname}\n' "$TMPDIR"/fonts/* | sort -u > "$allowed"
  pdffonts "$GENERATED_PDF" | awk -v allowed="$allowed" '
    BEGIN { while ((getline l < allowed) > 0) ok[l] = 1 }
    NR > 2 {
      name = $1; sub(/^[A-Z]+\+/, "", name)
      if ($(NF-4) == "no" || !(name in ok)) print name (($(NF-4) == "no") ? " (no incrustada)" : "")
    }' | sort -u > "$bad"
  if [[ -s "$bad" ]]; then
    echo "Fuentes en el PDF que no son las del proyecto:"
    cat "$bad"
    return 1
  fi
  echo "Todas las fuentes del PDF son las del proyecto y están incrustadas."
}

check_pdf_fonts_failure() {
  local bad="$TMPDIR/fonts-unexpected.txt"
  [[ -s "$bad" ]] || return 1
  echo "⚠️ El PDF usa fuentes que no son las del proyecto (o no están incrustadas):"
  sed 's/^/   /' "$bad"
  echo "   Suele ser un símbolo que las fuentes del proyecto no cubren y que Chromium resuelve con otra."
  echo "❌ PDF no publicado; queda en los temporales: $GENERATED_PDF"
}

postprocess_pdf() {
  if [[ "$MD_QPDF" == 0 ]]; then
    echo "QPDF desactivado (MD_QPDF=0)"
    return 0
  fi
  # Compacta los objetos sin regenerar las páginas ni remuestrear imágenes.
  # El PDF de Chromium se conserva en DEBUG=1 para poder comparar.
  "$QPDF" --object-streams=generate "$GENERATED_PDF" "$POSTPROCESSED_PDF" || return $?
  [[ -s "$POSTPROCESSED_PDF" ]] || fail "QPDF no ha generado un PDF: $POSTPROCESSED_PDF"
  echo "Bytes antes: $(wc -c < "$GENERATED_PDF")"
  echo "Bytes después: $(wc -c < "$POSTPROCESSED_PDF")"
}

publish_pdf() {
  local pdf="$GENERATED_PDF"
  if [[ "$MD_QPDF" == 1 ]]; then
    pdf="$POSTPROCESSED_PDF"
  fi
  [[ -s "$pdf" ]] || fail "No se generó el PDF esperado: $pdf"
  mv -f "$pdf" "$OUT_PDF"
}

embedded_font_diagnostics() {
  echo "===== MD-FONT-DIAG EMBEDDED ====="
  if command -v pdffonts >/dev/null 2>&1; then
    pdffonts "$OUT_PDF" || echo "Aviso: no se pudo inspeccionar el PDF con pdffonts"
  else
    echo "pdffonts no está instalado; inspección de fuentes omitida."
  fi
}

# --- Pipeline ---
pipeline_start

# Configuración general al log.
{
  echo "===== CONFIG ====="
  echo "Platform=$MD_PLATFORM"
  echo "Input=$INPUT_ABS"
  echo "Output=$OUT_PDF"
  echo "CSS=$CHROMIUM_CSS"
  echo "Resaltado=$MD_CHROMIUM_HIGHLIGHT"
  echo "Numeración de código=$MD_CODE_LINENUMBERS"
  echo "Font directory=$TMPDIR/fonts"
  echo "MD_QPDF=$MD_QPDF"
  echo "MD_COLOR_EMOJI=$MD_COLOR_EMOJI"
} >> "$LOG_FILE"

echo "Generando PDF: $OUT_PDF"

run_step "Diagnostico de fuentes" font_diagnostics
run_step "Markdown → HTML5" markdown_to_HTML5
run_step "HTML5 → PDF" HTML5_to_PDF
run_step "Comprobando símbolos sin dibujo" check_missing_glyphs
run_step "Comprobando fuentes del PDF" check_pdf_fonts
stop_on_math_failures "PDF" "$GENERATED_PDF"
run_step "PostProcesado (qpdf)" postprocess_pdf
run_step "Publicando PDF final" publish_pdf
run_step "Inspeccionando fuentes incrustadas" embedded_font_diagnostics
echo "🕑 Tiempo total: $((SECONDS-PIPELINE_START_SECONDS))s"
echo "🆗 PDF generado: $OUT_PDF"
