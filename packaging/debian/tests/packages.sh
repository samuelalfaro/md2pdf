#!/usr/bin/env bash
# No instala paquetes ni necesita root. Comprueba los .deb y el lanzador
# extraído en un directorio con espacios sin modificar los motores reales.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export SOURCE_DATE_EPOCH=1700000000
"$here/build.sh" --out "$tmp/a"
"$here/build.sh" --out "$tmp/b"
mkdir -p "$tmp/raíz con espacios"
for p in "$tmp/a/"*.deb; do
  cmp "$p" "$tmp/b/$(basename "$p")"
  dpkg-deb -x "$p" "$tmp/raíz con espacios"
  dpkg-deb -f "$p" Architecture | grep -Fx all
done
prefix="$tmp/raíz con espacios/usr"
for name in md2pdf md2pdf_v3 md2pdf_v3.sh md2pdf_v5 md2pdf_v5.sh; do
  [[ -L "$prefix/bin/$name" && -x "$prefix/bin/$name" ]]
done
cmp "$prefix/share/md2pdf/md2pdf-chromium.css" "$repo/md2pdf-chromium.css"
cmp "$prefix/lib/md2pdf/md2pdf_v5.sh" "$repo/md2pdf_v5.sh"
# Las pruebas de enrutamiento sustituyen los puntos de entrada solo en la
# copia extraída; se verifica exactamente qué argumentos y rutas reciben.
for engine in v3 v5; do
  cat > "$prefix/lib/md2pdf/md2pdf_$engine.sh" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$1" "$2" "$MD_USER_FONTS_PATH" "$OPENMOJI_IMG_DIR" "$MD_CHROMIUM_CSS_SOURCE" "$MD2PDF_LUA_DIR" "$MD_COLOR_EMOJI"
exit 19
STUB
done
mkdir -p "$prefix/share/md2pdf/fonts" "$prefix/share/md2pdf/openmoji-pdf-rgb"
touch "$prefix/share/md2pdf/fonts/OpenMoji-color-glyf_colr_0.ttf"
touch "$prefix/share/md2pdf/openmoji-pdf-rgb/1F600.pdf"
export XDG_DATA_HOME="$tmp/datos personales"
for name in md2pdf_v3 md2pdf_v5 md2pdf; do
  rc=0
  "$prefix/bin/$name" 'Apuntes de Álgebra.md' 'Salida ñ.pdf' > "$tmp/$name.log" || rc=$?
  [[ $rc == 19 ]]
  grep -Fx 'Apuntes de Álgebra.md' "$tmp/$name.log"
  grep -Fx 'Salida ñ.pdf' "$tmp/$name.log"
  grep -Fx "$prefix/share/md2pdf/fonts" "$tmp/$name.log"
  grep -Fx "$prefix/share/md2pdf/lua" "$tmp/$name.log"
  grep -Fx "$prefix/share/md2pdf/md2pdf-chromium.css" "$tmp/$name.log"
  grep -Fx 1 "$tmp/$name.log"
done
rc=0
MD_COLOR_EMOJI=0 MD_USER_FONTS_PATH="$tmp/custom" MD2PDF_LUA_DIR="$tmp/lua custom" \
  "$prefix/bin/md2pdf_v5" a.md b.pdf > "$tmp/custom.log" || rc=$?
[[ $rc == 19 ]]
grep -Fx "$tmp/custom" "$tmp/custom.log"
grep -Fx "$tmp/lua custom" "$tmp/custom.log"
grep -Fx 0 "$tmp/custom.log"

# Recurso opcional: probar la estructura con archivos ficticios. El directorio
# de pruebas no se publica: no representa tipografías ni emojis reales.
mkdir -p "$tmp/fake/fonts" "$tmp/fake/openmoji-pdf-rgb" "$tmp/fake/licenses"
while IFS= read -r f; do touch "$tmp/fake/fonts/$f"; done < <(sed -nE 's/.*url\("fonts\/([^"]+)"\).*/\1/p' "$repo/md2pdf-chromium.css" | sort -u)
printf 'Licencia ficticia para prueba de empaquetado.\n' > "$tmp/fake/licenses/test.txt"
touch "$tmp/fake/openmoji-pdf-rgb/1F600.pdf"
"$here/build.sh" --out "$tmp/resources" --resources "$tmp/fake"
dpkg-deb -x "$tmp/resources/"md2pdf-resources*.deb "$tmp/r"
cmp "$tmp/fake/licenses/test.txt" "$tmp/r/usr/share/doc/md2pdf-resources/licenses/test.txt"
[[ -f "$tmp/r/usr/share/md2pdf/fonts/FiraSans-Book.ttf" && -f "$tmp/r/usr/share/md2pdf/openmoji-pdf-rgb/1F600.pdf" ]]
echo 'OK: paquetes reproducibles, lanzadores, recursos y configuración'
