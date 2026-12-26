-- Variantes de capa invisible para copiar codigo. Visible: forma (fx shape). Invisible: texto con 3 Tr.
local SRC = os.getenv("OCR_SRC")
local function readfile(p) local f = io.open(p, "rb"); local t = f:read("*a"); f:close(); return t end
local txt = readfile(SRC)
local lines = {}
for line in txt:gmatch("(.-)\n") do lines[#lines + 1] = line end

local function lit(data, mode) local l = node.new("whatsit", "pdf_literal"); l.mode = mode or 2; l.data = data; return l end
local function chain(list) for i = 1, #list - 1 do list[i].next = list[i + 1]; list[i + 1].prev = list[i] end; return list[1] end
local function hex16(s)
  local h = {"FEFF"}
  for _, cp in utf8.codes(s) do
    if cp >= 0x10000 then cp = cp - 0x10000; h[#h + 1] = string.format("%04X%04X", 0xD800 + (cp >> 10), 0xDC00 + (cp & 0x3FF))
    else h[#h + 1] = string.format("%04X", cp) end
  end
  return table.concat(h)
end
local function glyph_line(line, visible)
  local f = font.current(); local fd = font.getfont(f)
  local list = {}
  for _, cp in utf8.codes(line) do
    local g = node.new("glyph"); g.font = f; g.char = cp; g.subtype = 0
    g.width = fd.characters[cp] and fd.characters[cp].width or 0
    if visible then
      node.set_attribute(g, luatexbase.attributes.FxStyle, 1)
      node.set_attribute(g, luatexbase.attributes.FxRun, 1)
    end
    list[#list + 1] = g
  end
  return list
end
local function line_box(list, extra_before, extra_after)
  local all = {}
  if extra_before then all[#all + 1] = extra_before end
  for _, g in ipairs(list) do all[#all + 1] = g end
  if extra_after then all[#all + 1] = extra_after end
  local head = #all > 0 and chain(all) or node.new("glue")
  local fd = font.getfont(font.current())
  local hb = node.hpack(head, 0, "additional")
  hb.height = math.floor(fd.size * 0.73); hb.depth = math.floor(fd.size * 0.22)
  return hb
end
local function vstack(boxes)
  local head = chain(boxes)
  return node.vpack(head)
end

function copy_variant(mode)
  -- visible
  local vis = {}
  for _, line in ipairs(lines) do vis[#vis + 1] = line_box(glyph_line(line, true)) end
  local visible = vstack(vis)
  -- invisible
  local inv = {}
  for i, line in ipairs(lines) do
    local before, after
    local shown = line
    if line == "" then shown = "" end
    if mode == "line" and line ~= "" then
      -- la linea que precede a una linea en blanco lleva el salto en su ActualText: el visor pone el suyo detras
      local at = line .. ((lines[i + 1] == "") and "\n" or "")
      before = lit("/Span << /ActualText <" .. hex16(at) .. "> >> BDC"); after = lit("EMC")
    end
    inv[#inv + 1] = line_box(glyph_line(shown, false), before, after)
  end
  local layer = vstack(inv)
  local a, b = lit("3 Tr"), lit("0 Tr")
  if mode == "block" then a = lit("/Span << /ActualText <" .. hex16(txt) .. "> >> BDC 3 Tr"); b = lit("0 Tr EMC") end
  local seq = chain({ a, layer, b })
  local overlay = node.hpack(seq); overlay.width = 0; overlay.height = 0; overlay.depth = 0
  -- la capa va dentro de un hbox de ancho cero antes del bloque visible: mismas lineas base
  local z = node.vpack(chain({ overlay, visible })); 
  node.write(z)
end
