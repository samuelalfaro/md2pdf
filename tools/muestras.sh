#!/usr/bin/env bash
# Genera las muestras de una versión: cada documento de tests/ con v5, v3 y EPUB.
#
#   tools/muestras.sh DESTINO
#
# Necesita los programas de los tres scripts y las fuentes (fonts/get-fonts.sh).
# Si alguna falla, sigue con las demás, las enumera al final y devuelve 1.
set -euo pipefail
(( $# == 1 )) || { echo "Uso: $0 DESTINO" >&2; exit 2; }
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$1"
out="$(cd "$1" && pwd)"
log="$(mktemp)"; trap 'rm -f "$log"' EXIT
export DEBUG="${DEBUG:-0}" SPINNER=0
export MD_CHROMIUM_CSS_SOURCE="${MD_CHROMIUM_CSS_SOURCE:-$repo/md2pdf-chromium.css}"
made=0 failed=()

# muestra RESULTADO DOCUMENTO SCRIPT [VARIABLE=VALOR...]
muestra() {
  local result="$1" source="$repo/tests/$2.md" script="$repo/$3"; shift 3
  if env "$@" "$script" "$source" "$out/$result" > "$log" 2>&1 && [[ -s "$out/$result" ]]; then
    made=$((made+1)); echo "✓ $result"
  else
    failed+=("$result"); echo "❌ $result"; sed 's/^/   /' "$log"
  fi
}

for source in "$repo"/tests/*.md; do
  name="$(basename "$source" .md)"
  # README describe la carpeta; FormulasErrores debe fallar.
  case "$name" in README|FormulasErrores) continue ;; esac
  muestra "${name}_v5.pdf" "$name" md2pdf_v5.sh
  # Los campos de formulario son exclusivos de v5.
  [[ "$name" != Formulario ]] || continue
  muestra "${name}_v3.pdf" "$name" md2pdf_v3.sh
  muestra "${name}.epub" "$name" md2epub.sh
done
# PDF/A-1b, y la copia de código activada.
for name in UTF-8-demo enlaces_stress CopiaCodigo Formulario; do
  muestra "${name}_v5_A1b.pdf" "$name" md2pdf_v5.sh PDF_A_STANDARD=a-1b
done
muestra CopiaCodigo_v5_ON.pdf CopiaCodigo md2pdf_v5.sh MD_CODE_COPY=1
muestra CopiaCodigo_v5_A1b_ON.pdf CopiaCodigo md2pdf_v5.sh MD_CODE_COPY=1 PDF_A_STANDARD=a-1b

echo "Muestras en $out: $made generadas, ${#failed[@]} con fallos"
if (( ${#failed[@]} )); then printf '  %s\n' "${failed[@]}"; exit 1; fi
