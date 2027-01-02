#!/usr/bin/env bash
# md2epub — Markdown -> HTML5 -> EPUB 3 reajustable.
# Usa el CSS común de Chromium y permite subconjuntar fuentes al final.
# Uso: ./md2epub.sh fichero.md [salida.epub]
set -euo pipefail
export LANG="${LANG:-C.UTF-8}" LC_ALL="${LC_ALL:-C.UTF-8}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/bash/pipeline.sh"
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
MD_EPUB_MATH_SVG="${MD_EPUB_MATH_SVG:-1}"  # Respaldo SVG de las fórmulas MathML.
CHROMIUM="${CHROMIUM:-chromium}"
PDFTOCAIRO="${PDFTOCAIRO:-pdftocairo}"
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
fail() { echo "❌ $*" >&2; exit 1; }
need_cmd() { command -v "$1" >/dev/null 2>&1 || fail "No encuentro el comando: $1"; }
[[ $# -ge 1 && $# -le 2 ]] || fail "Uso: $0 fichero.md [salida.epub]"
[[ -f "$1" ]] || fail "No existe el fichero: $1"
for cmd in "$PANDOC" perl unzip zip cmp; do need_cmd "$cmd"; done
for var in DEBUG VERBOSE SPINNER MD_COLOR_EMOJI MD_EPUB_TITLE_PAGE MD_EPUBCHECK MD_EPUB_SUBSET MD_EPUB_MATH_SVG; do
  [[ "${!var}" =~ ^[01]$ ]] || fail "$var debe ser 0 o 1"
done
for var in MD_EPUB_SPLIT_LEVEL MD_EPUB_TOC_DEPTH; do
  [[ "${!var}" =~ ^[1-6]$ ]] || fail "$var debe estar entre 1 y 6"
done
[[ "$MD_EPUBCHECK" == 0 ]] || need_cmd "$EPUBCHECK"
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
WORK="$(cd "$WORK" && pwd)"
LOG_FILE="$WORK/pipeline.log"
HTML="$WORK/$BASE.html"
CSS="$WORK/md2pdf-chromium.css"
READ_CSS="$WORK/md2epub.css"
RESULT="$WORK/output.epub"
: > "$LOG_FILE"
cleanup() {
  local rc=$?
  if [[ "$DEBUG" == 0 && "$rc" == 0 ]]; then rm -rf -- "$WORK"
  else printf '\n⚪ DEBUG=%s\nTemporales conservados en: %s\nLog completo: %s\n' "$DEBUG" "$WORK" "$LOG_FILE"; fi
}
trap cleanup EXIT

RESOURCE_DIR="$SCRIPT_DIR"
[[ -f "$RESOURCE_DIR/md2pdf-chromium.css" ]] && DEFAULT_CSS="$RESOURCE_DIR/md2pdf-chromium.css"
MD_CHROMIUM_CSS_SOURCE="${MD_CHROMIUM_CSS_SOURCE:-$DEFAULT_CSS}"
MD_EPUB_CSS_SOURCE="${MD_EPUB_CSS_SOURCE:-$RESOURCE_DIR/md2epub.css}"
LUA_DIR="${MD2PDF_LUA_DIR:-$RESOURCE_DIR/lua}"
DEFAULT_LICENSES="$RESOURCE_DIR/fonts/licenses"
if [[ ! -d "$DEFAULT_LICENSES" ]]; then
  DEFAULT_LICENSES="${MD_USER_FONTS_PATH%/}/../licenses"
fi
MD_FONT_LICENSES_PATH="${MD_FONT_LICENSES_PATH:-$DEFAULT_LICENSES}"
# Solo los pasos opcionales figuran aquí; los demás se ejecutan siempre.
STEP_ENABLED[subset_fonts]=0
SUBSET_SKIP_REASON=""
if [[ "$MD_EPUB_SUBSET" == 1 ]]; then
  if ! command -v "$PYTHON" >/dev/null 2>&1; then
    SUBSET_SKIP_REASON="No encuentro el intérprete Python: $PYTHON"
  elif ! "$PYTHON" -c 'import fontTools.subset' >/dev/null 2>&1; then
    SUBSET_SKIP_REASON="No está disponible fontTools (python3-fonttools)"
  else
    [[ -f "$RESOURCE_DIR/md2epub-subset.py" ]] || fail "No encuentro md2epub-subset.py"
    STEP_ENABLED[subset_fonts]=1
  fi
  if [[ -n "$SUBSET_SKIP_REASON" ]]; then
    printf '⚠️ Subconjuntado omitido: %s. Se conservan las fuentes completas.\n' "$SUBSET_SKIP_REASON" >&2
  fi
fi
STEP_ENABLED[math_measure]=0 STEP_ENABLED[math_to_svg]=0 STEP_ENABLED[math_patch_html]=0
if [[ "$MD_EPUB_MATH_SVG" == 1 ]]; then
  MATH_SKIP_REASON=""
  command -v "$CHROMIUM" >/dev/null 2>&1 || MATH_SKIP_REASON="No encuentro Chromium: $CHROMIUM"
  command -v "$PDFTOCAIRO" >/dev/null 2>&1 || MATH_SKIP_REASON="No encuentro pdftocairo (poppler-utils)"
  [[ -f "$RESOURCE_DIR/md2epub-math.js" ]] || MATH_SKIP_REASON="No encuentro md2epub-math.js"
  if [[ -n "$MATH_SKIP_REASON" ]]; then
    printf '⚠️ Respaldo SVG de fórmulas omitido: %s. Los lectores sin MathML no las mostrarán.\n' "$MATH_SKIP_REASON" >&2
  else
    STEP_ENABLED[math_measure]=1 STEP_ENABLED[math_to_svg]=1 STEP_ENABLED[math_patch_html]=1
  fi
fi
[[ -f "$MD_CHROMIUM_CSS_SOURCE" ]] || fail "No encuentro el CSS común: $MD_CHROMIUM_CSS_SOURCE"
[[ -f "$MD_EPUB_CSS_SOURCE" ]] || fail "No encuentro el CSS EPUB: $MD_EPUB_CSS_SOURCE"
[[ -f "$LUA_DIR/epub.lua" ]] || fail "No encuentro $LUA_DIR/epub.lua"
[[ -d "$MD_FONT_LICENSES_PATH" ]] || fail "No encuentro las licencias: $MD_FONT_LICENSES_PATH"

if [[ -n "$SUBSET_SKIP_REASON" ]]; then
  printf 'Subconjuntado omitido: %s. Se conservan las fuentes completas.\n' "$SUBSET_SKIP_REASON" >> "$LOG_FILE"
fi

DEFAULT_HIGHLIGHT=monochrome
CSS_DIR="$(dirname "$MD_CHROMIUM_CSS_SOURCE")"
if [[ -f "$CSS_DIR/md2pdf-monochrome.theme" ]]; then DEFAULT_HIGHLIGHT="$CSS_DIR/md2pdf-monochrome.theme"
elif [[ -f "$RESOURCE_DIR/md2pdf-monochrome.theme" ]]; then DEFAULT_HIGHLIGHT="$RESOURCE_DIR/md2pdf-monochrome.theme"; fi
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
  "$PANDOC" --from="$FORMAT" --to=html5 --standalone --mathml --css="$CSS" \
    "${highlight[@]}" "${filters[@]}" --output="$HTML" "$INPUT_ABS"
}
# Lectores como MuPDF no soportan MathML: cada fórmula se imprime con Chromium
# (que sí lo compone, con Fira Math), pdftocairo la pasa a SVG y el HTML lleva
# <math> más <img>; el CSS del EPUB elige cuál mostrar.
math_file_url() {
  local path="$1"
  case "$(uname -s)" in
    MINGW*|MSYS*|CYGWIN*) printf 'file:///%s' "$(cygpath -m "$path")" ;;
    *) printf 'file://%s' "$path" ;;
  esac
}
# Los tres pasos de fórmulas comparten ficheros en $WORK: math-pages.html y
# math-meta.txt (medidas), math-pages.pdf y images/fN.svg.
math_count() { (grep -o '<math' "$HTML" || true) | wc -l; }
math_measure() {
  local count
  count="$(math_count)"
  if ((count == 0)); then echo "Sin fórmulas"; return 0; fi
  cp "$RESOURCE_DIR/md2epub-math.js" "$WORK/md2epub-math.js" || return
  sed 's#</body>#<script src="md2epub-math.js"></script></body>#' "$HTML" > "$WORK/math-src.html" || return
  local -a chrome=("$CHROMIUM" --headless --no-sandbox --disable-gpu --disable-dev-shm-usage
    --disable-background-networking --disable-extensions --no-first-run)
  # Chromium mide y deja una fórmula por página; el HTML del EPUB no se toca aquí.
  "${chrome[@]}" --virtual-time-budget=10000 --dump-dom "$(math_file_url "$WORK/math-src.html")" > "$WORK/math-pages.html" || return
  perl -0ne 'print "$1\n" if m{<pre id="md-math-meta"[^>]*>(.*?)</pre>}s' "$WORK/math-pages.html" > "$WORK/math-meta.txt" || return
  [[ "$(wc -l < "$WORK/math-meta.txt")" -ge "$count" ]] || { echo "Chromium midió menos fórmulas de las esperadas ($count)"; return 1; }
  "${chrome[@]}" --no-pdf-header-footer "--print-to-pdf=$WORK/math-pages.pdf" "$(math_file_url "$WORK/math-pages.html")" || return
  [[ -s "$WORK/math-pages.pdf" ]] || { echo "Chromium no generó el PDF de fórmulas"; return 1; }
  printf '%s fórmulas medidas e impresas\n' "$count"
}
math_to_svg() {
  local count i scale=12
  count="$(math_count)"
  if ((count == 0)); then echo "Sin fórmulas"; return 0; fi
  mkdir -p "$WORK/images"
  for ((i = 0; i < count; i++)); do
    "$PDFTOCAIRO" -svg -f $((i + 1)) -l $((i + 1)) "$WORK/math-pages.pdf" "$WORK/images/f$i.svg" || return
    # Tamaño intrínseco grande: MuPDF rasteriza el SVG a su tamaño declarado y
    # lo escala después; el CSS (em) fija el tamaño visible.
    S="$scale" perl -0pi -e 's/(<svg [^>]*?width=")([\d.]+)(" height=")([\d.]+)"/$1.($2*$ENV{S}).$3.($4*$ENV{S}).q(")/e' "$WORK/images/f$i.svg" || return
  done
  printf '%s SVG\n' "$count"
}
math_patch_html() {
  local count
  count="$(math_count)"
  if ((count == 0)); then echo "Sin fórmulas"; return 0; fi
  # <math> no se anida: cada fórmula pasa a <span class="md-mm"> más su <img>.
  META="$WORK/math-meta.txt" perl -0pi -e '
    BEGIN { open my $m, "<", $ENV{META} or die; { local $/ = "\n"; chomp(@m = <$m>) } $i = 0 }
    s{(<math\b.*?</math>)}{
      my $math = $1;
      my ($h, $d, $block) = split " ", $m[$i];
      my ($alt) = $math =~ m{<annotation[^>]*>(.*?)</annotation>}s;
      $alt =~ s/"/&quot;/g;
      my $style = "height:${h}em" . ($block ? "" : ";vertical-align:-${d}em");
      my $cls = $block ? "md-fb md-fb-block" : "md-fb";
      "<span class=\"md-mm\">$math</span><img class=\"$cls\" src=\"images/f" . $i++ . ".svg\" alt=\"$alt\" style=\"$style\" />"
    }gse' "$HTML" || return
  grep -q 'class="md-fb' "$HTML" || { echo "No se pudo añadir el respaldo al HTML"; return 1; }
  printf '%s fórmulas con respaldo en el HTML\n' "$count"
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
  "$PANDOC" --from=html --to=epub3 --standalone --mathml --toc --toc-depth="$MD_EPUB_TOC_DEPTH" \
    --split-level="$MD_EPUB_SPLIT_LEVEL" --epub-title-page="$title_page" \
    --lua-filter="$LUA_DIR/epub.lua" --css="$READ_CSS" "${highlight[@]}" \
    "${font_args[@]}" --resource-path="$resource_path" --output="$RESULT" "$HTML"
}
# Pandoc nombra .svgz a los SVG que incrusta, aunque su contenido no está
# comprimido; se devuelve la extensión .svg y se corrigen las referencias.
normalize_svg_names() {
  local dir="$WORK/svgfix" f listing
  listing="$(unzip -Z1 "$RESULT")" || return
  [[ "$listing" == *.svgz* ]] || { echo "Sin SVG que renombrar"; return 0; }
  rm -rf -- "$dir"; mkdir -p "$dir"
  unzip -q "$RESULT" -d "$dir" || return
  for f in "$dir"/EPUB/media/*.svgz; do mv -- "$f" "${f%.svgz}.svg" || return; done
  find "$dir/EPUB" -type f \( -name '*.xhtml' -o -name '*.opf' -o -name '*.ncx' -o -name '*.css' \) -print0 |
    xargs -0 perl -pi -e 's/(media\/file\d+)\.svgz/$1.svg/g; s/(file\d+)_svgz/$1_svg/g' || return
  rm -f -- "$RESULT"
  (cd "$dir" && zip -q -X0 "$RESULT" mimetype && zip -q -X -D -r9 "$RESULT" . -x mimetype) || return
}
subset_fonts() {
  "$PYTHON" "$RESOURCE_DIR/md2epub-subset.py" "$RESULT"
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
      FiraMath-*.otf) license=FiraMath-OFL.txt; family="Fira Math — SIL OFL 1.1"; url="https://github.com/firamath/firamath" ;;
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
# --- Pipeline ---
pipeline_start
echo "Generando EPUB: $OUT"
run_step "Preparando CSS y fuentes" prepare_fonts_css
run_step "Markdown → HTML5" make_html
run_step "Fórmulas: medir con Chromium" math_measure
run_step "Fórmulas: PDF → SVG" math_to_svg
run_step "Fórmulas: añadir respaldo al HTML" math_patch_html
run_step "HTML5 → EPUB 3" make_epub
stop_on_math_failures "EPUB" "$RESULT"
run_step "Normalizando nombres de SVG" normalize_svg_names
run_step "Subconjuntando fuentes" subset_fonts
run_step "Incorporando licencias tipográficas" include_font_licenses
run_step "Inspeccionando EPUB" inspect_epub
run_step "Publicando EPUB final" publish
echo "🕑 Tiempo total de reloj: $((SECONDS-PIPELINE_START_SECONDS))s"
echo "🆗 EPUB generado: $OUT"
