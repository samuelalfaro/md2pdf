-- codecopy.lua: copia de bloques de código con Ctrl+A, Ctrl+C.
--
-- El código se dibuja como forma (fx "shape") y no es texto. Cada línea lógica lleva un "ancla" en el margen:
-- un glifo real y discreto, más el número de línea opcional, envueltos en un Span con /ActualText. Al copiar,
-- el visor sustituye el ancla por el texto de la línea. El texto se recoge de los glifos y espacios de la propia
-- línea, justo antes de partirla en líneas (pre_linebreak_filter), así que no depende de dónde caiga cada corte.
--
-- Uso desde TeX, dentro de \FancyVerbFormatLine:
--   \directlua{codecopy.line()}                    abre la línea lógica: sus nodos llevan su identificador
--   \directlua{codecopy.gutter_open()} ... \directlua{codecopy.gutter_close()}   envuelve número y ancla
-- fvextra compone cada línea dos veces (una de prueba), por eso los identificadores no son consecutivos y el
-- número de línea sale del contador FancyVerbLine, no de aquí.
--
-- El salto de línea: cada visor añade el suyo entre anclas. Una línea en blanco no tiene glifos, así que lleva
-- ancla propia con "\n" y la línea anterior también termina en "\n" (poppler y MuPDF dan así la copia exacta).

local codecopy = {}

local H, V, G = node.id("hlist"), node.id("vlist"), node.id("glyph")
local S, K, W, D = node.id("glue"), node.id("kern"), node.id("whatsit"), node.id("disc")
local literal = node.subtype("pdf_literal")
local late_lua = node.subtype("late_lua")

local attr_line = luatexbase.new_attribute("CodeCopyLine")
local texts, followed_by_blank, cells = {}, {}, {}
local next_id, previous, previous_blank = 0, nil, false
local color = "0.6"
local UNSET = -0x7FFFFFFF

local function hex16(s)
  local h = { "FEFF" }
  for _, cp in utf8.codes(s) do
    if cp >= 0x10000 then
      cp = cp - 0x10000
      h[#h + 1] = string.format("%04X%04X", 0xD800 + (cp >> 10), 0xDC00 + (cp & 0x3FF))
    else
      h[#h + 1] = string.format("%04X", cp)
    end
  end
  return table.concat(h)
end

local function fill(c) return c .. (select(2, c:gsub("%S+", "")) == 3 and " rg" or " g") end
function codecopy.color(c) color = c end

-- Abre una línea lógica. La celda es el ancho de un carácter de la fuente de código: un hueco de ese ancho
-- equivale a un espacio, un tabulador son varios.
function codecopy.line()
  next_id = next_id + 1
  cells[next_id] = font.getfont(font.current()).characters[48].width
  tex.attribute[attr_line] = next_id
end

local function emit(data)
  local w = node.new(W, literal)
  w.mode, w.data = 2, data
  node.write(w)
end

-- El número y el ancla no forman parte del texto de la línea
-- hex: texto ya codificado (UTF-16 BE con FEFF) cuando el llamador lo conoce, como las filas de la rejilla;
-- vacío: el texto se recoge de la línea en pre_linebreak_filter y se resuelve al volcar la página.
function codecopy.gutter_open(hex)
  if hex and hex ~= "" then
    emit("/Span << /ActualText <" .. hex .. "> >> BDC " .. fill(color))
    return
  end
  local id = tex.attribute[attr_line]
  tex.attribute[attr_line] = UNSET
  local w = node.new(W, late_lua)
  w.data = function()
    local at = (texts[id] or "") .. (followed_by_blank[id] and "\n" or "")
    pdf.print("direct", "/Span << /ActualText <" .. hex16(at) .. "> >> BDC " .. fill(color))
  end
  node.write(w)
end

function codecopy.gutter_close() emit("0 g EMC") end

-- Sin ancla (código como texto) solo se tiñen los números de línea, que van como forma y no se copian.
function codecopy.tint() emit(fill(color)) end
function codecopy.untint() emit("0 g") end

-- Recoge el texto de cada línea lógica antes de partirla. Los espacios son huecos (glue o kern) sin glifo.
local function has_glyph(list)
  for n in node.traverse(list) do
    if n.id == G or ((n.id == H or n.id == V) and n.list and has_glyph(n.list)) then return true end
  end
  return false
end

local function collect(head)
  local seen = {}
  local function walk(list)
    for n in node.traverse(list) do
      local id = node.has_attribute(n, attr_line)
      if id and id ~= UNSET then
        seen[id] = seen[id] or {}
        local buf = seen[id]
        if n.id == G then
          buf[#buf + 1] = utf8.char(n.char)
        elseif (n.id == S or n.id == K) then
          local w = n.id == S and n.width or n.kern
          local cell = cells[id]
          if w > 0 and cell and cell > 0 then buf[#buf + 1] = string.rep(" ", math.floor(w / cell + 0.5)) end
        end
      end
      if n.id == H and n.list and not has_glyph(n.list) then
        -- caja vacía con ancho (un tabulador): cuenta como espacios
        local cell = id and cells[id]
        if id and cell and cell > 0 and n.width > 0 then
          seen[id] = seen[id] or {}
          local buf = seen[id]
          buf[#buf + 1] = string.rep(" ", math.floor(n.width / cell + 0.5))
        end
      elseif (n.id == H or n.id == V) and n.list then walk(n.list) end
    end
  end
  walk(head)
  for id, buf in pairs(seen) do
    local text = table.concat(buf)
    texts[id] = text
    local blank = text == ""
    if blank then
      texts[id] = "\n"
      if previous and not previous_blank then followed_by_blank[previous] = true end
    end
    previous, previous_blank = id, blank
  end
end

luatexbase.add_to_callback("pre_linebreak_filter", function(head) collect(head); return head end, "codecopy")

return codecopy
