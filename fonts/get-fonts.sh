#!/usr/bin/env bash
# Descarga las fuentes de md2pdf (fonts.txt) a la carpeta donde las buscan los scripts.
#
#   fonts/get-fonts.sh [DESTINO]            descarga las que falten
#   fonts/get-fonts.sh --fijar [DESTINO]    guarda en SHA256SUMS las huellas de las que ya hay
#
# DESTINO: por defecto, MD_USER_FONTS_PATH o ~/.local/share/md2pdf/fonts.
# Nunca sobrescribe un fichero: si uno no coincide con su huella, avisa y lo deja como está.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
list="${MD_FONTS_LIST:-$here/fonts.txt}"
sums="${MD_FONTS_SUMS:-$here/SHA256SUMS}"

pin=0
if [[ "${1:-}" == --fijar ]]; then pin=1; shift; fi
dest="${1:-${MD_USER_FONTS_PATH:-${XDG_DATA_HOME:-$HOME/.local/share}/md2pdf/fonts}}"

mapfile -t entries < <(grep -v '^#' "$list" | sed 's/ *| */|/' | grep '|')
names=("${entries[@]%%|*}")

if (( pin )); then
  (cd "$dest" && sha256sum "${names[@]}") > "$sums.nuevo" || { rm -f "$sums.nuevo"; exit 1; }
  mv "$sums.nuevo" "$sums"
  echo "✓ Huellas de ${#names[@]} fuentes guardadas en $sums"
  exit 0
fi

work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
mkdir -p "$dest"

expected() { [[ ! -f "$sums" ]] || awk -v name="$1" '$2 == name { print $1 }' "$sums"; }
hash_of() { sha256sum "$1" | cut -d' ' -f1; }

# Deja en $work/ready el fichero $1 de la URL $2; los .zip se bajan una sola vez.
fetch() {
  local name="$1" url="$2" file="$work/${2##*/}"
  if [[ ! -f "$file" ]]; then
    echo "↓ $url"
    curl -fsSL --retry 3 -o "$file" "$url" || { rm -f "$file"; return 1; }
  fi
  if [[ "$file" == *.zip ]]; then
    unzip -p "$file" "*/$name" > "$work/ready" 2>/dev/null && [[ -s "$work/ready" ]]
  else
    cp "$file" "$work/ready"
  fi
}

new=0 kept=0 unpinned=0 bad=()
for entry in "${entries[@]}"; do
  name="${entry%%|*}"; url="${entry#*|}"; want="$(expected "$name")"
  if [[ -f "$dest/$name" ]]; then
    if [[ -n "$want" && "$(hash_of "$dest/$name")" != "$want" ]]; then
      bad+=("$name: el que ya tienes no es la versión esperada; no se ha tocado")
    else
      kept=$((kept+1))
    fi
    continue
  fi
  if ! fetch "$name" "$url"; then bad+=("$name: no se pudo obtener de $url"); continue; fi
  if [[ -z "$want" ]]; then
    unpinned=$((unpinned+1))
  elif [[ "$(hash_of "$work/ready")" != "$want" ]]; then
    bad+=("$name: lo descargado no coincide con su huella; no se instala"); continue
  fi
  mv "$work/ready" "$dest/$name"
  new=$((new+1))
done

echo "Fuentes en $dest: $new descargadas, $kept ya estaban"
(( unpinned == 0 )) || echo "⚠️  $unpinned sin huella en $sums: no se ha podido comprobar su contenido"
if (( ${#bad[@]} )); then
  printf '❌ %s\n' "${bad[@]}" >&2
  exit 1
fi
