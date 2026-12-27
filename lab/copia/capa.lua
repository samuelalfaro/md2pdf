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
  return (node.vpack(head))
end

-- ancla: un glifo (3 Tr invisible, o visible y discreto) dentro de la propia caja de la linea, con su ActualText.
local ANCHOR = utf8.codepoint(os.getenv("OCR_ANCHOR") or "│", 1)
local function anchor(ch, actual, visible)
  local f = font.current(); local fd = font.getfont(f)
  local g = node.new("glyph"); g.font = f; g.char = ch; g.subtype = 0
  g.width = fd.characters[ch] and fd.characters[ch].width or 0
  local open = "/Span << /ActualText <" .. hex16(actual) .. "> >> BDC " .. (visible and "0.6 g" or "3 Tr")
  local close = (visible and "0 g" or "0 Tr") .. " EMC"
  return { lit(open), g, lit(close) }
end
local function gap()
  local f = font.current(); local fd = font.getfont(f)
  local k = node.new("kern"); k.kern = fd.characters[32] and fd.characters[32].width or 0
  return k
end

function copy_variant(mode)
  local vis = {}
  local first = true
  local anch = mode:match("^a_")
  -- a_p:P,B1,B2: saltos de linea (en ActualText) de la fila previa a un blanco, del primer blanco y de los siguientes
  local P, B1, B2 = mode:match("^a_p:(%d),(%d),(%d)")
  P, B1, B2 = tonumber(P), tonumber(B1), tonumber(B2)
  for i, line in ipairs(lines) do
    local list = {}
    if anch then
      if mode == "a_num" then
        for _, g in ipairs(glyph_line(string.format("%3d ", i), true)) do list[#list + 1] = g end
      end
      local at = line
      if mode == "a_cnt" or mode == "a_cnt1" then
        -- la fila previa lleva un salto por cada blanco que le sigue; los blancos llevan ancla vacia (a_cnt) o salto (a_cnt1)
        if line == "" then at = (mode == "a_cnt1") and "\n" or ""
        else
          local k, j = 0, i + 1
          while lines[j] == "" do k = k + 1; j = j + 1 end
          at = line .. string.rep("\n", k)
        end
      elseif P then
        if line == "" then at = string.rep("\n", (i > 1 and lines[i - 1] == "") and B2 or B1)
        elseif lines[i + 1] == "" then at = line .. string.rep("\n", P) end
      elseif line == "" then at = (mode == "a_nl" or mode == "a_both" or mode == "a_num") and "\n" or (mode == "a_sp") and " " or ""
      elseif lines[i + 1] == "" and (mode == "a_both" or mode == "a_prev" or mode == "a_num") then at = line .. "\n" end
      for _, n in ipairs(anchor(ANCHOR, at, true)) do list[#list + 1] = n end
      list[#list + 1] = gap()
    elseif line ~= "" then
      local at
      if mode == "line" then at = line .. ((lines[i + 1] == "") and "\n" or "")
      elseif mode == "block" and first then at = txt end
      if at then
        for _, n in ipairs(anchor(utf8.codepoint(line, 1), at, false)) do list[#list + 1] = n end
      end
      first = false
    end
    for _, g in ipairs(glyph_line(line, true)) do list[#list + 1] = g end
    vis[#vis + 1] = line_box(list)
  end
  node.write(vstack(vis))
end
