-- Copia de enlaces: pone /ActualText en una palabra del enlace (la primera: "[palabra"; la ultima: "palabra](url)").
-- Lo usan \MDLinkWordBegin / \MDLinkWordEnd; ver MD_LINK_COPY en md2pdf_v5.sh.
-- Textos en UTF-16BE hexadecimal sin BOM. Dentro de la palabra, \MDAccBegin no abre los suyos (emoji, glifos de respaldo).
local M = {}

local function literal(data)
  local l = node.new("whatsit", "pdf_literal")
  l.mode = 2
  l.data = data
  return l
end

local GLYPH, HLIST, VLIST = node.id("glyph"), node.id("hlist"), node.id("vlist")

local function first_glyph(head)
  for n in node.traverse(head) do
    if n.id == GLYPH then return n end
    if (n.id == HLIST or n.id == VLIST) and n.list then
      local g = first_glyph(n.list)
      if g then return g end
    end
  end
end

-- Un /ActualText solo reemplaza si el tramo lleva al menos un glifo de texto. Con el codigo en linea dibujado como
-- formas (MD_CODE_COPY=1) no lo habria: se anade un glifo invisible (3 Tr) de ancho 0, sin los atributos de fxlib
-- para que no se convierta en forma.
local function carrier(box)
  local g = first_glyph(box.list)
  if not g then return nil end
  local c = node.new("glyph", g.subtype)
  c.font, c.char, c.lang = g.font, g.char, g.lang
  local skip = luatexbase and luatexbase.attributes and luatexbase.attributes.FxSkip
  if skip then node.set_attribute(c, skip, 1) end
  -- El glifo retrocede su propio ancho: queda encima del final de la palabra y no sobresale. Si sobresaliese, el visor
  -- veria el tramo mas ancho que la palabra y no pondria el espacio con la palabra siguiente.
  local back = node.new("kern", 1)
  back.kern = -c.width
  local on, off = literal("3 Tr"), literal("0 Tr")
  on.next, back.prev = back, on
  back.next, c.prev = c, back
  c.next, off.prev = off, c
  local hb = node.hpack(on)
  hb.width = 0
  return hb
end

-- BDC y EMC van dentro de la propia caja de la palabra (no en una caja nueva): asi conserva sus atributos de fxlib y
-- fxlib puede dibujar sus efectos (fondo antes del BDC+texto, borde despues del EMC; ver fx.apply).
function M.wrap(boxn, pre_hex, text_hex, post_hex)
  local box = node.copy(tex.box[boxn])   -- copia: asignar tex.box libera el original
  local open = literal("/Span << /ActualText <FEFF" .. pre_hex .. text_hex .. post_hex .. "> >> BDC")
  local mark = carrier(box)
  local head = node.insert_before(box.list, box.list, open)
  local tail = node.tail(head)
  -- El glifo invisible va al final: poppler descarta el reemplazo si el tramo termina en grafismos y no en texto.
  if mark then _, tail = node.insert_after(head, tail, mark) end
  node.insert_after(head, tail, literal("EMC"))
  box.list = head
  tex.box[boxn] = box
end

return M
