-- lab/fx/bw-grabado/grabado.lua
-- FX B&W "aguafuerte": el glifo es forma; la trama la pones tú; el contorno cierra.
-- Solo negro y blanco (0 g / 1 g). Sin RGB. Sin texto PDF: nada que copiar.
--
-- Uso:
--   texlua grabado.lua [fuente.ttf] [salida.pdf] ["texto"]
--
-- Requiere ttfglyph.lua en el mismo directorio o dos niveles arriba (../../lua/).

local function find_ttfglyph()
  local here = (arg[0] and arg[0]:match("^(.*)/[^/]*$")) or "."
  for _, p in ipairs {
    here .. "/ttfglyph.lua",
    here .. "/../../lua/ttfglyph.lua",
    "ttfglyph.lua",
  } do
    local f = io.open(p, "r")
    if f then f:close(); return dofile(p) end
  end
  error("no se encuentra ttfglyph.lua")
end

local ttfglyph = find_ttfglyph()
local font_path = arg[1] or "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf"
local out_path  = arg[2] or "bw-grabado.pdf"
local text      = arg[3] or "Grabado"

local font = ttfglyph.open(font_path)
local size = 72  -- pt visual aprox. en user space

local function fmt(v)
  local s = string.format("%.3f", v)
  return (s:gsub("0+$", ""):gsub("%.$", ""))
end

-- Caja de un glifo en coordenadas de usuario (escala size/units).
local function glyph_bbox(gid, s, ox, oy)
  local xmin, ymin, xmax, ymax = math.huge, math.huge, -math.huge, -math.huge
  local any = false
  for _, poly in ipairs(font:polylines(gid, s, ox, oy, 1, 8)) do
    for i = 1, #poly, 2 do
      any = true
      local x, y = poly[i], poly[i + 1]
      if x < xmin then xmin = x end
      if x > xmax then xmax = x end
      if y < ymin then ymin = y end
      if y > ymax then ymax = y end
    end
  end
  if not any then return ox, oy, ox, oy end
  return xmin, ymin, xmax, ymax
end

-- Tramas B&W (solo trazos negros sobre blanco, luego clip a la forma).
local tramas = {
  {
    name = "solido",
    desc = "Relleno negro puro (referencia)",
    draw = function(path)
      return "0 g\n" .. path .. "\nf\n"
    end,
  },
  {
    name = "hatch-45",
    desc = "Lineas a 45 (aguafuerte clasica)",
    draw = function(path, bb)
      local x0, y0, x1, y1 = bb[1] - 2, bb[2] - 2, bb[3] + 2, bb[4] + 2
      local step = 2.2
      local lines = {}
      local c0 = x0 + y0
      local c1 = x1 + y1
      for c = c0, c1, step do
        local pts = {}
        local function add(x, y)
          if x >= x0 and x <= x1 and y >= y0 and y <= y1 then
            pts[#pts + 1] = { x, y }
          end
        end
        add(x0, c - x0); add(x1, c - x1); add(c - y0, y0); add(c - y1, y1)
        if #pts >= 2 then
          lines[#lines + 1] = string.format("%s %s m %s %s l",
            fmt(pts[1][1]), fmt(pts[1][2]), fmt(pts[2][1]), fmt(pts[2][2]))
        end
      end
      return "q\n" .. path .. "\nW n\n0 g 0.55 w 0 j 0 J\n"
        .. table.concat(lines, "\n") .. "\nS\nQ\n"
    end,
  },
  {
    name = "hatch-135",
    desc = "Lineas a 135 (contrapunto)",
    draw = function(path, bb)
      local x0, y0, x1, y1 = bb[1] - 2, bb[2] - 2, bb[3] + 2, bb[4] + 2
      local step = 2.2
      local lines = {}
      local c0 = x0 - y1
      local c1 = x1 - y0
      for c = c0, c1, step do
        local pts = {}
        local function add(x, y)
          if x >= x0 and x <= x1 and y >= y0 and y <= y1 then
            pts[#pts + 1] = { x, y }
          end
        end
        add(x0, x0 - c); add(x1, x1 - c); add(c + y0, y0); add(c + y1, y1)
        if #pts >= 2 then
          lines[#lines + 1] = string.format("%s %s m %s %s l",
            fmt(pts[1][1]), fmt(pts[1][2]), fmt(pts[2][1]), fmt(pts[2][2]))
        end
      end
      return "q\n" .. path .. "\nW n\n0 g 0.55 w 0 j 0 J\n"
        .. table.concat(lines, "\n") .. "\nS\nQ\n"
    end,
  },
  {
    name = "cruzado",
    desc = "Cruzado denso (mezzotinta pobre)",
    draw = function(path, bb)
      local x0, y0, x1, y1 = bb[1] - 2, bb[2] - 2, bb[3] + 2, bb[4] + 2
      local step = 1.8
      local lines = {}
      for c = (x0 + y0), (x1 + y1), step do
        local pts = {}
        local function add(x, y)
          if x >= x0 and x <= x1 and y >= y0 and y <= y1 then pts[#pts + 1] = { x, y } end
        end
        add(x0, c - x0); add(x1, c - x1); add(c - y0, y0); add(c - y1, y1)
        if #pts >= 2 then
          lines[#lines + 1] = string.format("%s %s m %s %s l",
            fmt(pts[1][1]), fmt(pts[1][2]), fmt(pts[2][1]), fmt(pts[2][2]))
        end
      end
      for c = (x0 - y1), (x1 - y0), step do
        local pts = {}
        local function add(x, y)
          if x >= x0 and x <= x1 and y >= y0 and y <= y1 then pts[#pts + 1] = { x, y } end
        end
        add(x0, x0 - c); add(x1, x1 - c); add(c + y0, y0); add(c + y1, y1)
        if #pts >= 2 then
          lines[#lines + 1] = string.format("%s %s m %s %s l",
            fmt(pts[1][1]), fmt(pts[1][2]), fmt(pts[2][1]), fmt(pts[2][2]))
        end
      end
      return "q\n" .. path .. "\nW n\n0 g 0.4 w 0 j 0 J\n"
        .. table.concat(lines, "\n") .. "\nS\nQ\n"
    end,
  },
  {
    name = "horizontal",
    desc = "Lineas horizontales (cobre / plotter)",
    draw = function(path, bb)
      local x0, y0, x1, y1 = bb[1] - 1, bb[2] - 1, bb[3] + 1, bb[4] + 1
      local step = 1.6
      local lines = {}
      for y = y0, y1, step do
        lines[#lines + 1] = string.format("%s %s m %s %s l", fmt(x0), fmt(y), fmt(x1), fmt(y))
      end
      return "q\n" .. path .. "\nW n\n0 g 0.5 w 0 j 0 J\n"
        .. table.concat(lines, "\n") .. "\nS\nQ\n"
    end,
  },
  {
    name = "puntos",
    desc = "Puntillado (estipple)",
    draw = function(path, bb)
      local x0, y0, x1, y1 = bb[1], bb[2], bb[3], bb[4]
      local step = 2.4
      local dots = {}
      local row = 0
      for y = y0, y1, step do
        local off = (row % 2 == 0) and 0 or step / 2
        for x = x0 + off, x1, step do
          dots[#dots + 1] = string.format("%s %s m %s %s l",
            fmt(x - 0.35), fmt(y), fmt(x + 0.35), fmt(y))
        end
        row = row + 1
      end
      return "q\n" .. path .. "\nW n\n0 g 0.9 w 1 j 1 J\n"
        .. table.concat(dots, "\n") .. "\nS\nQ\n"
    end,
  },
  {
    name = "contorno",
    desc = "Solo stroke (forma hueca)",
    draw = function(path)
      return "0 g 1.1 w 1 j 1 J\n" .. path .. "\nS\n"
    end,
  },
  {
    name = "grabado",
    desc = "Trama 45 + stroke exterior (el efecto completo)",
    draw = function(path, bb)
      local x0, y0, x1, y1 = bb[1] - 2, bb[2] - 2, bb[3] + 2, bb[4] + 2
      local step = 2.0
      local lines = {}
      for c = (x0 + y0), (x1 + y1), step do
        local pts = {}
        local function add(x, y)
          if x >= x0 and x <= x1 and y >= y0 and y <= y1 then pts[#pts + 1] = { x, y } end
        end
        add(x0, c - x0); add(x1, c - x1); add(c - y0, y0); add(c - y1, y1)
        if #pts >= 2 then
          lines[#lines + 1] = string.format("%s %s m %s %s l",
            fmt(pts[1][1]), fmt(pts[1][2]), fmt(pts[2][1]), fmt(pts[2][2]))
        end
      end
      local body = "q\n" .. path .. "\nW n\n0 g 0.5 w 0 j 0 J\n"
        .. table.concat(lines, "\n") .. "\nS\nQ\n"
      local stroke = "0 g 1.15 w 1 j 1 J\n" .. path .. "\nS\n"
      return body .. stroke
    end,
  },
}

local function word_paths(ox, oy)
  local s = size / font.units
  local x = ox
  local paths = {}
  local xmin, ymin, xmax, ymax = math.huge, math.huge, -math.huge, -math.huge
  for _, cp in utf8.codes(text) do
    local gid = font:gid(cp)
    local p = font:path(gid, s, x, oy)
    if p ~= "" then paths[#paths + 1] = p end
    local a, b, c, d = glyph_bbox(gid, s, x, oy)
    if a < xmin then xmin = a end
    if b < ymin then ymin = b end
    if c > xmax then xmax = c end
    if d > ymax then ymax = d end
    x = x + font:advance(gid) * s
  end
  return table.concat(paths, "\n"), { xmin, ymin, xmax, ymax }, x
end

local margin_x, margin_top = 36, 40
local row_h = 92
local label_w = 150
local content_parts = {}
local page_w, page_h

local title_y
do
  local n = #tramas
  page_h = margin_top + 28 + n * row_h + 36
  page_w = 520
  title_y = page_h - margin_top
  content_parts[#content_parts + 1] = "0 g"
  local s_title = 18 / font.units
  local tx, ty = margin_x, title_y - 6
  local title = "B&W grabado / aguafuerte"
  local tpaths, x = {}, tx
  for _, cp in utf8.codes(title) do
    local gid = font:gid(cp)
    tpaths[#tpaths + 1] = font:path(gid, s_title, x, ty)
    x = x + font:advance(gid) * s_title
  end
  content_parts[#content_parts + 1] = table.concat(tpaths, "\n") .. "\nf"
  content_parts[#content_parts + 1] = string.format(
    "0.25 w %s %s m %s %s l S",
    fmt(margin_x), fmt(title_y - 18), fmt(page_w - margin_x), fmt(title_y - 18))
end

local y = title_y - 28 - row_h * 0.55
for i, t in ipairs(tramas) do
  local baseline = y
  local path, bb, endx = word_paths(margin_x + label_w, baseline)
  local s_lab = 9 / font.units
  local lx, ly = margin_x, baseline + 4
  local lab_paths, x = {}, lx
  for _, cp in utf8.codes(t.name) do
    local gid = font:gid(cp)
    lab_paths[#lab_paths + 1] = font:path(gid, s_lab, x, ly)
    x = x + font:advance(gid) * s_lab
  end
  content_parts[#content_parts + 1] = "0 g\n" .. table.concat(lab_paths, "\n") .. "\nf"
  content_parts[#content_parts + 1] = t.draw(path, bb)
  content_parts[#content_parts + 1] = string.format(
    "0.15 w 0.7 g %s %s m %s %s l S 0 g",
    fmt(margin_x), fmt(baseline - 22), fmt(page_w - margin_x), fmt(baseline - 22))
  y = y - row_h
end

do
  local note = "solo 0 g / 1 g  ·  forma sin texto PDF  ·  trama + clip + stroke"
  local s_n = 7.5 / font.units
  local nx, ny = margin_x, 18
  local npaths, x = {}, nx
  for _, cp in utf8.codes(note) do
    local gid = font:gid(cp)
    npaths[#npaths + 1] = font:path(gid, s_n, x, ny)
    x = x + font:advance(gid) * s_n
  end
  content_parts[#content_parts + 1] = "0 g\n" .. table.concat(npaths, "\n") .. "\nf"
end

local stream = table.concat(content_parts, "\n")

local objs = {
  "<< /Type /Catalog /Pages 2 0 R >>",
  "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
  string.format(
    "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 %d %d] /Contents 4 0 R /Resources << >> >>",
    page_w, page_h),
  string.format("<< /Length %d >>\nstream\n%s\nendstream", #stream, stream),
}
local pdf, offs = { "%PDF-1.4\n%\xE2\xE3\xCF\xD3\n" }, {}
local pos = #pdf[1]
for i, o in ipairs(objs) do
  offs[i] = pos
  local s = string.format("%d 0 obj\n%s\nendobj\n", i, o)
  pdf[#pdf + 1] = s
  pos = pos + #s
end
local xref = { string.format("xref\n0 %d\n0000000000 65535 f \n", #objs + 1) }
for _, o in ipairs(offs) do xref[#xref + 1] = string.format("%010d 00000 n \n", o) end
pdf[#pdf + 1] = table.concat(xref)
pdf[#pdf + 1] = string.format(
  "trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n", #objs + 1, pos)
local fh = assert(io.open(out_path, "wb"))
fh:write(table.concat(pdf))
fh:close()
print(string.format("%s (%d u/em) -> %s  [%s]", font_path, font.units, out_path, text))
