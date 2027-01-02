#!/usr/bin/env bash
# Ejecutar con Pandoc, Chromium, QPDF, LuaLaTeX, Poppler y fuentes disponibles.
# Con MD_TEST_FONTS_PATH se usan las fuentes originales; si no, DejaVu y
# Latin Modern Math bajo los nombres esperados (no distribuir los resultados).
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
      FiraMath-*.otf)
        substitute="$(fc-match -f '%{file}' 'Latin Modern Math')"
        [[ "${substitute##*/}" == latinmodern-math.otf ]] || {
          echo "Falta Latin Modern Math para el test: $substitute" >&2; exit 1;
        }
        ;;
      *) substitute="$base/DejaVuSans.ttf" ;;
    esac
    cp "$substitute" "$fonts/$name"
  done < <(sed -nE 's/.*url\("fonts\/([^"]+)"\).*/\1/p' "$repo/md2pdf-chromium.css" | sort -u)
fi
fonts="$(cd "$fonts" && pwd)"
export MD_USER_FONTS_PATH="$fonts" MD_COLOR_EMOJI=0 MD_EPUB_SUBSET=0
export MD_EPUBCHECK=0 MD_EPUB_MATH_SVG=1 MD_VERAPDF=0 MD_QPDF=1 DEBUG=0 SPINNER=0 VERBOSE=0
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
  grep -Fxq 'run_engine() {' "$artifact"
  grep -Fxq '} # run_engine' "$artifact"
  grep -Fxq 'unpack_resources() {' "$artifact"
  [[ "$(tail -n1 "$artifact")" == 'run_engine "$@"' ]]
  # El motor queda accesible antes de los recursos textuales.
  motor_line=$(grep -nFx 'run_engine() {' "$artifact" | cut -d: -f1)
  resources_line=$(grep -nFx 'unpack_resources() {' "$artifact" | cut -d: -f1)
  pipeline_line=$(grep -nFx 'run_pipeline() {' "$artifact" | cut -d: -f1)
  [[ "$motor_line" -lt "$resources_line" && "$resources_line" -lt "$pipeline_line" ]]
  # La secuencia de pasos de distribución coincide con la del fuente.
  cmp <(grep '^run_step ' "$repo/$script") <(grep '^run_step ' "$artifact")
  [[ "$(grep -c '^pipeline_start$' "$artifact")" == 1 ]]
  [[ "$(grep -c '^#!/usr/bin/env bash$' "$artifact")" == 1 ]]
  if grep -Eq '^cat > "[$]resource_dir/[^"]+\.sh"|^bash "[$]resource_dir/|^source "[$]SCRIPT_DIR/bash/' "$artifact"; then
    echo "Bash materializado como recurso en $script" >&2; exit 1
  fi
  if [[ "$script" == md2pdf_v5.sh ]]; then
    grep -Fxq 'render_template() {' "$artifact"
  fi
  # Una salida prematura sin entrada no necesita ningún temporal.
  rc_single=0 rc_module=0
  MD_TMP_ROOT="$tmp/fallo-$script" "$artifact" > "$tmp/$script.failure" 2>&1 || rc_single=$?
  "$repo/$script" >/dev/null 2>&1 || rc_module=$?
  [[ "$rc_single" -ne 0 && "$rc_single" == "$rc_module" ]]
  [[ ! -e "$tmp/fallo-$script" ]]
done
printf '# Prueba autónoma\n\nTexto de prueba autocontenido.\n\n```java\n// JAVA\nint x = 1;\n```\n' > "$tmp/prueba.md"
if [[ -f "$repo/lua/ansi-art.lua" ]]; then
  printf '\n```{.ascii-art .old-terminal}\n\033[37;44mANSI42\033[0m\n```\n' >> "$tmp/prueba.md"
  export MD_CODE_COPY=1
fi

# Una fórmula inline y una display fuerzan el camino real MathML/PDF/SVG.
cat >> "$tmp/prueba.md" <<'EOF'

Fórmula inline: $x^2+y^2=z^2$.

$$\frac{1}{2}+\sqrt{3}$$

Código postal: [[_____]]
EOF

cd "$tmp/isolated space"
# Ejecutar desde fuera del checkout, sin hojas CSS ni Lua junto al artefacto.
# Cada ejecución con DEBUG=1 debe tener una única carpeta raíz, que contiene
# el log, los productos intermedios y sólo los recursos de su motor.
check_layout() {
  local script="$1" root="$2" work resource module
  local -a dirs lua_expected
  mapfile -t dirs < <(find "$root" -mindepth 1 -maxdepth 1 -type d)
  [[ "${#dirs[@]}" == 1 ]]
  work="${dirs[0]}"
  [[ "${work##*/}" != md2pdf-standalone-* && -f "$work/pipeline.log" ]]
  resource="$work/resources"
  [[ -f "$resource/LICENSE" && -f "$resource/NOTICE.md" ]]
  case "$script" in
    md2pdf_v3.sh)
      lua_expected=(ansi-art.lua chromium-code.lua)
      [[ -f "$resource/md2pdf-chromium.css" && -f "$work/md2pdf-chromium.css" ]]
      [[ ! -e "$resource/latex" && ! -e "$resource/md2epub.css" && ! -e "$resource/fonts" && ! -e "$resource/md2epub-math.js" ]]
      ;;
    md2pdf_v5.sh)
      lua_expected=(ansi-art.lua codecopy.lua filter.lua formfield.lua fxlib.lua gridwrap.lua linkcopy.lua tablefx.lua ttfglyph.lua)
      [[ -f "$resource/latex/preamble.tex.in" && -f "$work/preamble-md2pdf.tex" ]]
      [[ ! -e "$resource/md2pdf-chromium.css" && ! -e "$resource/md2epub.css" && ! -e "$resource/fonts" && ! -e "$resource/md2epub-math.js" ]]
      ;;
    md2epub.sh)
      lua_expected=(ansi-art.lua chromium-code.lua epub.lua)
      [[ -f "$resource/md2epub.css" && -f "$resource/md2epub-subset.py" && -d "$resource/fonts/licenses" ]]
      [[ -f "$work/md2epub.css" && ! -e "$resource/latex" ]]
      cmp "$resource/md2epub-math.js" "$repo/md2epub-math.js"
      [[ -s "$work/math-pages.pdf" && -s "$work/images/f0.svg" && -s "$work/images/f1.svg" ]]
      grep -Fq '2 fórmulas con respaldo en el HTML' "$work/pipeline.log"
      ;;
  esac
  cmp <(printf '%s\n' "${lua_expected[@]}") <(find "$resource/lua" -maxdepth 1 -type f -printf '%f\n' | sort)
  for module in "${lua_expected[@]}"; do cmp "$resource/lua/$module" "$repo/lua/$module"; done
  [[ -z "$(find "$work" -name 'md2pdf-standalone-*' -o -name '*.sh')" ]]
  printf 'OK: un único temporal y recursos propios de %s\n' "$script"
}
for engine in md2pdf_v3.sh md2pdf_v5.sh md2epub.sh; do
  case "$engine" in
    md2pdf_v3.sh) result=single-v3.pdf ;;
    md2pdf_v5.sh) result=single-v5.pdf ;;
    md2epub.sh) result=single.epub ;;
  esac
  root="$tmp/debug-$engine"
  DEBUG=1 MD_TMP_ROOT="$root" "./$engine" "$tmp/prueba.md" "$tmp/$result" > "$tmp/$engine.debug" 2>&1 || { cat "$tmp/$engine.debug"; exit 1; }
  check_layout "$engine" "$root"
  [[ "$(grep -ic 'temporales conservados en:' "$tmp/$engine.debug")" == 1 ]]
  [[ "$(grep -ic 'log completo:' "$tmp/$engine.debug")" == 1 ]]
  # Error posterior a la creación: se conserva el único temporal incluso con DEBUG=0.
  root="$tmp/error-$engine"
  if DEBUG=0 MD_TMP_ROOT="$root" MD2PDF_LUA_DIR="$tmp/no-existe" "./$engine" "$tmp/prueba.md" "$tmp/fallo-$result" > "$tmp/$engine.error" 2>&1; then
    echo "La ruta Lua inexistente no provocó error: $engine" >&2; exit 1
  fi
  [[ "$(find "$root" -mindepth 1 -maxdepth 1 -type d | wc -l)" == 1 ]]
  [[ "$(find "$root" -name pipeline.log | wc -l)" == 1 ]]
  [[ "$(grep -ic 'temporales conservados en:' "$tmp/$engine.error")" == 1 ]]
  # DEBUG=0 correcto: elimina todo el directorio, incluidos los recursos.
  "./$engine" "$tmp/prueba.md" "$tmp/clean-$result"
done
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
# [[_____]] es en v5 un campo de formulario de cinco caracteres, sin NeedAppearances.
for f in "$tmp/single-v5.pdf" "$tmp/module-v5.pdf"; do
  qpdf --qdf --object-streams=disable "$f" "$f.qdf"
  [[ "$(grep -ac '/Subtype /Widget' "$f.qdf")" == 1 ]]
  grep -aq '/MaxLen 5$' "$f.qdf"
  if grep -aq '/NeedAppearances' "$f.qdf"; then
    echo 'El formulario no debe pedir apariencias al visor' >&2; exit 1
  fi
done
echo 'OK: campo de formulario en v5'
for f in "$tmp/single.epub" "$tmp/module.epub"; do
  unzip -tq "$f"
  unzip -p "$f" EPUB/text/ch001.xhtml | grep -F 'Texto de prueba autocontenido.'
  for l in "$repo"/fonts/licenses/*.txt; do
    cmp <(unzip -p "$f" "EPUB/licenses/${l##*/}") "$l"
  done
  unzip -Z1 "$f" | grep '^EPUB/fonts/'
  # Dos fórmulas y dos imágenes SVG reales, sin extensiones .svgz espurias.
  [[ "$(unzip -p "$f" EPUB/text/ch001.xhtml | grep -o '<math ' | wc -l)" == 2 ]]
  [[ "$(unzip -p "$f" EPUB/text/ch001.xhtml | grep -o 'class="md-fb[^"]*"' | wc -l)" == 2 ]]
  [[ "$(unzip -Z1 "$f" | grep -Ec '^EPUB/media/.*\.svg$')" == 2 ]]
  for svg in $(unzip -Z1 "$f" | grep -E '^EPUB/media/.*\.svg$'); do
    unzip -p "$f" "$svg" | grep -F '<svg ' >/dev/null
  done
done
MD_EPUB_MATH_SVG=0 CHROMIUM=inexistente ./md2epub.sh "$tmp/prueba.md" "$tmp/mathml-only.epub"
[[ "$(unzip -p "$tmp/mathml-only.epub" EPUB/text/ch001.xhtml | grep -o '<math ' | wc -l)" == 2 ]]
if unzip -Z1 "$tmp/mathml-only.epub" | grep -Eq '^EPUB/media/.*\.svgz?$'; then
  echo 'El respaldo SVG desactivado no debe generar imágenes' >&2; exit 1
fi
echo 'OK: MathML y respaldo SVG autónomos, modo sólo MathML y licencias'
printf '%s\n' '# Fórmula inválida' '' 'Antes $\noexiste{x}$ después.' > "$tmp/mal.md"
for engine in md2pdf_v3.sh md2epub.sh; do
  root="$tmp/math-error-$engine"
  out="$tmp/math-error-$engine"
  [[ "$engine" != md2pdf_v3.sh ]] || out+=.pdf
  [[ "$engine" != md2epub.sh ]] || out+=.epub
  if MD_EPUB_MATH_SVG=0 DEBUG=0 MD_TMP_ROOT="$root" "./$engine" "$tmp/mal.md" "$out" > "$tmp/math-error.log" 2>&1; then
    echo "La fórmula inválida no detuvo $engine" >&2; exit 1
  fi
  grep -F 'fórmulas sin convertir; no se publica' "$tmp/math-error.log"
  [[ ! -e "$out" && "$(find "$root" -name pipeline.log | wc -l)" == 1 ]]
done
# Un carácter que ninguna fuente dibuja (uso privado) detiene la publicación. En
# v5 va junto a otro del respaldo: así LuaLaTeX termina bien y actúa el control.
# En octal: con LC_ALL=C, printf no convierte \\u.
printf '# Símbolo ausente\n\nAntes \342\226\223 A\363\260\200\201B después.\n' > "$tmp/hueco.md"
for engine in md2pdf_v3.sh md2pdf_v5.sh; do
  out="$tmp/hueco-$engine.pdf"; log="$tmp/hueco-$engine.log"
  if DEBUG=0 MD_TMP_ROOT="$tmp/hueco-$engine" "./$engine" "$tmp/hueco.md" "$out" > "$log" 2>&1; then
    echo "Se publicó un PDF incompleto con $engine" >&2; exit 1
  fi
  grep -F 'U+F0001 (línea 3)' "$log" || { cat "$log"; exit 1; }
  grep -F 'PDF no publicado' "$log"
  [[ ! -e "$out" ]]
done
echo 'OK: un símbolo sin dibujo no se publica en silencio'
# Los controles previos a publicar deben conservar el PDF de diagnóstico,
# incluso con DEBUG=0. Simulamos sólo la respuesta del inspector/validador:
# los PDF se generan de verdad y los motores siguen usando sus fuentes.
mkdir -p "$tmp/inspectores"
real_pdffonts="$(command -v pdffonts)"
export real_pdffonts
cat > "$tmp/inspectores/pdffonts" <<'EOF'
#!/usr/bin/env bash
"$real_pdffonts" "$@" || exit $?
echo 'NoEsFuenteDelProyecto TrueType WinAnsi yes yes yes 999 0'
EOF
cat > "$tmp/inspectores/verapdf" <<'EOF'
#!/usr/bin/env bash
[[ -s "${@: -1}" ]] || exit 2
cat <<'XML'
<report><validationReport jobEndStatus="normal" isCompliant="false">
<rule clause="6.2.11.8" testNumber="1" status="failed" failedChecks="1"><description>Glyph .notdef de prueba</description></rule>
</validationReport></report>
XML
# Un lanzador que devuelve éxito incorrectamente no debe permitir publicar.
exit 0
EOF
chmod +x "$tmp/inspectores/"*
for variant in single module; do
  scripts="$tmp/isolated space"
  css_env=()
  if [[ "$variant" == module ]]; then
    scripts="$repo"
    css_env=(MD_CHROMIUM_CSS_SOURCE="$repo/md2pdf-chromium.css")
  fi
  for version in v3 v5; do
    root="$tmp/rechazo-$variant-$version"
    out="$tmp/rechazo-$variant-$version.pdf"
    log="$tmp/rechazo-$variant-$version.log"
    if [[ "$version" == v3 ]]; then
      if env "${css_env[@]}" PATH="$tmp/inspectores:$PATH" MD_TMP_ROOT="$root" DEBUG=0 "$scripts/md2pdf_v3.sh" "$tmp/prueba.md" "$out" > "$log" 2>&1; then
        echo 'Se publicó un PDF con fuente ajena' >&2; exit 1
      fi
      grep -F 'NoEsFuenteDelProyecto' "$log" || { cat "$log"; exit 1; }
      [[ "$(find "$root" -name fonts-unexpected.txt | wc -l)" == 1 ]]
    else
      if MD_VERAPDF=1 VERAPDF="$tmp/inspectores/verapdf" MD_TMP_ROOT="$root" DEBUG=0 "$scripts/md2pdf_v5.sh" "$tmp/prueba.md" "$out" > "$log" 2>&1; then
        echo 'Se publicó un PDF no conforme pese al XML negativo' >&2; exit 1
      fi
      grep -F 'Glyph .notdef de prueba' "$log" || { cat "$log"; exit 1; }
      [[ "$(find "$root" -name verapdf.xml | wc -l)" == 1 ]]
    fi
    grep -F 'PDF no publicado' "$log"
    [[ ! -e "$out" && "$(find "$root" -mindepth 1 -maxdepth 1 -type d | wc -l)" == 1 ]]
    [[ "$(find "$root" -name pipeline.log | wc -l)" == 1 ]]
    [[ "$(find "$root" -name '*.pdf' -type f | wc -l)" -ge 1 ]]
    echo "OK: $variant $version rechaza fallo de validación y conserva diagnóstico"
  done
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
if find "$MD_TMP_ROOT" -mindepth 1 -maxdepth 1 | grep -q .; then
  echo 'Quedaron recursos autocontenidos tras terminar' >&2; exit 1
fi
(cd "$repo" && bash test_tools/notas.sh)
echo 'OK: módulos y tres scripts autónomos, PDF visualmente idéntico, EPUB y licencias correctos'
