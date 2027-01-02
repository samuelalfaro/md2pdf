# Bash común de md2pdf: la secuencia declara pasos, el motor configura los opcionales.
declare -A STEP_ENABLED=()

pipeline_start() {
  STEP_TOTAL_SECONDS=0
  PIPELINE_START_SECONDS=$SECONDS
}

# Las funciones se ejecutan en un subproceso; comparten resultados por ficheros.
run_step() {
  local label="$1"; shift
  [[ "${STEP_ENABLED[$1]:-1}" == 1 ]] || return 0
  local start=$SECONDS elapsed status pid i spinner_char
  local spinner='◐◒◑◓' spinner_len=4
  {
    echo
    echo "===== $label ====="
    date '+Inicio: %Y-%m-%d %H:%M:%S'
  } >> "$LOG_FILE"
  start=$SECONDS
  if [[ "$VERBOSE" -eq 1 ]]; then
    echo "▷ $label"
    set +e
    "$@" 2>&1 | tee -a "$LOG_FILE"
    status=${PIPESTATUS[0]}
    set -e
  else
    "$@" >> "$LOG_FILE" 2>&1 &
    pid=$!; i=0
    if [[ "$SPINNER" -eq 1 && -t 1 ]]; then
      while kill -0 "$pid" 2>/dev/null; do
        spinner_char="${spinner:$((i % spinner_len)):1}"
        printf '\r %s %s... %ss' "$spinner_char" "$label" "$((SECONDS-start))"
        ((i+=1)); sleep 0.2
      done
    else
      printf '… %s...\n' "$label"
    fi
    if wait "$pid"; then status=0; else status=$?; fi
    [[ "$SPINNER" -ne 1 || ! -t 1 ]] || printf '\r'
  fi
  elapsed=$((SECONDS-start))
  STEP_TOTAL_SECONDS=$((STEP_TOTAL_SECONDS+elapsed))
  if [[ "$status" -ne 0 ]]; then
    echo "❌ $label falló en ${elapsed}s. Código: $status" >&2
    echo "Log: $LOG_FILE" >&2
    # Un paso puede explicar su fallo definiendo <función>_failure; si no existe
    # o devuelve error, se muestran las últimas líneas del log.
    if declare -F "${1}_failure" >/dev/null && "${1}_failure" >&2; then :
    else tail -n 100 "$LOG_FILE" >&2 || true; fi
    return "$status"
  fi
  echo "✅ $label en ${elapsed}s"
}

# Pandoc no falla ante una fórmula que no entiende: avisa en el log y la deja
# como TeX literal. Devuelve 1 (tras listarlas) si hay alguna, como haría LuaLaTeX.
report_math_failures() {
  local found
  found="$(sed -n 's/^\[WARNING\] Could not convert TeX math \(.*\), rendering as TeX:$/\1/p' "$LOG_FILE")"
  [[ -n "$found" ]] || return 0
  {
    echo "⚠️  Pandoc no pudo convertir $(wc -l <<< "$found") fórmula(s); aparecen como TeX literal en el resultado:"
    sed 's/^/     /' <<< "$found"
    echo "   Detalle en el log: $LOG_FILE"
  } >&2
  return 1
}

# Corta el pipeline antes de publicar. El fichero generado queda en el
# directorio temporal para poder revisarlo. $1: qué es ("PDF"), $2: su ruta.
stop_on_math_failures() {
  report_math_failures && return 0
  echo "🕑 Tiempo total: $((SECONDS-PIPELINE_START_SECONDS))s"
  echo "❌ $1 generado con fórmulas sin convertir; no se publica: $2" >&2
  exit 1
}

# Símbolos que ninguna fuente del proyecto dibuja: un código hexadecimal por línea
# en $1. Los muestra con su línea en el Markdown ($2); devuelve 1 si no hay ninguno.
report_missing_glyphs() {
  [[ -s "$1" ]] || return 1
  MD_SRC="$2" perl -Mutf8 -CS -e '
    my @codes = map { chomp; $_ } <STDIN>;
    open my $s, "<:encoding(UTF-8)", $ENV{MD_SRC}; my @md = <$s>;
    printf "⚠️  %d símbolo%s sin dibujo en las fuentes del proyecto; en el resultado faltaría%s:\n",
      scalar @codes, @codes == 1 ? "" : "s", @codes == 1 ? "" : "n";
    for my $code (@codes) {
      my $c = chr hex $code;
      my @at = grep { index($md[$_], $c) >= 0 } 0 .. $#md;
      my $where = @at ? "línea " . join(", ", map { $_ + 1 } @at[0 .. ($#at < 4 ? $#at : 4)]) . (@at > 5 ? "..." : "")
                      : "no está escrito tal cual: lo pone una fórmula o la plantilla";
      printf "     %s U+%s (%s)\n", $c =~ /\p{Graph}/ && $c !~ /\p{Co}/ ? $c : "·", $code, $where;
    }
  ' < "$1"
}
