-- Banco de copia de enlaces: al copiar un enlace [texto](url) se pega "[texto](url)"; en pantalla solo el texto.
-- /ActualText en la primera y la ultima palabra del enlace, cada una en una caja indivisible (no cruza linea ni pagina):
--   primera palabra -> "[palabra"      ultima -> "palabra](url)"      una sola palabra -> "[palabra](url)"
-- Las palabras intermedias no se tocan. Los autoenlaces, correos y enlaces internos no pasan por aqui.
urls = {
  "https://example.org/uno", "https://example.org/dos?x=1&y=2", "https://example.org/a_b/c~d#frag",
  "https://example.org/cuatro", "https://example.org/cinco(con)parentesis",
}
function link_uri(n) tex.sprint(-2, urls[n]) end

local function lit(data) local l = node.new("whatsit", "pdf_literal"); l.mode = 2; l.data = data; return l end
local function chain(list) for i = 1, #list - 1 do list[i].next = list[i + 1]; list[i + 1].prev = list[i] end; return list[1] end
local function hex16(s)
  local h = {"FEFF"}
  for _, cp in utf8.codes(s) do
    if cp >= 0x10000 then cp = cp - 0x10000; h[#h + 1] = string.format("%04X%04X", 0xD800 + (cp >> 10), 0xDC00 + (cp & 0x3FF))
    else h[#h + 1] = string.format("%04X", cp) end
  end
  return table.concat(h)
end
local function box_text(b)
  local t = {}
  for n in node.traverse_id(node.id("glyph"), b.list) do t[#t + 1] = utf8.char(n.char) end
  return table.concat(t)
end
-- Envuelve \box<boxn> con ActualText = pre .. texto .. ("](url n)" si post_n > 0).
function wrap_word(boxn, pre, post_n)
  local b = node.copy(tex.box[boxn])   -- copia: asignar tex.box libera el original
  local post = post_n > 0 and ("](" .. urls[post_n] .. ")") or ""
  local open = lit("/Span << /ActualText <" .. hex16(pre .. box_text(b) .. post) .. "> >> BDC")
  tex.box[boxn] = node.hpack(chain({ open, b, lit("EMC") }))
end
