#!/usr/bin/env bash
# Prueba el pipeline real de Bash con veraPDF real y PDFs de referencia.
# Pandoc/LuaLaTeX se sustituyen solo en esta prueba para aislar el último paso.
# Ejecutar desde la raíz: VERAPDF=/ruta/a/verapdf bash tests/verapdf.sh
set -euo pipefail
root="$PWD"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
validator="${VERAPDF:-verapdf}"
validator=$(command -v "$validator")
mkdir -p "$tmp/bin" "$tmp/fonts"
cat > "$tmp/bin/pandoc" <<'STUB'
#!/usr/bin/env bash
while (( $# )); do
  if [[ "$1" == -o ]]; then
    printf '%s\n' '\documentclass{article}' '\begin{document}Prueba\end{document}' > "$2"
    exit
  fi
  shift
done
exit 2
STUB
cat > "$tmp/bin/lualatex" <<'STUB'
#!/usr/bin/env bash
set -e
base="${!#}"; base="${base%.tex}"
cp "$FIXTURE" "$base.pdf"
: > "$base.log"
STUB
cat > "$tmp/bin/empty-report" <<'STUB'
#!/usr/bin/env bash
exit 0
STUB
cat > "$tmp/bin/false-report" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' '<report><validationReport jobEndStatus="normal" isCompliant="false"/></report>'
exit 0
STUB
cat > "$tmp/bin/error-validator" <<'STUB'
#!/usr/bin/env bash
exit 7
STUB
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:$PATH" SPINNER=0 DEBUG=1 MD_COLOR_EMOJI=0 MD_ATTACH_SOURCE=0 MD_FONT_FILES=lenient
export MD_USER_FONTS_PATH="$tmp/fonts"
printf '# Prueba\n\nTexto.\n' > "$tmp/input.md"

probe() {
  local name="$1" fixture="$2" standard="$3" enabled="$4" mode="$5" executable="$6" expected="$7"
  local rc=0 folder="$tmp/$name" report
  mkdir -p "$folder"
  FIXTURE="$fixture" MD_TMP_ROOT="$folder" VERAPDF="$executable" \
    PDF_A_STANDARD="$standard" PDF_A_MODE="$mode" MD_VERAPDF="$enabled" \
    VERBOSE="${8:-0}" ./md2pdf_v5.sh "$tmp/input.md" "$folder/output with spaces.pdf" > "$folder/output.log" 2>&1 || rc=$?
  if [[ "$rc" != "$expected" ]]; then cat "$folder/output.log"; echo "$name: esperado $expected, obtenido $rc"; exit 1; fi
  if [[ "$name" == missing ]]; then
    [[ ! -e "$folder/output with spaces.pdf" ]]
    grep -q 'No encuentro el comando requerido' "$folder/output.log"
  else
    cmp "$fixture" "$folder/output with spaces.pdf"
    if [[ "$enabled" == 1 && "$mode" == 1 ]]; then
      report=$(find "$folder" -name verapdf.xml -type f)
      [[ -f "$report" ]]
      if [[ "$name" != empty && "$name" != false-report && "$name" != error ]]; then
        grep -Fq "PDF/A-${standard#a-} validation profile" "$report"
        if [[ "$expected" == 0 ]]; then
          grep -q 'isCompliant="true"' "$report"
        else
          grep -q 'isCompliant="false"' "$report"
        fi
      fi
      grep -q 'Validando PDF/A' "$folder/output.log"
    else
      [[ -z "$(find "$folder" -name verapdf.xml)" ]]
      grep -q 'Validación veraPDF (desactivada)' "$folder/output.log"
    fi
    if [[ "$expected" == 0 ]]; then
      grep -q '🆗 PDF generado:' "$folder/output.log"
    else
      if grep -q '🆗 PDF generado:' "$folder/output.log"; then exit 1; fi
      grep -q 'falló' "$folder/output.log"
    fi
  fi
  echo "OK: $name (código $rc)"
}
good="$root/tests/Herramientas_v5.pdf"
bad="$root/tests/Herramientas_v3.pdf"
a1b="$root/tests/CopiaCodigo_v5_A1b_Default.pdf"
probe a2u "$good" a-2u 1 1 "$validator" 0
probe a1b "$a1b" a-1b 1 1 "$validator" 0
probe noncompliant "$bad" a-2u 1 1 "$validator" 1 1
probe disabled "$good" a-2u 0 1 "$tmp/missing" 0
probe standard-pdf "$bad" a-2u 1 0 "$tmp/missing" 0
probe missing "$good" a-2u 1 1 "$tmp/missing" 1
probe empty "$good" a-2u 1 1 "$tmp/bin/empty-report" 1
probe false-report "$good" a-2u 1 1 "$tmp/bin/false-report" 1
probe error "$good" a-2u 1 1 "$tmp/bin/error-validator" 7
