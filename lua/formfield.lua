-- Campos de formulario de v5: [[___]] en el Markdown (ver filter.lua).
-- Aquí se incrusta la fuente de los campos y se crea su apariencia vacía;
-- la caja visible y la anotación están en latex/header.tex.in (\MDField).
local M = {}

-- WinAnsi (CP1252): posiciones 0x80-0x9F; el resto coincide con Latin-1.
local cp1252 = {[0x80]=0x20AC,[0x82]=0x201A,[0x83]=0x192,[0x84]=0x201E,
  [0x85]=0x2026,[0x86]=0x2020,[0x87]=0x2021,[0x88]=0x2C6,[0x89]=0x2030,
  [0x8A]=0x160,[0x8B]=0x2039,[0x8C]=0x152,[0x8E]=0x17D,[0x91]=0x2018,
  [0x92]=0x2019,[0x93]=0x201C,[0x94]=0x201D,[0x95]=0x2022,[0x96]=0x2013,
  [0x97]=0x2014,[0x98]=0x2DC,[0x99]=0x2122,[0x9A]=0x161,[0x9B]=0x203A,
  [0x9C]=0x153,[0x9E]=0x17E,[0x9F]=0x178}

local path, font_obj, widths, advance

function M.configure(font_path) path = font_path end

-- Métricas y datos del TTF, al usar el primer campo.
local data, metrics
local function load()
  if advance then return true end
  local fh = io.open(path, "rb")
  if not fh then
    -- Error de TeX, no de Lua: compile_pdf solo detecta los primeros.
    tex.error("md2pdf: falta la fuente de los campos de formulario: " .. path)
    advance, widths = 500, {}
    return false
  end
  data = fh:read("a"); fh:close()
  local f = fontloader.open(path)
  local upm, map = f.units_per_em, f.map.map
  local function mil(x) return math.floor(x * 1000 / upm + 0.5) end
  local function width(u)
    local g = map[u] and f.glyphs[map[u]]
    return g and mil(g.width) or 0
  end
  widths = {}
  for c = 32, 255 do widths[#widths + 1] = width(cp1252[c] or c) end
  advance = width(0x30)
  local head
  for i = 0, string.unpack(">I2", data, 5) - 1 do
    if data:sub(13 + 16 * i, 16 + 16 * i) == "head" then
      head = string.unpack(">I4", data, 21 + 16 * i) + 1
    end
  end
  local x0, y0, x1, y1 = string.unpack(">i2i2i2i2", data, head + 36)
  metrics = {name = f.fontname, ascent = mil(f.ascent), descent = -mil(f.descent),
    bbox = string.format("%d %d %d %d", mil(x0), mil(y0), mil(x1), mil(y1))}
  fontloader.close(f)
  return true
end

-- Objeto de la fuente: el TTF completo, porque no se sabe qué se escribirá, como
-- fuente simple WinAnsi, que es la que mejor entienden los visores.
function M.font()
  if font_obj then return font_obj end
  if not load() then font_obj = 0; return font_obj end
  local file = pdf.immediateobj("stream", data, "/Length1 " .. #data)
  data = nil
  local descriptor = pdf.immediateobj(string.format(
    "<</Type/FontDescriptor/FontName/%s/Flags 33/FontBBox[%s]/ItalicAngle 0" ..
    "/Ascent %d/Descent %d/CapHeight %d/StemV 80/MissingWidth %d/FontFile2 %d 0 R>>",
    metrics.name, metrics.bbox, metrics.ascent, metrics.descent, metrics.ascent, advance, file))
  font_obj = pdf.immediateobj(string.format(
    "<</Type/Font/Subtype/TrueType/BaseFont/%s/Encoding/WinAnsiEncoding" ..
    "/FirstChar 32/LastChar 255/Widths[%s]/FontDescriptor %d 0 R>>",
    metrics.name, table.concat(widths, " "), descriptor))
  return font_obj
end

-- Ancho en sp: n caracteres de la fuente más 1em de margen.
function M.width(n, size)
  load()
  return math.floor((n * advance / 1000 + 1) * size + 0.5)
end

-- Apariencia del campo vacío (obligatoria en PDF/A). No pinta nada: la caja es de la página.
function M.appearance(w, h)
  return pdf.immediateobj("stream", "/Tx BMC\nEMC", string.format(
    "/Type/XObject/Subtype/Form/BBox[0 0 %.4f %.4f]/Resources<</Font<</MDMono %d 0 R>>>>",
    w / 65781.76, h / 65781.76, M.font()))
end

return M
