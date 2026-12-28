-- gridwrap.lua: parte una fila de la rejilla de código en varias filas visuales.
--
-- La fila llega como una caja horizontal de celdas de ancho fijo (una por columna, o dos para los caracteres
-- anchos). Se corta por celdas, nunca dentro de una; la primera fila lleva el margen y las siguientes una sangría:
-- la marca de continuación queda en la columna del primer carácter que no es espacio de la línea, y el texto
-- continúa 8 celdas (configurable) más a la derecha.
--
-- Uso desde TeX:
--   \directlua{gridwrap.begin(caja, ancho_disponible_sp, ancho_celda_sp, sangria_celdas, extra_celdas)}
--   \directlua{gridwrap.next(caja_destino)}      deja en caja_destino la siguiente fila; \MDWrapMore dice si quedan más
-- Deja en \MDWrapMarkKern el hueco hasta la marca y en \MDWrapTextKern el hueco entre la marca y el texto.

local gridwrap = {}

local rows, idx, total = {}, 0, 0

function gridwrap.begin(boxnum, avail, cell, indent, extra)
  rows, idx, total = {}, 0, 0
  local box = tex.box[boxnum]
  local head = box and box.head
  local ncols = math.max(1, math.floor(avail / cell))
  -- Una sangría que no deja sitio al texto se recorta: se quitan celdas en blanco del principio (el texto
  -- copiado no cambia, lleva la línea entera).
  local room = math.max(0, ncols - 8 - extra)
  local cells = {}
  for n in node.traverse(head) do cells[#cells + 1] = n end
  if box then box.head = nil end
  if indent > room then
    for k = 1, indent - room do node.free(cells[k]) end
    table.move(cells, indent - room + 1, #cells, 1)
    for k = #cells, #cells - (indent - room) + 1, -1 do cells[k] = nil end
    indent = room
  end
  -- sangría de las filas siguientes, sin dejar menos de 8 columnas para el texto
  local cont = math.max(0, math.min(indent + extra, ncols - 8))
  local mark = math.max(0, math.min(indent, cont - 1))
  tex.setdimen("global", "MDWrapMarkKern", mark * cell)
  tex.setdimen("global", "MDWrapTextKern", math.max(0, cont - mark - 1) * cell)

  -- reparto por ancho acumulado; la primera fila tiene ncols columnas, las demás ncols - cont
  local limit, start = ncols * cell, 1
  local i, used = 1, 0
  local function flush(last)
    local list
    for k = start, last do
      local n = cells[k]
      n.next = nil
      list = list and node.insert_after(list, node.tail(list), n) or n
    end
    rows[#rows + 1] = node.hpack(list)
    start = last + 1
  end
  while i <= #cells do
    local w = cells[i].width
    if used + w > limit and i > start then
      flush(i - 1)
      limit, used = (ncols - cont) * cell, 0
    else
      used, i = used + w, i + 1
    end
  end
  if #cells == 0 then rows[1] = node.new("hlist") elseif start <= #cells then flush(#cells) end
  total = #rows
end

function gridwrap.next(boxnum)
  idx = idx + 1
  tex.setbox(boxnum, rows[idx])
  rows[idx] = nil
  tex.setcount("global", "MDWrapMore", idx < total and 1 or 0)
end

return gridwrap
