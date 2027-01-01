# Inicialización y cierre de la distribución; se ensambla como Bash nativo.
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
