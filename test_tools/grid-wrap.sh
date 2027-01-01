#!/usr/bin/env bash
# Ejecutar desde la raíz de md2pdf. Verifica las cajas reales de LuaTeX,
# sin depender de fuentes, assets ni de la compilación PDF/A.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GRIDWRAP_LUA="$PWD/lua/gridwrap.lua"
cat > "$tmp/probe.tex" <<'TEX'
\newcount\MDWrapMore
\newdimen\MDWrapTextKern
\directlua{dofile("probe.lua")}
\bye
TEX
cat > "$tmp/probe.lua" <<'LUA'
local gridwrap = dofile(os.getenv("GRIDWRAP_LUA"))
local cell = 5 * 65536
local ncols, extra = 82, 8

-- Cada celda es una caja real. Un atributo recuerda su posición original
-- para comprobar que la partición no pierde ni desplaza celdas.
local attr = 123
local function check(name, indent, widths, expected)
  local head, tail
  for i, width in ipairs(widths) do
    local n = node.new("hlist")
    n.width = width * cell
    node.set_attribute(n, attr, i)
    if tail then
      head, tail = node.insert_after(head, tail, n)
    else
      head, tail = n, n
    end
  end
  tex.box[0] = node.hpack(head)
  gridwrap.begin(0, ncols * cell, cell, indent, extra)
  for k, row in ipairs(expected) do
    gridwrap.next(2)
    local box = tex.box[2]
    local first, last, columns = nil, nil, 0
    for n in node.traverse(box.head) do
      local i = node.has_attribute(n, attr)
      first = first or i
      if last then assert(i == last + 1, name .. ": celda perdida") end
      last, columns = i, columns + n.width / cell
    end
    assert(first == row[1] and last == row[2],
      string.format("%s: celdas %s..%s (esperadas %d..%d)",
        name, tostring(first), tostring(last), row[1], row[2]))
    assert(columns == row[3] and box.width == columns * cell, name .. ": ancho")
    assert(tex.count.MDWrapMore == (k < #expected and 1 or 0), name .. ": continuacion")
    tex.box[2] = nil
  end
end

local function cells(n)
  local t = {}
  for i = 1, n do t[i] = 1 end
  return t
end

-- UTF-8-demo: 70 espacios + U+2589 en la columna 71.
check("UTF-8-demo", 70, cells(71), {{1,71,71}})
check("limite exacto", 81, cells(82), {{1,82,82}})
check("fila de espacios", 70, cells(70), {{1,70,70}})
-- Una linea realmente larga conserva el recorte anterior y la continuacion.
check("sangria larga", 70, cells(90), {{5,86,82},{87,90,4}})
check("sangria normal", 2, cells(90), {{1,82,82},{83,90,8}})
local wide = cells(81); wide[81] = 2
check("glifo ancho al limite", 80, wide, {{1,81,82}})
wide = cells(83); wide[82] = 2
check("glifo ancho no se parte", 0, wide, {{1,81,81},{82,83,3}})
texio.write_nl("term and log", "OK: sangria y particion por celdas")
LUA
(cd "$tmp"; "${LUATEX:-luatex}" -interaction=nonstopmode -halt-on-error probe.tex > probe.out || { cat probe.out; exit 1; })
grep -F 'OK: sangria y particion por celdas' "$tmp/probe.out"
