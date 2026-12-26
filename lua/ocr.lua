pdf.setgentounicode(1)

local ocr_counter = 0

local function decode_hex(hex)
  local out = {}
  for i = 1, #hex, 2 do
    out[#out + 1] = string.char(tonumber(hex:sub(i, i + 1), 16))
  end
  return table.concat(out)
end

local function make_ocr_font(text)
  local current = font.current()
  local current_data = font.getfont(current)
  local characters = {}
  for _, cp in utf8.codes(text) do
    if cp ~= 10 and not characters[cp] then
      local source_cp = cp
      if cp == 9 then source_cp = 32 end
      local char = current_data.characters[source_cp]
      if not char then
        source_cp = 32
        char = current_data.characters[32]
      end
      characters[cp] = {
        width = char.width,
        height = char.height,
        depth = char.depth,
        tounicode = { cp },
        commands = { { "slot", 1, source_cp } },
      }
    end
  end
  ocr_counter = ocr_counter + 1
  return font.define {
    name = "md-ocr-virtual-" .. ocr_counter,
    parameters = {},
    properties = {},
    tounicode = 1,
    characters = characters,
    type = "virtual",
    fonts = {{ id = current }},
  }
end

function md_ocr_typeset(hex)
  local text = decode_hex(hex)
  local font_id = make_ocr_font(text)
  tex.forcehmode()
  local line = {}
  for _, cp in utf8.codes(text) do
    if cp == 10 then
      for _, glyph in ipairs(line) do node.write(glyph) end
      line = {}
      tex.print("\\\\")
    else
      local glyph = node.new("glyph")
      glyph.font = font_id
      glyph.char = cp
      line[#line + 1] = glyph
    end
  end
  for _, glyph in ipairs(line) do node.write(glyph) end
end
