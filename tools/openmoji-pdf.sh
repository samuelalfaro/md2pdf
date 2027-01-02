#!/usr/bin/env bash
# Convierte los SVG en color de OpenMoji a PDF vectoriales, en RGB y en CMYK, y los
# empaqueta para adjuntarlos a una release. fonts/get-fonts.sh descarga el RGB.
#
#   tools/openmoji-pdf.sh DESTINO
#
# Necesita: rsvg-convert, qpdf (con fix-qdf), perl, curl, zip y unzip.
# Solo hay que repetirlo al cambiar de versión de OpenMoji: los dibujos son colores planos y
# cada uno debe estar en openmoji-cmyk.txt; si aparece uno nuevo, el script para y lo dice.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
version=17.0.0
url="https://github.com/hfg-gmuend/openmoji/releases/download/$version/openmoji-svg-color.zip"
sha=59b0cd9f6fe033818fc02585cea42bea9fba5d68a4d3a3639bfe5d5cc3805689
[[ $# == 1 ]] || { echo "Uso: $0 DESTINO" >&2; exit 2; }
for cmd in rsvg-convert qpdf fix-qdf perl curl zip unzip; do
  command -v "$cmd" >/dev/null || { echo "Falta $cmd" >&2; exit 2; }
done
mkdir -p "$1"; out="$(cd "$1" && pwd)"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
mkdir "$work/svg" "$work/rgb" "$work/cmyk"
# Fecha fija: la misma entrada produce los mismos zip.
export LC_ALL=C TZ=UTC SOURCE_DATE_EPOCH=1735689600 work PALETTE="$here/openmoji-cmyk.txt"

echo "↓ $url"
curl -fsSL --retry 3 -o "$work/svg.zip" "$url"
sha256sum -c --quiet <<< "$sha  $work/svg.zip"
unzip -q "$work/svg.zip" -d "$work/svg"

# Transparencia real (hay opacidades de 0.999, que son ruido). PDF/A-1 no la admite.
(cd "$work/svg" && grep -lE 'opacity[:=]"?0?\.([1-8]|0[1-9])' -- *.svg | sed 's/\.svg$//' || true) > "$work/transparentes.txt"

convert_one() {
  local name="$1" mode
  rsvg-convert -f pdf -o "$work/$name.base" "$work/svg/$name.svg"
  qpdf --qdf --object-streams=disable --no-original-object-ids "$work/$name.base" "$work/$name.qdf"
  for mode in rgb cmyk; do
    MODE="$mode" FLAT="$(grep -qxF "$name" "$work/transparentes.txt" && echo 0 || echo 1)" perl -0777 -pe '
      BEGIN {
        local $/ = "\n";
        open my $f, "<", $ENV{PALETTE} or die "$ENV{PALETTE}: $!\n";
        while (<$f>) { next if /^#/; my ($hex, @ink) = split; $ink{$hex} = join " ", map { $_ / 100 } @ink }
      }
      # Sin transparencia, el grupo de página sobra, y PDF/A-1 lo prohíbe.
      s{\n  /Group <<.*?\n  >>}{}s if $ENV{FLAT};
      if ($ENV{MODE} eq "cmyk") {
        s{/DeviceRGB}{/DeviceCMYK}g;
        s{(?<![\d.])([\d.]+)\s+([\d.]+)\s+([\d.]+)\s+(rg|RG)\b}{
          my $hex = sprintf "%02X%02X%02X", map { int($_ * 255 + .5) } $1, $2, $3;
          ($ink{$hex} // die "Color sin equivalencia CMYK: $hex\n") . ($4 eq "rg" ? " k" : " K")
        }ge;
      }
    ' "$work/$name.qdf" > "$work/$name.$mode"
    fix-qdf "$work/$name.$mode" > "$work/$name.$mode.fixed"
    qpdf --object-streams=generate --recompress-flate --compression-level=9 --deterministic-id \
      "$work/$name.$mode.fixed" "$work/$mode/$name.pdf"
  done
  rm "$work/$name".*
}
export -f convert_one
total="$(find "$work/svg" -name '*.svg' | wc -l)"
echo "Convirtiendo $total dibujos..."
find "$work/svg" -name '*.svg' -printf '%f\n' | sed 's/\.svg$//' |
  xargs -P "$(nproc)" -I{} bash -c 'set -euo pipefail; convert_one "$1"' _ {}

for mode in rgb cmyk; do
  dir="$work/$mode"
  [[ "$(find "$dir" -name '*.pdf' | wc -l)" == "$total" ]] || { echo "Faltan PDF en $mode" >&2; exit 1; }
  cp "$work/transparentes.txt" "$dir/"
  cp "$here/../fonts/licenses/OpenMoji-CC-BY-SA.txt" "$dir/LICENSE.txt"
  cat > "$dir/LEEME.txt" <<TXT
Dibujos en color de OpenMoji $version, convertidos de SVG a PDF (${mode^^}) para md2pdf.

Todos los emojis han sido diseñados por OpenMoji (https://openmoji.org), el proyecto de
emojis e iconos de código abierto. Licencia: CC BY-SA 4.0; texto completo en LICENSE.txt.
Cambios: conversión de formato$([[ "$mode" == rgb ]] || echo ' y de color, de RGB a CMYK para FOGRA39'). Estos PDF conservan la misma licencia.

transparentes.txt: dibujos con transparencia, no admitidos en PDF/A-1.
Generado con tools/openmoji-pdf.sh, de https://github.com/samuelalfaro/md2pdf
TXT
  find "$dir" -type f -exec touch -d "@$SOURCE_DATE_EPOCH" {} +
  rm -f "$out/openmoji-$version-$mode.zip"
  (cd "$dir" && find . -type f -printf '%P\n' | sort | zip -q -X -9 "$out/openmoji-$version-$mode.zip" -@)
done
(cd "$out" && sha256sum "openmoji-$version-rgb.zip" "openmoji-$version-cmyk.zip" | tee "openmoji-$version.sha256")
