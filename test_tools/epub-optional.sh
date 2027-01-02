#!/usr/bin/env bash
# Ejecutar desde la raíz con las fuentes completas; no necesita Python.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export DEBUG=0 MD_TMP_ROOT="$tmp" MD_COLOR_EMOJI=0 SPINNER=0 VERBOSE=0
export MD_EPUBCHECK=0
export MD_CHROMIUM_CSS_SOURCE="$PWD/md2pdf-chromium.css"
export PYTHON_CALLED="$tmp/python-called"
cat > "$tmp/no-fonttools" <<'STUB'
#!/usr/bin/env bash
touch "$PYTHON_CALLED"
[[ "$1" == -c ]] || exit 99
exit 1
STUB
chmod +x "$tmp/no-fonttools"
printf '# Hola mundo\n\nCafé, αβγ, 漢字.\n' > "$tmp/prueba.md"

check_full() {
  local epub="$1" entry font count=0
  unzip -tq "$epub"
  while IFS= read -r entry; do
    font="${entry##*/}"
    cmp <(unzip -p "$epub" "$entry") "${MD_USER_FONTS_PATH:-${XDG_DATA_HOME:-$HOME/.local/share}/md2pdf/fonts}/$font"
    count=$((count+1))
  done < <(unzip -Z1 "$epub" | grep '^EPUB/fonts/.*\.ttf$')
  ((count > 0))
  echo "$count fuentes completas, idénticas a los originales: $epub"
}

MD_EPUB_SUBSET=0 PYTHON="$tmp/no-fonttools" ./md2epub.sh "$tmp/prueba.md" "$tmp/off.epub" > "$tmp/off.log" 2>&1
[[ ! -e "$PYTHON_CALLED" ]]
if grep -qi 'subconjunt' "$tmp/off.log"; then echo 'Se muestra un paso desactivado'; exit 1; fi
grep -q '^… HTML5 → EPUB 3' "$tmp/off.log"
grep -q '^✅ HTML5 → EPUB 3 en ' "$tmp/off.log"
check_full "$tmp/off.epub"

MD_EPUB_SUBSET=1 PYTHON="$tmp/python-inexistente" ./md2epub.sh "$tmp/prueba.md" "$tmp/no-python.epub" > "$tmp/no-python.log" 2>&1
grep -q 'Subconjuntado omitido: No encuentro' "$tmp/no-python.log"
if grep -q 'Subconjuntando fuentes' "$tmp/no-python.log"; then exit 1; fi
check_full "$tmp/no-python.epub"

MD_EPUB_SUBSET=1 PYTHON="$tmp/no-fonttools" ./md2epub.sh "$tmp/prueba.md" "$tmp/no-fonttools.epub" > "$tmp/no-fonttools.log" 2>&1
[[ -e "$PYTHON_CALLED" ]]
grep -q 'Subconjuntado omitido: No está disponible fontTools' "$tmp/no-fonttools.log"
if grep -q 'Subconjuntando fuentes' "$tmp/no-fonttools.log"; then exit 1; fi
check_full "$tmp/no-fonttools.epub"
