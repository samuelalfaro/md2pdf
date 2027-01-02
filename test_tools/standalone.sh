#!/usr/bin/env bash
# Ejecutar con Pandoc, Chromium, QPDF, LuaLaTeX, Poppler y fuentes disponibles.
# Con MD_TEST_FONTS_PATH se usan las fuentes originales; si no, DejaVu de
# prueba bajo los nombres esperados (no distribuir los EPUB/PDF de prueba).
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fonts="${MD_TEST_FONTS_PATH:-$tmp/fuentes}"
if [[ -z "${MD_TEST_FONTS_PATH:-}" ]]; then
  mkdir -p "$fonts"
  base=/usr/share/fonts/truetype/dejavu
  while IFS= read -r name; do
    case "$name" in
      OpenMoji-color-glyf_colr_0.ttf) continue ;;
      UbuntuMono-*) substitute="$base/DejaVuSansMono.ttf" ;;
      *) substitute="$base/DejaVuSans.ttf" ;;
    esac
    cp "$substitute" "$fonts/$name"
  done < <(sed -nE 's/.*url\("fonts\/([^"]+)"\).*/\1/p' "$repo/md2pdf-chromium.css" | sort -u)
fi
fonts="$(cd "$fonts" && pwd)"
export MD_USER_FONTS_PATH="$fonts" MD_COLOR_EMOJI=0 MD_EPUB_SUBSET=0
export MD_EPUBCHECK=0 MD_VERAPDF=0 MD_QPDF=1 DEBUG=0 SPINNER=0 VERBOSE=0
export MD_TMP_ROOT="$tmp/temporales"
unset MD_CHROMIUM_CSS_SOURCE MD_EPUB_CSS_SOURCE MD2PDF_LUA_DIR MD_FONT_LICENSES_PATH
mkdir -p "$tmp/isolated space" "$tmp/other build"
"$repo/build_scripts.sh" "$tmp/isolated space"
"$repo/build_scripts.sh" "$tmp/other build"
for script in md2pdf_v3.sh md2pdf_v5.sh md2epub.sh; do
  artifact="$tmp/isolated space/$script"
  cmp "$artifact" "$tmp/other build/$script"
  bash -n "$artifact"
  grep -Fxq 'run_step() {' "$artifact"
  grep -Fxq 'run_engine() (' "$artifact"
  grep -Fxq ') # run_engine' "$artifact"
  grep -Fxq 'unpack_resources() {' "$artifact"
  [[ "$(tail -n1 "$artifact")" == 'run_engine "$@"' ]]
  # El motor queda accesible antes de los recursos textuales.
  motor_line=$(grep -nFx 'run_engine() (' "$artifact" | cut -d: -f1)
  resources_line=$(grep -nFx 'unpack_resources() {' "$artifact" | cut -d: -f1)
  pipeline_line=$(grep -nFx 'run_pipeline() {' "$artifact" | cut -d: -f1)
  [[ "$motor_line" -lt "$resources_line" && "$resources_line" -lt "$pipeline_line" ]]
  # La secuencia de pasos de distribución coincide con la del fuente.
  cmp <(grep '^run_step ' "$repo/$script") <(grep '^run_step ' "$artifact")
  [[ "$(grep -c '^pipeline_start$' "$artifact")" == 1 ]]
  [[ "$(grep -c '^#!/usr/bin/env bash$' "$artifact")" == 1 ]]
  if grep -Eq '^cat > "[$]bundle/[^"]+\.sh"|^bash "[$]bundle/|^source "[$]SCRIPT_DIR/bash/' "$artifact"; then
    echo "Bash materializado como recurso en $script" >&2; exit 1
  fi
  if [[ "$script" == md2pdf_v5.sh ]]; then
    grep -Fxq 'render_template() {' "$artifact"
  fi
  # Una salida prematura debe conservar el estado del motor y los recursos,
  # pero no debe crear ningún fichero Bash, incluso con DEBUG=0.
  rc_single=0 rc_module=0
  MD_TMP_ROOT="$tmp/fallo-$script" "$artifact" > "$tmp/$script.failure" 2>&1 || rc_single=$?
  "$repo/$script" >/dev/null 2>&1 || rc_module=$?
  [[ "$rc_single" -ne 0 && "$rc_single" == "$rc_module" ]]
  grep -F 'Recursos autocontenidos conservados en:' "$tmp/$script.failure"
  if find "$tmp/fallo-$script" -type f -name '*.sh' | grep -q .; then
    echo "Se extrajo Bash durante la ejecución de $script" >&2; exit 1
  fi
done
printf '# Prueba autónoma\n\nTexto de prueba autocontenido.\n\n```java\n// JAVA\nint x = 1;\n```\n' > "$tmp/prueba.md"
if [[ -f "$repo/lua/ansi-art.lua" ]]; then
  printf '\n```{.ascii-art .old-terminal}\n\033[37;44mANSI42\033[0m\n```\n' >> "$tmp/prueba.md"
  export MD_CODE_COPY=1
fi

cd "$tmp/isolated space"
# Ejecutar desde fuera del checkout, sin hojas CSS ni Lua junto al artefacto.
./md2pdf_v3.sh "$tmp/prueba.md" "$tmp/single-v3.pdf"
./md2pdf_v5.sh "$tmp/prueba.md" "$tmp/single-v5.pdf"
./md2epub.sh "$tmp/prueba.md" "$tmp/single.epub"
MD_CHROMIUM_CSS_SOURCE="$repo/md2pdf-chromium.css" "$repo/md2pdf_v3.sh" "$tmp/prueba.md" "$tmp/module-v3.pdf"
"$repo/md2pdf_v5.sh" "$tmp/prueba.md" "$tmp/module-v5.pdf"
"$repo/md2epub.sh" "$tmp/prueba.md" "$tmp/module.epub"
for v in v3 v5; do
  for f in "$tmp/single-$v.pdf" "$tmp/module-$v.pdf"; do
    qpdf --check "$f"
    pdftotext -layout "$f" "$f.txt"
    grep -F 'Texto de prueba autocontenido.' "$f.txt"
    if [[ -f "$repo/lua/ansi-art.lua" ]]; then
      grep -F 'ANSI42' "$f.txt"
    fi
    pdftoppm -f 1 -l 1 -r 72 -png -singlefile "$f" "${f%.pdf}"
  done
  cmp "$tmp/single-$v.pdf.txt" "$tmp/module-$v.pdf.txt"
  cmp "$tmp/single-$v.png" "$tmp/module-$v.png"
done
pdfinfo -meta "$tmp/single-v5.pdf" | grep -q 'pdfaid:'
for f in "$tmp/single.epub" "$tmp/module.epub"; do
  unzip -tq "$f"
  unzip -p "$f" EPUB/text/ch001.xhtml | grep -F 'Texto de prueba autocontenido.'
  for l in "$repo"/fonts/licenses/*.txt; do
    cmp <(unzip -p "$f" "EPUB/licenses/${l##*/}") "$l"
  done
  unzip -Z1 "$f" | grep '^EPUB/fonts/'
done
# Comprobar la representación real, no sólo los espacios del XHTML.
if [[ -f "$repo/tests/OldTerminal.md" ]] && command -v mutool >/dev/null 2>&1; then
  ./md2epub.sh "$repo/tests/OldTerminal.md" "$tmp/old-terminal.epub"
  mutool draw -F txt -o - "$tmp/old-terminal.epub" > "$tmp/old-terminal.txt" 2> "$tmp/mutool.log"
  [[ "$(grep -Fc '│  UTF-8    │' "$tmp/old-terminal.txt")" == 2 ]]
  [[ "$(grep -Fc '    String text = "Hola, mundo";' "$tmp/old-terminal.txt")" == 2 ]]
  echo 'OK: MuPDF conserva la sangría y ambas cajas de OldTerminal'
fi
# DEBUG=0 no deja el directorio de recursos de una ejecución correcta.
if find "$MD_TMP_ROOT" -maxdepth 1 -name 'md2pdf-standalone-*' | grep -q .; then
  echo 'Quedaron recursos autocontenidos tras terminar' >&2; exit 1
fi
echo 'OK: módulos y tres scripts autónomos, PDF visualmente idéntico, EPUB y licencias correctos'
