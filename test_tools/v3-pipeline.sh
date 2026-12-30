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
export FIXTURE="$PWD/tests/CopiaCodigo_v3.pdf"
while IFS= read -r file; do
  touch "$work/fonts/$file"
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

env -u MD_QPDF ./md2pdf_v3.sh tests/CopiaCodigo.md "$work/compacto.pdf" > "$work/steps"
for step in 'Diagnostico de fuentes' 'Markdown → HTML5' 'HTML5 → PDF' 'PostProcesado (qpdf)' 'Publicando PDF final' 'Inspeccionando fuentes incrustadas'; do
  grep -F "✅ $step en " "$work/steps"
done
log=$(find "$work/tmp" -name pipeline.log)
grep -Fq 'FILE=present ' "$log"
grep -Fq 'Bytes antes:' "$log"
grep -Fq 'Bytes después:' "$log"
grep -Fq 'MD-FONT-DIAG EMBEDDED' "$log"
css="$(dirname "$log")/md2pdf-chromium.css"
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

# Un fallo de QPDF no sustituye un resultado previo (incluso en VERBOSE=1).
cp "$FIXTURE" "$work/previo.pdf"
if VERBOSE=1 MD_QPDF=1 QPDF=false ./md2pdf_v3.sh tests/CopiaCodigo.md "$work/previo.pdf" > "$work/failure" 2>&1; then
  echo 'Error: se ignoró el fallo de QPDF' >&2
  exit 1
fi
grep -Fq 'PostProcesado (qpdf) falló' "$work/failure"
cmp "$FIXTURE" "$work/previo.pdf"
echo 'OK: diagnóstico, QPDF, PDF original, texto y fallo sin publicación'
