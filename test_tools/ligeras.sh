#!/usr/bin/env bash
# Comprobaciones rápidas para las pull request: solo necesitan Bash, Perl y Pandoc,
# sin LaTeX ni Chromium. Las completas están en standalone.sh.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT

while IFS= read -r f; do bash -n "$f"; done < <(git ls-files '*.sh')
while IFS= read -r f; do pandoc lua -e "assert(loadfile('$f'))"; done < <(git ls-files 'lua/*.lua')
echo 'OK: sintaxis de Bash y Lua'

./build_scripts.sh "$tmp/uno" > /dev/null
./build_scripts.sh "$tmp/dos" > /dev/null
diff -r "$tmp/uno" "$tmp/dos"
# Todo módulo Lua que exige un motor tiene que ir dentro de su versión autocontenida.
for script in md2pdf_v3.sh md2pdf_v5.sh md2epub.sh; do
  while IFS= read -r module; do
    grep -Eq "^cat > \"[$]resource_dir/lua/$module\"" "$tmp/uno/$script" ||
      { echo "Falta $module en dist/$script: añádelo a build_scripts.sh" >&2; exit 1; }
  done < <(grep -oE '[$]LUA_DIR/[a-z-]+\.lua' "$script" | sed 's#.*/##' | sort -u)
done
echo 'OK: scripts autocontenidos reproducibles y con sus módulos'

for t in old-terminal emoji-actualtext grid-pagination monocromo-grid v3-editorial; do
  bash "test_tools/$t.sh"
done
