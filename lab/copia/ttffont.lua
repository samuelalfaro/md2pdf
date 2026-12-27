-- ttffont.lua: define fuentes TrueType en LuaTeX plano sin luaotfload (solo para el laboratorio).
-- Uso:  \font\f={ttf:/ruta/Fuente.ttf} at 12pt
-- Construye la tabla de fuente como luaotfload: filename e index por carácter, anchos de hmtx.
-- Sin kerning, ligaduras ni shaping: lo justo para probar los efectos con una fuente real.
local font_cache = {}
luatexbase.add_to_callback("define_font", function(name, size)
  local path = name:match("^ttf:(.+)$")
  if not path then return font.read_tfm(name, size) end
  local ttf = font_cache[path] or ttfglyph.open(path)
  font_cache[path] = ttf
  if size < 0 then size = -size * 65536 / 1000 * 10 end
  local k = size / ttf.units
  local chars = {}
  local cps = {}
  for cp = 32, 0x17F do cps[#cps + 1] = cp end
  for cp = 0x300, 0x36F do cps[#cps + 1] = cp end   -- marcas combinantes: ancho cero
  for cp = 0x2500, 0x257F do cps[#cps + 1] = cp end   -- cajas (ancla)
  for _, cp in ipairs(cps) do
    local gid = ttf:gid(cp)
    if gid ~= 0 or cp == 32 then
      chars[cp] = { width = (cp >= 0x300 and 0) or math.floor(ttf:advance(gid) * k + 0.5), height = math.floor(size * 0.73),
                    depth = math.floor(size * 0.22), index = gid,
                    tounicode = string.format("%04X", cp) }
    end
  end
  if os.getenv("OCR_TAB") == "1" then
    local nb = ttf:gid(0xA0)
    chars[9] = { width = chars[32].width * 4, height = chars[32].height, depth = chars[32].depth, index = nb, tounicode = "0009" }
  end
  if os.getenv("OCR_SPACE_NB") == "1" then
    chars[32].index = ttf:gid(0xA0)
  end
  local space = chars[32].width
  -- Nombre PostScript sin barras ni puntos: la ruta completa rompería el diccionario de fuente PDF.
  local psname = (path:match("([^/\\]+)%.%w+$") or "TTF"):gsub("[^%w%-]", "")
  return {
    name = psname, fullname = psname, psname = psname, fontname = psname, filename = path, format = "truetype", type = "real",
    embedding = "subset", tounicode = 1, size = size, designsize = size, encodingbytes = 2,
    characters = chars, units_per_em = ttf.units,
    parameters = { slant = 0, space = space, space_stretch = space // 2, space_shrink = space // 3,
                   x_height = math.floor(size * 0.55), quad = size, extra_space = 0 },
  }
end, "ttffont")
