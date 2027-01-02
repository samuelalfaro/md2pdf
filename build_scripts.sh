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
  [[ "$file" != *.sh ]] || { echo "Un recurso no puede ser Bash: $file" >&2; return 1; }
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

# Sólo se sustituyen las declaraciones de ruta y source conocidas, de forma
# literal y comprobando su número. El resto del motor se copia sin cambios.
emit_engine() {
  local engine="$1" line
  local dirs=0 pipelines=0 templates=0 lua_dirs=0
  [[ "$(grep -Fxc '# --- Pipeline ---' "$repo/$engine")" == 1 ]] || {
    echo "Se requiere un único bloque Pipeline en $engine" >&2
    return 1
  }
  {
    IFS= read -r line && [[ "$line" == '#!/usr/bin/env bash' ]] || {
      echo "Falta el shebang Bash de $engine" >&2
      return 1
    }
    printf '\n# Motor: %s\n' "$engine"
    while IFS= read -r line || [[ -n "$line" ]]; do
      case "$line" in
        '# --- Pipeline ---') break ;;
        'SCRIPT_DIR="$(dirname "$SCRIPT_PATH")"'|'SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"')
          printf '%s\n' 'SCRIPT_DIR="$bundle"'
          ((dirs+=1))
          ;;
        'source "$SCRIPT_DIR/bash/pipeline.sh"')
          printf '\n%s\n' '# --- bash/pipeline.sh ---'
          cat "$repo/bash/pipeline.sh" || return 1
          printf '\n%s\n' '# --- fin de bash/pipeline.sh ---'
          ((pipelines+=1))
          ;;
        'source "$SCRIPT_DIR/bash/render-template.sh"')
          printf '\n%s\n' '# --- bash/render-template.sh ---'
          cat "$repo/bash/render-template.sh" || return 1
          printf '\n%s\n' '# --- fin de bash/render-template.sh ---'
          ((templates+=1))
          ;;
        'LUA_DIR="${MD2PDF_LUA_DIR:-$(dirname "$SCRIPT_PATH")/lua}"')
          printf '%s\n' 'LUA_DIR="${MD2PDF_LUA_DIR:-$SCRIPT_DIR/lua}"'
          ((lua_dirs+=1))
          ;;
        'source "$SCRIPT_DIR/bash/'*)
          echo "Módulo Bash no previsto en $engine: $line" >&2
          return 1
          ;;
        *) printf '%s\n' "$line" ;;
      esac
    done
  } < "$repo/$engine"
  local expected=0
  [[ "$engine" != md2pdf_v5.sh ]] || expected=1
  [[ "$dirs" == 1 && "$pipelines" == 1 && "$templates" == "$expected" && "$lua_dirs" == "$expected" ]] || {
    echo "Declaraciones de ensamblado incompletas o duplicadas en $engine" >&2
    return 1
  }
}

build_one() {
  local engine="$1" temp f
  local -a files=(LICENSE NOTICE.md)
  case "$engine" in
    md2pdf_v5.sh)
      files+=(latex/preamble.tex.in latex/header.tex.in latex/xmpdata.tex.in)
      ;;
    md2pdf_v3.sh|md2epub.sh)
      files+=(md2pdf-chromium.css md2pdf-monochrome.theme)
      ;;
  esac
  # Todos los módulos Lua disponibles son fuentes textuales; no se necesita
  # cambiar el constructor al incorporar un módulo nuevo.
  for f in "$repo"/lua/*.lua; do files+=("lua/${f##*/}"); done
  if [[ "$engine" == md2epub.sh ]]; then
    files+=(md2epub.css md2epub-subset.py md2epub-math.js)
    for f in "$repo"/fonts/licenses/*.txt; do files+=("fonts/licenses/${f##*/}"); done
  fi
  temp=$(mktemp "$out/.$engine-XXXXXXXX")
  {
    printf '%s\n' '#!/usr/bin/env bash' \
      "# $engine — distribución autocontenida."
    cat "$repo/bash/standalone.sh" || { rm -f -- "$temp"; return 1; }
    printf '\n%s\n' '# --- Motor Bash ---' \
      '# El subshell mantiene independiente el trap EXIT del motor.' \
      'run_engine() (' 'export MD_TMP_ROOT="$bundle"'
    if [[ "$engine" == md2pdf_v3.sh || "$engine" == md2epub.sh ]]; then
      printf '%s\n' 'export MD_CHROMIUM_CSS_SOURCE="${MD_CHROMIUM_CSS_SOURCE:-$bundle/md2pdf-chromium.css}"'
    fi
    emit_engine "$engine" || { rm -f -- "$temp"; return 1; }
    printf '%s\n' 'run_pipeline "$@"' ') # run_engine'
    printf '\n%s\n' '# --- Recursos de texto ---' 'unpack_resources() {'
    for f in "${files[@]}"; do emit_file "$f" || { rm -f -- "$temp"; return 1; }; done
    printf '%s\n' '} # unpack_resources' '' '# --- Pipeline ---' 'run_pipeline() {'
    sed '1,/^# --- Pipeline ---$/d' "$repo/$engine" || { rm -f -- "$temp"; return 1; }
    printf '%s\n' '} # run_pipeline' '' 'unpack_resources' 'run_engine "$@"'
  } > "$temp"
  bash -n "$temp" || { rm -f -- "$temp"; return 1; }
  chmod 755 "$temp"
  mv -f -- "$temp" "$out/$engine"
  printf '🆗 %s (%s bytes)\n' "$out/$engine" "$(wc -c < "$out/$engine")"
}

for engine in md2epub.sh md2pdf_v3.sh md2pdf_v5.sh; do build_one "$engine"; done
