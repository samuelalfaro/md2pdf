#!/usr/bin/env bash
# Ejecutar en un Trixie de pruebas con los .deb ya instalados por APT.
# Fuentes sustitutas explícitas: probar motores y dependencias, no estética.
set -euo pipefail
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
fonts="$tmp/fuentes"
mkdir -p "$fonts"
base=/usr/share/fonts/truetype/dejavu
css=/usr/share/md2pdf/md2pdf-chromium.css
while IFS= read -r name; do
  case "$name" in
    OpenMoji-color-glyf_colr_0.ttf) continue ;;
    UbuntuMono-*) substitute="$base/DejaVuSansMono.ttf" ;;
    *) substitute="$base/DejaVuSans.ttf" ;;
  esac
  cp "$substitute" "$fonts/$name"
done < <(sed -nE 's/.*url\("fonts\/([^"]+)"\).*/\1/p' "$css" | sort -u)
# No mezclar esta copia de prueba con MD_USER_FONTS_PATH del usuario.
export MD_USER_FONTS_PATH="$fonts" MD_COLOR_EMOJI=0
export MD_TMP_ROOT="$tmp/temp" DEBUG=1 SPINNER=0
cat > "$tmp/prueba.md" <<'MD'
# Prueba de paquete Debian

Texto de prueba del paquete Debian.

```java
// JAVA
int x = 1;
```
MD
pandoc --version
md2pdf_v3 "$tmp/prueba.md" "$tmp/v3.pdf"
md2pdf "$tmp/prueba.md" "$tmp/v5.pdf"
for f in "$tmp/v3.pdf" "$tmp/v5.pdf"; do
  test -s "$f"
  qpdf --check "$f"
  pdftotext -layout "$f" "$f.txt"
  grep -F 'Texto de prueba del paquete Debian.' "$f.txt"
  pdffonts "$f"
done
pdfinfo -meta "$tmp/v5.pdf" > "$tmp/v5.xmp"
grep -q 'pdfaid:' "$tmp/v5.xmp"
echo 'OK: ambos motores ejecutados mediante paquetes instalados; metadatos PDF/A en v5'
