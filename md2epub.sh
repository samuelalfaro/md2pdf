#!/usr/bin/env bash
# md2epub — Markdown -> HTML5 -> EPUB 3 reajustable.
# Usa el CSS común de Chromium y permite subconjuntar fuentes al final.
# Uso: ./md2epub.sh fichero.md [salida.epub]
set -euo pipefail
export LANG="${LANG:-C.UTF-8}" LC_ALL="${LC_ALL:-C.UTF-8}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PANDOC="${PANDOC:-pandoc}"
DEBUG="${DEBUG:-1}"
VERBOSE="${VERBOSE:-0}"
SPINNER="${SPINNER:-1}"
MD_COLOR_EMOJI="${MD_COLOR_EMOJI:-0}"  # Black por compatibilidad con los lectores EPUB.
MD_EPUB_LANG="${MD_EPUB_LANG:-es-ES}"
MD_EPUB_SPLIT_LEVEL="${MD_EPUB_SPLIT_LEVEL:-1}"
MD_EPUB_TOC_DEPTH="${MD_EPUB_TOC_DEPTH:-3}"
MD_EPUB_TITLE_PAGE="${MD_EPUB_TITLE_PAGE:-0}"
MD_EPUBCHECK="${MD_EPUBCHECK:-0}"
MD_EPUB_SUBSET="${MD_EPUB_SUBSET:-0}"
PYTHON="${PYTHON:-python3}"
EPUBCHECK="${EPUBCHECK:-epubcheck}"
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    : "${MD_TMP_ROOT:=/c/TMP}"
    : "${MD_USER_FONTS_PATH:=$(cygpath -m "${LOCALAPPDATA:-$HOME/AppData/Local}")/Microsoft/Windows/Fonts/}"
    DEFAULT_CSS=C:/Trabajo/md2pdf-chromium.css ;;
  *)
    : "${MD_TMP_ROOT:=${TMPDIR:-/tmp}}"
    : "${MD_USER_FONTS_PATH:=${XDG_DATA_HOME:-$HOME/.local/share}/md2pdf/fonts/}"
    DEFAULT_CSS="${XDG_DATA_HOME:-$HOME/.local/share}/md2pdf/md2pdf-chromium.css" ;;
esac
[[ -f "$SCRIPT_DIR/md2pdf-chromium.css" ]] && DEFAULT_CSS="$SCRIPT_DIR/md2pdf-chromium.css"
MD_CHROMIUM_CSS_SOURCE="${MD_CHROMIUM_CSS_SOURCE:-$DEFAULT_CSS}"
MD_EPUB_CSS_SOURCE="${MD_EPUB_CSS_SOURCE:-$SCRIPT_DIR/md2epub.css}"
LUA_DIR="${MD2PDF_LUA_DIR:-$SCRIPT_DIR/lua}"
DEFAULT_LICENSES="$SCRIPT_DIR/fonts/licenses"
if [[ ! -d "$DEFAULT_LICENSES" ]]; then
  DEFAULT_LICENSES="${MD_USER_FONTS_PATH%/}/../licenses"
fi
MD_FONT_LICENSES_PATH="${MD_FONT_LICENSES_PATH:-$DEFAULT_LICENSES}"
fail() { echo "❌ $*" >&2; exit 1; }
need_cmd() { command -v "$1" >/dev/null 2>&1 || fail "No encuentro el comando: $1"; }
[[ $# -ge 1 && $# -le 2 ]] || fail "Uso: $0 fichero.md [salida.epub]"
[[ -f "$1" ]] || fail "No existe el fichero: $1"
for cmd in "$PANDOC" perl unzip zip cmp; do need_cmd "$cmd"; done
for var in DEBUG VERBOSE SPINNER MD_COLOR_EMOJI MD_EPUB_TITLE_PAGE MD_EPUBCHECK MD_EPUB_SUBSET; do
  [[ "${!var}" =~ ^[01]$ ]] || fail "$var debe ser 0 o 1"
done
for var in MD_EPUB_SPLIT_LEVEL MD_EPUB_TOC_DEPTH; do
  [[ "${!var}" =~ ^[1-6]$ ]] || fail "$var debe estar entre 1 y 6"
done
[[ "$MD_EPUBCHECK" == 0 ]] || need_cmd "$EPUBCHECK"
# Solo los pasos opcionales figuran aquí; los demás se ejecutan siempre.
declare -A STEP_ENABLED=(
  [subset_fonts]=0
)
SUBSET_SKIP_REASON=""
if [[ "$MD_EPUB_SUBSET" == 1 ]]; then
  if ! command -v "$PYTHON" >/dev/null 2>&1; then
    SUBSET_SKIP_REASON="No encuentro el intérprete Python: $PYTHON"
  elif ! "$PYTHON" -c 'import fontTools.subset' >/dev/null 2>&1; then
    SUBSET_SKIP_REASON="No está disponible fontTools (python3-fonttools)"
  else
    [[ -f "$SCRIPT_DIR/md2epub-subset.py" ]] || fail "No encuentro md2epub-subset.py"
    STEP_ENABLED[subset_fonts]=1
  fi
  if [[ -n "$SUBSET_SKIP_REASON" ]]; then
    printf '⚠️ Subconjuntado omitido: %s. Se conservan las fuentes completas.\n' "$SUBSET_SKIP_REASON" >&2
  fi
fi
[[ -f "$MD_CHROMIUM_CSS_SOURCE" ]] || fail "No encuentro el CSS común: $MD_CHROMIUM_CSS_SOURCE"
[[ -f "$MD_EPUB_CSS_SOURCE" ]] || fail "No encuentro el CSS EPUB: $MD_EPUB_CSS_SOURCE"
[[ -f "$LUA_DIR/epub.lua" ]] || fail "No encuentro $LUA_DIR/epub.lua"
[[ -d "$MD_FONT_LICENSES_PATH" ]] || fail "No encuentro las licencias: $MD_FONT_LICENSES_PATH"

INPUT_ABS="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
INPUT_DIR="$(dirname "$INPUT_ABS")"
BASE="$(basename "$INPUT_ABS")"; BASE="${BASE%.*}"
OUT="${2:-$INPUT_DIR/$BASE.epub}"
case "$OUT" in *.epub|*.EPUB) ;; *) OUT="$OUT.epub" ;; esac
mkdir -p "$(dirname "$OUT")"
OUT="$(cd "$(dirname "$OUT")" && pwd)/$(basename "$OUT")"
mkdir -p "$MD_TMP_ROOT"
WORK="$(mktemp -d "${MD_TMP_ROOT%/}/md2epub-XXXXXXXX")"
mkdir -p "$WORK/fonts"
LOG="$WORK/pipeline.log"
HTML="$WORK/$BASE.html"
CSS="$WORK/md2pdf-chromium.css"
READ_CSS="$WORK/md2epub.css"
RESULT="$WORK/output.epub"
: > "$LOG"
if [[ -n "$SUBSET_SKIP_REASON" ]]; then
  printf 'Subconjuntado omitido: %s. Se conservan las fuentes completas.\n' "$SUBSET_SKIP_REASON" >> "$LOG"
fi
cleanup() {
  local rc=$?
  if [[ "$DEBUG" == 0 && "$rc" == 0 ]]; then rm -rf -- "$WORK"
  else printf '\n⚪ DEBUG=%s\nTemporales conservados en: %s\nLog completo: %s\n' "$DEBUG" "$WORK" "$LOG"; fi
}
trap cleanup EXIT
# El mismo patrón de progreso de los motores PDF. Las funciones deben
# comunicarse a través de los temporales: se ejecutan en un subproceso.
run_step() {
  local label="$1"; shift
  [[ "${STEP_ENABLED[$1]:-1}" == 1 ]] || return 0
  local start=$SECONDS elapsed status pid i spinner_char
  local spinner='◐◒◑◓' spinner_len=4
  {
    echo
    echo "===== $label ====="
    date '+Inicio: %Y-%m-%d %H:%M:%S'
  } >> "$LOG"
  start=$SECONDS
  if [[ "$VERBOSE" -eq 1 ]]; then
    echo "▷ $label"
    set +e
    "$@" 2>&1 | tee -a "$LOG"
    status=${PIPESTATUS[0]}
    set -e
  else
    "$@" >> "$LOG" 2>&1 &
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
    if wait "$pid"; then status=0; else status=$?; fi
    [[ "$SPINNER" -ne 1 || ! -t 1 ]] || printf '\r'
  fi
  elapsed=$((SECONDS-start))
  if [[ "$status" -ne 0 ]]; then
    echo "❌ $label falló en ${elapsed}s. Código: $status" >&2
    echo "Log: $LOG" >&2
    tail -n 100 "$LOG" >&2 || true
    return "$status"
  fi
  echo "✅ $label en ${elapsed}s"
}

DEFAULT_HIGHLIGHT=monochrome
CSS_DIR="$(dirname "$MD_CHROMIUM_CSS_SOURCE")"
if [[ -f "$CSS_DIR/md2pdf-monochrome.theme" ]]; then DEFAULT_HIGHLIGHT="$CSS_DIR/md2pdf-monochrome.theme"
elif [[ -f "$SCRIPT_DIR/md2pdf-monochrome.theme" ]]; then DEFAULT_HIGHLIGHT="$SCRIPT_DIR/md2pdf-monochrome.theme"; fi
MD_CHROMIUM_HIGHLIGHT="${MD_CHROMIUM_HIGHLIGHT:-$DEFAULT_HIGHLIGHT}"
export MD_CHROMIUM_HIGHLIGHT MD_COLOR_EMOJI MD_EPUB_LANG
export MD_EPUB_SOURCE_MD="$INPUT_ABS" MD_EPUB_FALLBACK_TITLE="$BASE"
FORMAT='markdown+definition_lists+fenced_code_blocks+backtick_code_blocks+smart'
prepare_fonts_css() {
  # El CSS fuente no cambia: solo se sustituye la cara emoji si se desea,
  # y se reescriben las rutas relativas para el directorio styles del EPUB.
  if [[ "$MD_COLOR_EMOJI" == 1 ]]; then cp "$MD_CHROMIUM_CSS_SOURCE" "$WORK/shared.css" || return
  else sed 's|url("fonts/OpenMoji-color-glyf_colr_0\.ttf")|url("fonts/OpenMoji-black-glyf.ttf")|g' "$MD_CHROMIUM_CSS_SOURCE" > "$WORK/shared.css" || return; fi
  local font
  local -a fonts
  mapfile -t fonts < <(sed -nE 's/.*url\("fonts\/([^"]+)"\).*/\1/p' "$WORK/shared.css" | sort -u)
  (("${#fonts[@]}" > 0)) || { echo "El CSS no declara fuentes locales"; return 1; }
  for font in "${fonts[@]}"; do
    # El directorio fonts/ del CSS contiene nombres de archivo, no rutas
    # que puedan salir de la carpeta de fuentes indicada.
    [[ "$font" != */* && "$font" != *\\* && "$font" != . && "$font" != .. ]] || { echo "Nombre de fuente no válido: $font"; return 1; }
    [[ -f "${MD_USER_FONTS_PATH%/}/$font" ]] || { echo "Falta la fuente $font en $MD_USER_FONTS_PATH"; return 1; }
    cp "${MD_USER_FONTS_PATH%/}/$font" "$WORK/fonts/$font" || return
    printf 'Fuente completa: %s\n' "$font"
  done
  # HTML5 usa fonts/ como Chromium; EPUB almacena CSS en styles/ y fuentes
  # en fonts/. El bloque @page de imprenta (con posible regla anidada) sobra.
  cp "$WORK/shared.css" "$CSS" || return
  perl -0777 -pe 's/\@page[^{]*\{(?:[^{}]|\{[^{}]*\})*\}//gs; s|url\("fonts/|url("../fonts/|g' "$WORK/shared.css" > "$READ_CSS" || return
  printf '\n/* Adaptación EPUB reajustable */\n' >> "$READ_CSS"
  cat "$MD_EPUB_CSS_SOURCE" >> "$READ_CSS"
}
make_html() {
  local -a highlight filters
  highlight=(--highlight-style="$MD_CHROMIUM_HIGHLIGHT")
  if [[ "$MD_CHROMIUM_HIGHLIGHT" == none ]]; then highlight=(--no-highlight); fi
  filters=()
  # Cuando está disponible el filtro de Chromium, reutilizar la misma etapa.
  if [[ -f "$LUA_DIR/chromium-code.lua" ]]; then
    filters=(--lua-filter="$LUA_DIR/chromium-code.lua")
    [[ "$MD_CHROMIUM_HIGHLIGHT" != none ]] || highlight=(--highlight-style=pygments)
  fi
  "$PANDOC" --from="$FORMAT" --to=html5 --standalone --css="$CSS" \
    "${highlight[@]}" "${filters[@]}" --output="$HTML" "$INPUT_ABS"
}
make_epub() {
  local -a highlight=(--highlight-style="$MD_CHROMIUM_HIGHLIGHT") font_args=()
  local font
  for font in "$WORK"/fonts/*; do
    [[ -f "$font" ]] || { echo "No hay fuentes preparadas"; return 1; }
    font_args+=(--epub-embed-font="$font")
  done
  if [[ "$MD_CHROMIUM_HIGHLIGHT" == none ]]; then highlight=(--no-highlight); fi
  local title_page=false
  [[ "$MD_EPUB_TITLE_PAGE" == 0 ]] || title_page=true
  # Mantener enlaces y recursos relativos al Markdown. El lector HTML de
  # Pandoc importa los bloques; el filtro conserva metadatos y evita IDs dobles.
  local resource_path="$INPUT_DIR:$WORK:$PWD"
  case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) resource_path="$INPUT_DIR;$WORK;$PWD";; esac
  "$PANDOC" --from=html --to=epub3 --standalone --toc --toc-depth="$MD_EPUB_TOC_DEPTH" \
    --split-level="$MD_EPUB_SPLIT_LEVEL" --epub-title-page="$title_page" \
    --lua-filter="$LUA_DIR/epub.lua" --css="$READ_CSS" "${highlight[@]}" \
    "${font_args[@]}" --resource-path="$resource_path" --output="$RESULT" "$HTML"
}
subset_fonts() {
  "$PYTHON" "$SCRIPT_DIR/md2epub-subset.py" "$RESULT"
}
# Licencias como recursos de metadatos: no son capítulos del libro.
xml_escape() { perl -pe 's/\r//g; s/&/&amp;/g; s/</&lt;/g; s/>/&gt;/g'; }
include_font_licenses() {
  local pack="$WORK/licenses-pack" opf manifest metadata credits nav ncx
  local font name license family url state entry index=0
  local -a order=() files=()
  local -A documents=() families=() sources=() counts=() reduced=()
  mkdir -p "$pack/EPUB/licenses"
  opf="$pack/EPUB/content.opf"
  nav="$pack/EPUB/nav.xhtml"
  ncx="$pack/EPUB/toc.ncx"
  manifest="$pack/manifest.xml"
  metadata="$pack/metadata.xml"
  credits="$pack/EPUB/licenses/credits.xhtml"
  unzip -p "$RESULT" EPUB/content.opf > "$opf" || return
  unzip -p "$RESULT" EPUB/nav.xhtml > "$nav" || return
  unzip -p "$RESULT" EPUB/toc.ncx > "$ncx" || return
  printf '%s\n' '    <item id="md-font-credits" href="licenses/credits.xhtml" media-type="application/xhtml+xml"/>' > "$manifest"
  : > "$metadata"
  printf 'fuente\tlicencia\testado\n' > "$pack/EPUB/licenses/fuentes.tsv"
  for font in "$WORK"/fonts/*; do
    name="${font##*/}"
    url=""
    case "$name" in
      FiraSans-*.ttf) license=FiraSans-OFL.txt; family="Fira Sans — SIL OFL 1.1"; url="https://github.com/bBoxType/FiraSans/blob/master/OFL.txt" ;;
      AbyssinicaSIL-Regular.ttf) license=AbyssinicaSIL-OFL.txt; family="Abyssinica SIL — SIL OFL 1.1"; url="https://software.sil.org/abyssinica/" ;;
      UbuntuMono-*.ttf) license=UbuntuMono-License.txt; family="Ubuntu Mono — Ubuntu Font Licence 1.0"; url="https://canonical.com/legal/font-licence" ;;
      UnifontExMono.ttf) license=UnifontExMono-License.txt; family="UnifontEX — SIL OFL 1.1"; url="https://github.com/stgiga/UnifontEX" ;;
      OpenMoji-black-glyf.ttf|OpenMoji-color-glyf_colr_0.ttf)
        license=OpenMoji-CC-BY-SA.txt
        family="OpenMoji — HfG Schwäbisch Gmünd y colaboradores — CC BY-SA 4.0"
        url="https://github.com/hfg-gmuend/openmoji/blob/17.0.0/LICENSE.txt" ;;
      *) license="$name.txt"; family="$name — licencia suministrada por el usuario" ;;
    esac
    if [[ ! -s "$MD_FONT_LICENSES_PATH/$license" ]]; then
      echo "Falta la licencia de $name: $MD_FONT_LICENSES_PATH/$license" >&2
      return 1
    fi
    if [[ -z "${documents[$license]:-}" ]]; then
      index=$((index+1))
      # Los nombres de entrada OPF son URI simples, incluso para fuentes propias.
      entry="$license"
      case "$entry" in *[!A-Za-z0-9._-]*) entry="md-font-license-$index.txt";; esac
      documents[$license]="$entry"
      families[$license]="$family"
      sources[$license]="$url"
      counts[$license]=0
      reduced[$license]=0
      order+=("$license")
      cp "$MD_FONT_LICENSES_PATH/$license" "$pack/EPUB/licenses/$entry" || return
      files+=("EPUB/licenses/$entry")
      printf '    <link rel="record" href="licenses/%s" media-type="text/plain"/>\n' "$entry" >> "$metadata"
    fi
    entry="${documents[$license]}"
    counts[$license]=$((counts[$license]+1))
    unzip -p "$RESULT" "EPUB/fonts/$name" > "$pack/font.tmp" || return
    state="original"
    if ! cmp -s "$font" "$pack/font.tmp"; then
      state="subconjunto"
      reduced[$license]=$((reduced[$license]+1))
    fi
    printf '%s\t%s\t%s\n' "$name" "$entry" "$state" >> "$pack/EPUB/licenses/fuentes.tsv"
    printf 'Licencia: %s (%s)\n' "$name" "$state"
  done
  printf '%s\n' '    <link rel="record" href="licenses/fuentes.tsv" media-type="text/tab-separated-values"/>' >> "$metadata"
  cat > "$credits" <<'XHTML'
<?xml version="1.0" encoding="UTF-8"?>
<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="es" lang="es">
<head><title>Licencias tipográficas</title></head>
<body><h1>Licencias tipográficas</h1>
<p>Las fuentes conservan sus licencias originales, independientes de la del libro.</p>
<ul>
XHTML
  for license in "${order[@]}"; do
    family="${families[$license]}"
    url="${sources[$license]}"
    state="originales"
    if (( reduced[$license] == counts[$license] )); then state="subconjuntos";
    elif (( reduced[$license] > 0 )); then state="${reduced[$license]} de ${counts[$license]} subconjuntos"; fi
    {
      printf '<li>'
      if [[ -n "$url" ]]; then
        printf '<a href="%s">' "$url"
        printf '%s' "$family" | xml_escape
        printf '</a>'
      else
        printf '%s' "$family" | xml_escape
      fi
      printf ' (%s)</li>\n' "$state"
    } >> "$credits"
  done
  cat >> "$credits" <<'XHTML'
</ul>
<p>Los textos completos y el detalle por archivo están dentro del EPUB,
en <code>EPUB/licenses/</code>; pueden consultarse sin conexión abriendo el EPUB como ZIP.
Los enlaces anteriores llevan a los proyectos originales.</p>
<p><a href="../nav.xhtml">Volver al índice</a></p>
</body></html>
XHTML

  # Los textos legales son registros asociados al paquete, no recursos
  # navegables del spine. Solo los créditos figuran como contenido auxiliar.
  MANIFEST_ADDITIONS="$manifest" METADATA_ADDITIONS="$metadata" perl -0777 -i -pe '
    sub read_file {
      open my $f, "<", $_[0] or die "$_[0]: $!";
      local $/; return <$f>;
    }
    my $m = read_file($ENV{MANIFEST_ADDITIONS});
    my $d = read_file($ENV{METADATA_ADDITIONS});
    s{^[ \t]*</metadata>}{$d  </metadata>}m == 1 or die "metadata OPF no encontrada";
    s{^[ \t]*</manifest>}{$m  </manifest>}m == 1 or die "manifest OPF no encontrado";
    s{^[ \t]*</spine>}{    <itemref idref="md-font-credits" linear="no"/>\n  </spine>}m == 1 or die "spine OPF no encontrado";
  ' "$opf" || return
  perl -0777 -i -pe '
    s{(<nav\b[^>]*\bepub:type="toc"[^>]*>.*?)(</ol>\s*</nav>)}{$1<li><a href="licenses/credits.xhtml">Licencias tipográficas</a></li>$2}s
      or die "Índice EPUB no encontrado";
  ' "$nav" || return
  perl -0777 -i -pe '
    s{</navMap>}{  <navPoint id="md-font-credits-nav"><navLabel><text>Licencias tipográficas</text></navLabel><content src="licenses/credits.xhtml"/></navPoint>\n  </navMap>}
      or die "Índice NCX no encontrado";
  ' "$ncx" || return
  (cd "$pack" && zip -q -X "$RESULT" EPUB/content.opf EPUB/nav.xhtml EPUB/toc.ncx EPUB/licenses/credits.xhtml EPUB/licenses/fuentes.tsv "${files[@]}")
}
inspect_epub() {
  unzip -t "$RESULT" || return
  [[ "$(unzip -p "$RESULT" mimetype)" == application/epub+zip ]] || { echo "mimetype EPUB incorrecto"; return 1; }
  if [[ "$MD_EPUBCHECK" == 1 ]]; then "$EPUBCHECK" "$RESULT" || return; fi
}
publish() { [[ -s "$RESULT" ]] && mv -f -- "$RESULT" "$OUT"; }
START=$SECONDS
echo "Generando EPUB: $OUT"
run_step "Preparando CSS y fuentes" prepare_fonts_css
run_step "Markdown → HTML5" make_html
run_step "HTML5 → EPUB 3" make_epub
run_step "Subconjuntando fuentes" subset_fonts
run_step "Incorporando licencias tipográficas" include_font_licenses
run_step "Inspeccionando EPUB" inspect_epub
run_step "Publicando EPUB final" publish
echo "🕑 Tiempo total de reloj: $((SECONDS-START))s"
echo "🆗 EPUB generado: $OUT"
