#!/usr/bin/env bash
# Genera los scripts monofichero de distribución desde los fuentes modulares.
# No empaqueta binarios, tipografías ni recursos gráficos externos.
set -euo pipefail
export LC_ALL=C
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
out="${1:-$repo/dist}"
[[ $# -le 1 ]] || { echo "Uso: $0 [directorio-de-salida]" >&2; exit 2; }
mkdir -p "$out"
out="$(cd "$out" && pwd)"
[[ "$out" != "$repo" ]] || { echo "No se pueden sobrescribir los scripts fuente" >&2; exit 2; }

# Los recursos son texto: se conservan legibles en here-docs literales.
emit_file() {
  local file="$1" marker
  marker="MD2PDF_PAYLOAD_${file//[^A-Za-z0-9]/_}_END"
  [[ -f "$repo/$file" ]] || { echo "Falta $file" >&2; return 1; }
  if grep -Fxq "$marker" "$repo/$file"; then
    echo "Delimitador en el contenido de $file" >&2; return 1
  fi
  # Los here-docs requieren salto final; no alterar silenciosamente una fuente.
  if [[ -s "$repo/$file" && "$(tail -c 1 "$repo/$file" | od -An -tu1 | tr -d '[:space:]')" != 10 ]]; then
    echo "Se requiere un salto de línea final en $file" >&2; return 1
  fi
  printf 'mkdir -p "$bundle/%s"\n' "$(dirname "$file")"
  printf 'cat > "$bundle/%s" <<\x27%s\x27\n' "$file" "$marker"
  cat "$repo/$file"
  printf '%s\n' "$marker"
}

build_one() {
  local engine="$1" temp f
  local -a files=("$engine" LICENSE NOTICE.md bash/pipeline.sh)
  case "$engine" in
    md2pdf_v5.sh)
      files+=(bash/render-template.sh latex/preamble.tex.in latex/header.tex.in latex/xmpdata.tex.in)
      ;;
    md2pdf_v3.sh|md2epub.sh)
      files+=(md2pdf-chromium.css md2pdf-monochrome.theme)
      ;;
  esac
  # Todos los módulos Lua disponibles son fuentes textuales; no se necesita
  # cambiar el constructor al incorporar un módulo nuevo.
  for f in "$repo"/lua/*.lua; do files+=("lua/${f##*/}"); done
  if [[ "$engine" == md2epub.sh ]]; then
    files+=(md2epub.css md2epub-subset.py)
    for f in "$repo"/fonts/licenses/*.txt; do files+=("fonts/licenses/${f##*/}"); done
  fi
  temp=$(mktemp "$out/.$engine-XXXXXXXX")
  {
    cat <<'RUNNER'
#!/usr/bin/env bash
# Distribución autocontenida generada por build_scripts.sh. No editar.
# Los motores y sus recursos se extraen a una carpeta temporal privada.
set -euo pipefail
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) root="${MD_TMP_ROOT:-/c/TMP}" ;;
  *) root="${MD_TMP_ROOT:-${TMPDIR:-/tmp}}" ;;
esac
mkdir -p "$root"
bundle=$(mktemp -d "${root%/}/md2pdf-standalone-XXXXXXXX")
bundle="$(cd "$bundle" && pwd)"
finish_bundle() {
  local rc=$?
  if [[ "${DEBUG:-1}" == 0 && "$rc" == 0 ]]; then
    rm -rf -- "$bundle"
  else
    printf '\nRecursos autocontenidos conservados en: %s\n' "$bundle"
  fi
}
trap finish_bundle EXIT
RUNNER
    for f in "${files[@]}"; do emit_file "$f" || { rm -f -- "$temp"; return 1; }; done
    cat <<'RUNNER'
# Todo el trabajo del motor queda debajo de la misma raíz temporal.
export MD_TMP_ROOT="$bundle"
RUNNER
    if [[ "$engine" == md2pdf_v3.sh || "$engine" == md2epub.sh ]]; then
      printf '%s\n' 'export MD_CHROMIUM_CSS_SOURCE="${MD_CHROMIUM_CSS_SOURCE:-$bundle/md2pdf-chromium.css}"'
    fi
    printf 'bash "$bundle/%s" "$@"\n' "$engine"
  } > "$temp"
  bash -n "$temp" || { rm -f -- "$temp"; return 1; }
  chmod 755 "$temp"
  mv -f -- "$temp" "$out/$engine"
  printf '🆗 %s (%s bytes)\n' "$out/$engine" "$(wc -c < "$out/$engine")"
}

for engine in md2epub.sh md2pdf_v3.sh md2pdf_v5.sh; do build_one "$engine"; done
