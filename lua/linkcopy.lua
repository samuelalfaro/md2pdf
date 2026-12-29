-- Copia de enlaces: envuelve \box<n> con /ActualText (texto en UTF-16BE hexadecimal).
-- Lo usan \MDLinkWordBegin / \MDLinkWordEnd; ver MD_LINK_COPY en md2pdf_v5.sh.
local M = {}

local function literal(data)
  local l = node.new("whatsit", "pdf_literal")
  l.mode = 2
  l.data = data
  return l
end

function M.wrap(boxn, hex)
  local box = node.copy(tex.box[boxn])   -- copia: asignar tex.box libera el original
  local open = literal("/Span << /ActualText <" .. hex .. "> >> BDC")
  local close = literal("EMC")
  open.next, box.prev = box, open
  box.next, close.prev = close, box
  tex.box[boxn] = node.hpack(open)
end

return M
