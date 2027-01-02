#!/usr/bin/env bash
# Construcción reproducible de paquetes binarios Architecture: all.
# No instala dependencias, no requiere root, no descarga recursos.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/../.." && pwd)"
version=0.1.0~prototype1
out="$here/out"
resources=
usage() {
  echo "Uso: $0 [--version VERSIÓN-DEBIAN] [--out DIRECTORIO] [--resources DIRECTORIO]"
}
while (($#)); do
  case "$1" in
    --version|--out|--resources)
      (($# >= 2)) || { usage >&2; exit 2; }
      case "$1" in --version) version="$2";; --out) out="$2";; --resources) resources="$2";; esac
      shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
  esac
done
dpkg --validate-version "$version"
mkdir -p "$out"; out="$(cd "$out" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export LC_ALL=C.UTF-8
# Respeta SOURCE_DATE_EPOCH de quien construye; por defecto, última fecha
# del commit. No incluir archivos del árbol de trabajo ajenos a la distribución.
if [[ -z "${SOURCE_DATE_EPOCH:-}" ]]; then
  SOURCE_DATE_EPOCH="$(git -C "$repo" log -1 --format=%ct)" || {
    echo 'No se pudo leer la fecha del commit; define SOURCE_DATE_EPOCH' >&2
    exit 2
  }
fi
[[ "$SOURCE_DATE_EPOCH" =~ ^[0-9]+$ ]] || { echo 'SOURCE_DATE_EPOCH no válido' >&2; exit 2; }
export SOURCE_DATE_EPOCH
maintainer='md2pdf contributors <14237133+samuelalfaro@users.noreply.github.com>'
package_root() {
  mkdir -p "$tmp/$1/DEBIAN" "$tmp/$1/usr/share/doc/$1"
}
doc_code() {
  install -m 0644 "$repo/LICENSE" "$tmp/$1/usr/share/doc/$1/copyright"
  install -m 0644 "$repo/NOTICE.md" "$tmp/$1/usr/share/doc/$1/NOTICE.md"
  install -m 0644 "$here/README.md" "$tmp/$1/usr/share/doc/$1/README.md"
}
make_deb() {
  local name="$1" depends="$2" suggests="$3" desc="$4" root="$tmp/$1"
  local size
  size="$(du -sk "$root" | cut -f1)"
  {
    printf 'Package: %s\nVersion: %s\nArchitecture: all\n' "$name" "$version"
    printf 'Maintainer: %s\nSection: text\nPriority: optional\nInstalled-Size: %s\n' "$maintainer" "$size"
    [[ -z "$depends" ]] || printf 'Depends: %s\n' "$depends"
    [[ -z "$suggests" ]] || printf 'Suggests: %s\n' "$suggests"
    printf 'Homepage: https://github.com/samuelalfaro/md2pdf\nDescription: %s\n' "$desc"
    echo ' Markdown document generation with external engines managed by APT.'
  } > "$root/DEBIAN/control"
  # Sumas de comprobación de los archivos ordinarios del paquete.
  (cd "$root"; find usr -type f -print0 | sort -z | xargs -0 md5sum > DEBIAN/md5sums)
  # Normalizar timestamps, permisos y propietario del archivo Debian.
  find "$root" -print0 | xargs -0 touch -h -d "@$SOURCE_DATE_EPOCH"
  dpkg-deb --root-owner-group --build "$root" "$out/${name}_${version}_all.deb"
}
common=md2pdf-common
package_root "$common"; doc_code "$common"
r="$tmp/$common"
install -d "$r/usr/lib/md2pdf" "$r/usr/lib/md2pdf/bash" "$r/usr/share/md2pdf/lua"
install -m 0755 "$here/launch.sh" "$r/usr/lib/md2pdf/launch.sh"
install -m 0644 "$repo/bash/pipeline.sh" "$repo/bash/render-template.sh" "$r/usr/lib/md2pdf/bash/"
install -m 0644 "$repo/md2pdf-chromium.css" "$repo/md2pdf-monochrome.theme" "$r/usr/share/md2pdf/"
install -m 0644 "$repo/lua/"*.lua "$r/usr/share/md2pdf/lua/"
make_deb "$common" 'bash, coreutils, findutils, grep, sed, perl, pandoc (>= 3.1.11.1), poppler-utils' 'md2pdf-resources' 'Common scripts and styles for md2pdf'

# Los motores se pueden instalar por separado; no arrastrar Chromium a una
# imagen v5, ni TeX Live a una imagen v3.
package_root md2pdf-v3; doc_code md2pdf-v3
r="$tmp/md2pdf-v3"
install -d "$r/usr/bin" "$r/usr/lib/md2pdf"
install -m 0755 "$repo/md2pdf_v3.sh" "$r/usr/lib/md2pdf/"
ln -s ../lib/md2pdf/launch.sh "$r/usr/bin/md2pdf_v3"
ln -s ../lib/md2pdf/launch.sh "$r/usr/bin/md2pdf_v3.sh"
make_deb md2pdf-v3 "md2pdf-common (= $version), chromium, qpdf, fontconfig" 'md2pdf-resources' 'Markdown to PDF using Chromium'

package_root md2pdf-v5; doc_code md2pdf-v5
r="$tmp/md2pdf-v5"
install -d "$r/usr/bin" "$r/usr/lib/md2pdf" "$r/usr/lib/md2pdf/latex"
install -m 0755 "$repo/md2pdf_v5.sh" "$r/usr/lib/md2pdf/"
install -m 0644 "$repo/latex/header.tex.in" "$repo/latex/preamble.tex.in" "$repo/latex/xmpdata.tex.in" "$r/usr/lib/md2pdf/latex/"
for name in md2pdf md2pdf_v5 md2pdf_v5.sh; do
  ln -s ../lib/md2pdf/launch.sh "$r/usr/bin/$name"
done
make_deb md2pdf-v5 "md2pdf-common (= $version), texlive-luatex, texlive-latex-base, texlive-latex-recommended, texlive-latex-extra, texlive-pictures, texlive-fonts-recommended, texlive-lang-spanish, texlive-plain-generic, texlive-science, lmodern, qpdf" 'md2pdf-resources' 'Markdown to PDF/A using LuaLaTeX'

package_root md2pdf; doc_code md2pdf
make_deb md2pdf "md2pdf-v3 (= $version), md2pdf-v5 (= $version)" 'md2pdf-resources' 'Install both md2pdf PDF engines'

if [[ -n "$resources" ]]; then
  # Empaquetar exclusivamente recursos aportados por quien construye el
  # paquete, incluyendo licencias de los archivos exactos. Nunca descargar.
  [[ -d "$resources/fonts" && -d "$resources/licenses" ]] || { echo "Se requieren fonts/ y licenses/ en $resources" >&2; exit 2; }
  shopt -s nullglob
  licenses=("$resources/licenses/"*)
  (("${#licenses[@]}")) || { echo 'Faltan las licencias originales' >&2; exit 2; }
  # Comprobar repertorio de ficheros, sin exigir la cara COLRv0 opcional.
  while IFS= read -r f; do
    [[ "$f" == OpenMoji-color-glyf_colr_0.ttf ]] && continue
    [[ -f "$resources/fonts/$f" ]] || { echo "Falta $f" >&2; exit 2; }
  done < <(sed -nE 's/.*url\("fonts\/([^"]+)"\).*/\1/p' "$repo/md2pdf-chromium.css" | sort -u)
  package_root md2pdf-resources
  r="$tmp/md2pdf-resources"
  install -d "$r/usr/share/md2pdf/fonts" "$r/usr/share/doc/md2pdf-resources/licenses"
  while IFS= read -r f; do
    if [[ -f "$resources/fonts/$f" ]]; then
      install -m 0644 "$resources/fonts/$f" "$r/usr/share/md2pdf/fonts/"
    fi
  done < <(sed -nE 's/.*url\("fonts\/([^"]+)"\).*/\1/p' "$repo/md2pdf-chromium.css" | sort -u)
  # Copiar avisos sin seguir enlaces fuera de la carpeta de distribución.
  if find "$resources/licenses" -type l -print -quit | grep -q .; then
    echo 'Las licencias no deben ser enlaces simbólicos' >&2; exit 2
  fi
  cp -R "$resources/licenses/." "$r/usr/share/doc/md2pdf-resources/licenses/"
  install -m 0644 "$repo/NOTICE.md" "$r/usr/share/doc/md2pdf-resources/NOTICE.md"
  printf '%s\n' 'These third-party resources are NOT distributed under the project WTFPL.' \
    'See the exact original license texts in licenses/ and attribution in NOTICE.md.' > "$r/usr/share/doc/md2pdf-resources/copyright"
  pdfs=("$resources/openmoji-pdf-rgb/"*.pdf)
  if (("${#pdfs[@]}")); then
    install -d "$r/usr/share/md2pdf/openmoji-pdf-rgb"
    install -m 0644 "${pdfs[@]}" "$r/usr/share/md2pdf/openmoji-pdf-rgb/"
  fi
  make_deb md2pdf-resources '' '' 'Locally prepared third-party fonts and emoji assets for md2pdf'
fi
printf '\nPaquetes en %s\n' "$out"
