#!/usr/bin/env bash
# Prueba el punto de entrada con Pandoc y QPDF reales, sin arrancar Chromium.
# El sustituto de Chromium entrega un PDF de referencia del repositorio.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export QPDF="${QPDF:-qpdf}"
command -v "$QPDF" >/dev/null
mkdir -p "$work/fonts" "$work/tmp"
export MD_CHROMIUM_CSS_SOURCE="$PWD/md2pdf-chromium.css"
export MD_USER_FONTS_PATH="$work/fonts" MD_TMP_ROOT="$work/tmp"
export CHROMIUM="$work/chromium" DEBUG=1 SPINNER=0 VERBOSE=0
export MD_CODE_LINENUMBERS=1
export MD_COLOR_EMOJI=0
export FIXTURE="$PWD/tests/CopiaCodigo_v3.pdf"
while IFS= read -r file; do
  printf "Fuente de prueba: %s\n" "$file" > "$work/fonts/$file"
done < <(sed -nE 's/.*url\("fonts\/([^"]+)"\).*/\1/p' "$MD_CHROMIUM_CSS_SOURCE" | sort -u)
cat > "$CHROMIUM" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
for arg in "$@"; do
  case "$arg" in
    --print-to-pdf=*) pdf=${arg#*=} ;;
  esac
done
[[ -n ${pdf:-} ]]
[[ -s "${pdf%.pdf}.html" ]]
cp "$FIXTURE" "$pdf"
STUB
chmod +x "$CHROMIUM"

env -u MD_QPDF -u MD_COLOR_EMOJI ./md2pdf_v3.sh tests/CopiaCodigo.md "$work/compacto.pdf" > "$work/steps"
for step in 'Diagnostico de fuentes' 'Markdown → HTML5' 'HTML5 → PDF' 'PostProcesado (qpdf)' 'Publicando PDF final' 'Inspeccionando fuentes incrustadas'; do
  grep -F "✅ $step en " "$work/steps"
done
log=$(find "$work/tmp" -name pipeline.log)
grep -Fq 'FILE=present ' "$log"
grep -Fq 'Bytes antes:' "$log"
grep -Fq 'Bytes después:' "$log"
grep -Fq 'MD-FONT-DIAG EMBEDDED' "$log"
css="$(dirname "$log")/md2pdf-chromium.css"
grep -Fq 'url("fonts/OpenMoji-black-glyf.ttf")' "$css"
[[ -f "$(dirname "$log")/fonts/OpenMoji-black-glyf.ttf" ]]
grep -Fq 'MD_COLOR_EMOJI=1' "$log"
cmp "$work/fonts/OpenMoji-black-glyf.ttf" "$(dirname "$log")/fonts/OpenMoji-black-glyf.ttf"
cmp "$work/fonts/OpenMoji-color-glyf_colr_0.ttf" "$(dirname "$log")/fonts/OpenMoji-color-glyf_colr_0.ttf"
grep -Fq 'url("fonts/OpenMoji-color-glyf_colr_0.ttf")' "$css"
# Dos caras independientes y la fuente negra antes de Unifont en código.
grep -A1 -F 'font-family: "MD OpenMoji";' "$css" | grep -Fq 'url("fonts/OpenMoji-color-glyf_colr_0.ttf")'
grep -A1 -F 'font-family: "MD OpenMoji Black";' "$css" | grep -Fq 'url("fonts/OpenMoji-black-glyf.ttf")'
grep -Fq -- '--mono-font: "MD Ubuntu Mono", "MD OpenMoji Black", "MD Unifont Fallback";' "$css"
grep -A3 -F 'pre, code, kbd, samp {' "$css" | grep -Fq 'font-family: var(--mono-font);'
grep -A3 -F 'pre, code, kbd, samp {' "$css" | grep -Fq 'font-variant-emoji: text;'
grep -Fq -- '--code-wrap-mark-row: "↳\A ";' "$css"
grep -Fq -- '--code-wrap-mark-display: block;' "$css"
grep -Fq -- 'font-family: "MD Unifont Fallback";' "$css"
if grep -Fq -- '--code-wrap-mark-image:' "$css"; then
  echo 'Error: la marca de continuación vuelve a depender de SVG' >&2
  exit 1
fi
cmp "$FIXTURE" "$(dirname "$log")/CopiaCodigo.pdf"
"$QPDF" --check "$work/compacto.pdf"
if command -v pdftotext >/dev/null 2>&1; then
  pdftotext -layout "$FIXTURE" "$work/raw.txt"
  pdftotext -layout "$work/compacto.pdf" "$work/compacto.txt"
  cmp "$work/raw.txt" "$work/compacto.txt"
fi

# Se puede desactivar QPDF incluso si el ejecutable no existe.
MD_CODE_WRAP_MARK=0 MD_QPDF=0 QPDF="$work/inexistente" ./md2pdf_v3.sh tests/CopiaCodigo.md "$work/directo.pdf" > "$work/steps-off"
cmp "$FIXTURE" "$work/directo.pdf"
# La etapa aparece siempre, pero no invoca el ejecutable si está desactivado.
grep -Fq '✅ PostProcesado (qpdf) en ' "$work/steps-off"
grep -Fq '✅ Publicando PDF final en ' "$work/steps-off"
grep -Fq 'QPDF desactivado (MD_QPDF=0)' "$work"/tmp/*/pipeline.log
grep -Fq -- '--code-wrap-mark-content: none;' "$work"/tmp/*/md2pdf-chromium.css
black_log=$(grep -lFx 'MD_COLOR_EMOJI=0' "$work"/tmp/*/pipeline.log)
black_dir=$(dirname "$black_log")
[[ ! -e "$black_dir/fonts/OpenMoji-color-glyf_colr_0.ttf" ]]
grep -A1 -F 'font-family: "MD OpenMoji";' "$black_dir/md2pdf-chromium.css" | grep -Fq 'url("fonts/OpenMoji-black-glyf.ttf")'
grep -A1 -F 'font-family: "MD OpenMoji Black";' "$black_dir/md2pdf-chromium.css" | grep -Fq 'url("fonts/OpenMoji-black-glyf.ttf")'
if grep -Fq 'url("fonts/OpenMoji-color-glyf_colr_0.ttf")' "$black_dir/md2pdf-chromium.css"; then
  echo 'Error: COLRv0 sigue en el CSS en modo negro' >&2
  exit 1
fi

# Herramientas contiene emojis en texto, título, código en línea y bloque.
# Ambos modos conservan el contenido HTML y dejan intacto el CSS de origen.
cp "$MD_CHROMIUM_CSS_SOURCE" "$work/css-original"
MD_COLOR_EMOJI=1 MD_QPDF=0 ./md2pdf_v3.sh tests/Herramientas.md "$work/color.pdf" > "$work/steps-color"
color_dir=$(dirname "$(grep -lFx 'MD_COLOR_EMOJI=1' "$work"/tmp/*-Herramientas-*/pipeline.log)")
MD_COLOR_EMOJI=0 MD_QPDF=0 ./md2pdf_v3.sh tests/Herramientas.md "$work/negro.pdf" > "$work/steps-black"
black_dir=$(dirname "$(grep -lFx 'MD_COLOR_EMOJI=0' "$work"/tmp/*-Herramientas-*/pipeline.log)")
grep -Fq '<code>inline code' "$color_dir/Herramientas.html"
grep -Fq '<pre><code>' "$color_dir/Herramientas.html"
sed -n '/<body>/,$p' "$color_dir/Herramientas.html" > "$work/color.html"
sed -n '/<body>/,$p' "$black_dir/Herramientas.html" > "$work/negro.html"
cmp "$work/color.html" "$work/negro.html"
cmp "$work/css-original" "$MD_CHROMIUM_CSS_SOURCE"
cmp "$FIXTURE" "$work/color.pdf"
cmp "$FIXTURE" "$work/negro.pdf"

# Si falta la fuente de color, se falla antes de imprimir, sin caer en silencio a negro.
mv "$work/fonts/OpenMoji-color-glyf_colr_0.ttf" "$work/colr0"
if MD_COLOR_EMOJI=1 MD_QPDF=0 ./md2pdf_v3.sh tests/CopiaCodigo.md "$work/no-color.pdf" > "$work/failure-color" 2>&1; then
  echo 'Error: se ignoró la ausencia de OpenMoji COLRv0' >&2
  exit 1
fi
grep -Fq 'OpenMoji-color-glyf_colr_0.ttf' "$work/failure-color"
[[ ! -e "$work/no-color.pdf" ]]
# Sin COLRv0, se conserva la opción explícita de renderizar todo en negro.
MD_COLOR_EMOJI=0 MD_QPDF=0 ./md2pdf_v3.sh tests/CopiaCodigo.md "$work/solo-negro.pdf" >/dev/null
cmp "$FIXTURE" "$work/solo-negro.pdf"
mv "$work/colr0" "$work/fonts/OpenMoji-color-glyf_colr_0.ttf"
# La cara negra también es obligatoria en modo color, para el código.
mv "$work/fonts/OpenMoji-black-glyf.ttf" "$work/black"
if MD_COLOR_EMOJI=1 MD_QPDF=0 ./md2pdf_v3.sh tests/Herramientas.md "$work/no-black.pdf" > "$work/failure-black" 2>&1; then
  echo 'Error: se ignoró la ausencia de OpenMoji Black' >&2
  exit 1
fi
grep -Fq 'OpenMoji-black-glyf.ttf' "$work/failure-black"
[[ ! -e "$work/no-black.pdf" ]]
mv "$work/black" "$work/fonts/OpenMoji-black-glyf.ttf"

# Evita que un CSS instalado de la versión anterior silencie la selección.
sed 's/OpenMoji-color-glyf_colr_0.ttf/OpenMoji-black-glyf.ttf/g' "$MD_CHROMIUM_CSS_SOURCE" > "$work/css-antiguo.css"
if MD_COLOR_EMOJI=1 MD_QPDF=0 MD_CHROMIUM_CSS_SOURCE="$work/css-antiguo.css" ./md2pdf_v3.sh tests/Herramientas.md "$work/no-css.pdf" > "$work/failure-css" 2>&1; then
  echo 'Error: se aceptó un CSS sin COLRv0' >&2
  exit 1
fi
grep -Fq 'requiere el CSS actualizado' "$work/failure-css"
[[ ! -e "$work/no-css.pdf" ]]

# Un fallo de QPDF no sustituye un resultado previo (incluso en VERBOSE=1).
cp "$FIXTURE" "$work/previo.pdf"
if VERBOSE=1 MD_QPDF=1 QPDF=false ./md2pdf_v3.sh tests/CopiaCodigo.md "$work/previo.pdf" > "$work/failure" 2>&1; then
  echo 'Error: se ignoró el fallo de QPDF' >&2
  exit 1
fi
grep -Fq 'PostProcesado (qpdf) falló' "$work/failure"
cmp "$FIXTURE" "$work/previo.pdf"
echo 'OK: diagnóstico, QPDF, OpenMoji por contexto y fallo sin publicación'
