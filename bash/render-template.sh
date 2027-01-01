# Sustitución literal y de una única pasada. No evalúa shell ni TeX.
# Una plantilla contiene @@NOMBRE@@, y los valores son variables de Bash.
render_template() {
  local line rest token name prefix
  local pattern='@@([A-Za-z_][A-Za-z0-9_]*)@@'
  while IFS= read -r line || [[ -n "$line" ]]; do
    rest="$line"
    while [[ "$rest" =~ $pattern ]]; do
      token="${BASH_REMATCH[0]}"
      name="${BASH_REMATCH[1]}"
      if [[ ! -v "$name" ]]; then
        printf '❌ Variable de plantilla no definida: %s\n' "$name" >&2
        return 1
      fi
      prefix="${rest%%"$token"*}"
      printf '%s%s' "$prefix" "${!name}"
      rest="${rest#*"$token"}"
    done
    printf '%s\n' "$rest"
  done < "${1:-/dev/stdin}"
}
