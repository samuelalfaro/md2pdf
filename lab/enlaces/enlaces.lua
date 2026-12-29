-- Banco de copia de enlaces: [texto](url) en el portapapeles, con el PDF mostrando solo "texto".
-- Variante (env LNK_VAR): none (referencia), a (glifos normales en caja de ancho 0), b (Tz comprimido), c (cuerpo diminuto)

local VAR = os.getenv("LNK_VAR") or "b"

urls = {
  "https://example.org/uno", "https://example.org/dos?x=1&y=2", "https://example.org/a_b/c~d#frag",
  "https://example.org/cuatro", "https://example.org/cinco(con)parentesis",
}

local function lit(data, mode) local l = node.new("whatsit", "pdf_literal"); l.mode = mode; l.data = data; return l end
local function chain(list) for i = 1, #list - 1 do list[i].next = list[i + 1]; list[i + 1].prev = list[i] end; return list[1] end

-- Capa invisible: glifos reales (3 Tr) con ToUnicode, de ancho nulo en la linea.
local function invisible(s)
  local f = font.current()
  if VAR == "c" then f = TINY_ID end
  local fd = font.getfont(f)
  local list = {}
  local total = 0
  if VAR == "b" then list[#list + 1] = lit("1 Tz 3 Tr", 1) else list[#list + 1] = lit("3 Tr", 1) end
  for _, cp in utf8.codes(s) do
    local g = node.new("glyph"); g.font = f; g.char = cp; g.subtype = 0
    local w = fd.characters[cp] and fd.characters[cp].width or 0
    g.width = w; total = total + w
    list[#list + 1] = g
  end
  list[#list + 1] = lit(VAR == "b" and "100 Tz 0 Tr" or "0 Tr", 1)
  local hb = node.hpack(chain(list), 0, "exactly")
  hb.width = 0
  return hb, total
end

function link_open()
  if VAR == "none" then return end
  local hb = invisible("[")
  node.write(hb)
end
function link_close(n)
  if VAR == "none" then return end
  local hb = invisible("](" .. urls[n] .. ")")
  node.write(hb)
end
function link_uri(n) tex.sprint(-2, urls[n]) end
