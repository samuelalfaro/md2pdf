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

function M.wrap(boxn, pre_hex, text_hex, post_hex)
  local box = node.copy(tex.box[boxn])   -- copia: asignar tex.box libera el original
  local open = literal("/Span << /ActualText <FEFF" .. pre_hex .. text_hex .. post_hex .. "> >> BDC")
  local close = literal("EMC")
  open.next, box.prev = box, open
  box.next, close.prev = close, box
  tex.box[boxn] = node.hpack(open)
end

return M
