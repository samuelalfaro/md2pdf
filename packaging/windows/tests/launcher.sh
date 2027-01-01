#!/usr/bin/env bash
# Prueba portable del límite del lanzador. Simula cygpath y los ejecutables;
# no pretende simular un Windows real ni la generación de PDF.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo="$(cd "$here/../.." && pwd)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app="$tmp/Programa con espacios/bin"
data="$tmp/Configuración con espacios"
tools="$tmp/Herramientas con espacios"
fonts="$tmp/Fuentes prueba"
mkdir -p "$app/lua" "$data/config" "$tools" "$fonts"
cp "$here/launch.sh" "$app/"
cp "$repo/md2pdf-chromium.css" "$app/"
cat > "$tmp/uname" <<'STUB'
#!/usr/bin/env bash
echo MINGW64_NT-10.0
STUB
cat > "$tmp/cygpath" <<'STUB'
#!/usr/bin/env bash
realpath -m "${!#}"
STUB
chmod +x "$tmp/"{uname,cygpath}
for f in pandoc.exe lualatex.exe chrome.exe; do
  printf '#!/usr/bin/env bash\nexit 0\n' > "$tools/$f"
  chmod +x "$tools/$f"
done
for f in $(sed -nE 's/.*url\("fonts\/([^"]+)"\).*/\1/p' "$app/md2pdf-chromium.css" | sort -u); do
  [[ "$f" == OpenMoji-color-glyf_colr_0.ttf ]] || touch "$fonts/$f"
done
cat > "$data/config/tools.conf" <<CONF
PANDOC=$tools/pandoc.exe
LUALATEX=$tools/lualatex.exe
CHROMIUM=$tools/chrome.exe
QPDF=$tools/NO.exe
FONTS=$fonts
OPENMOJI=$tmp/no-pdfs
CONF
for engine in v3 v5; do
  cat > "$app/md2pdf_$engine.sh" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$1" "$2" "$MD_USER_FONTS_PATH" "$MD2PDF_LUA_DIR" "$MD_CHROMIUM_CSS_SOURCE" "$MD_TMP_ROOT" "$MD_COLOR_EMOJI"
printf 'QPDF=%s\n' "${MD_QPDF:-unset}"
exit 17
STUB
done
export PATH="$tmp:$PATH" MD2PDF_DATA_DIR="$data" LOCALAPPDATA="$tmp" TEMP="$tmp"
export MD_TMP_ROOT="$tmp/temporal con espacios"
bash "$app/launch.sh" doctor > "$tmp/doctor"
grep -q 'v3: recursos localizados' "$tmp/doctor"
grep -q 'v5: recursos localizados' "$tmp/doctor"
for engine in v3 v5; do
  rc=0
  bash "$app/launch.sh" "$engine" "$tmp/Apuntes de Álgebra.md" "$tmp/Salida ñ.pdf" > "$tmp/$engine" || rc=$?
  [[ $rc == 17 ]]
  grep -Fx "$tmp/Apuntes de Álgebra.md" "$tmp/$engine"
  grep -Fx "$tmp/Salida ñ.pdf" "$tmp/$engine"
  grep -Fx "$fonts" "$tmp/$engine"
  grep -Fx "$app/lua" "$tmp/$engine"
  grep -Fx "$MD_TMP_ROOT" "$tmp/$engine"
  grep -Fx 0 "$tmp/$engine"
done
grep -Fx QPDF=0 "$tmp/v3"
# La configuración no es ejecutable, aun si contiene sintaxis de shell.
printf 'FONTS=$(touch %s/no-ejecutar)\n' "$tmp" >> "$data/config/tools.conf"
rc=0
bash "$app/launch.sh" doctor > "$tmp/doctor-invalid" || rc=$?
[[ $rc == 2 && ! -e "$tmp/no-ejecutar" ]]
echo 'OK: diagnóstico, rutas con espacios y tildes, variables, fallos y datos no ejecutables'
