-- ttfglyph.lua: contornos de glifos TrueType (tabla glyf) como operadores de trazado PDF.
-- Lua puro, sin dependencias. Solo TTF con contornos cuadráticos (no OTF/CFF ni colecciones TTC).
--
--   local ttfglyph = dofile("ttfglyph.lua")
--   local font = ttfglyph.open("FiraSans-Medium.ttf")
--   font.units                    unidades por em
--   font:gid(codepoint)           índice de glifo (cmap formatos 4 y 12), 0 si no existe
--   font:advance(gid)             avance horizontal en unidades de la fuente
--   font:path(gid, s, ox, oy, sx) operadores "m l c h" con escala s (tamaño / units), origen (ox, oy)
--                                 y escala horizontal extra sx (expansión de fuente), 1 por defecto
--   font:contours(gid)            contornos como listas de puntos {x, y, on}, en unidades de la fuente
--
-- Los glifos compuestos (acentos, etc.) se resuelven con desplazamiento y transformación; los
-- compuestos que alinean por puntos (sin desplazamiento) se colocan en (0, 0).

local unpack = string.unpack
local M = {}

local function fmt(v)
  local s = string.format("%.3f", v)
  s = s:gsub("0+$", ""):gsub("%.$", "")
  if s == "-0" then s = "0" end
  return s
end

local Font = {}
Font.__index = Font

function M.open(path)
  local fh = assert(io.open(path, "rb"))
  local data = fh:read("*a")
  fh:close()
  local sig = unpack(">I4", data, 1)
  assert(sig ~= 0x74746366, "ttfglyph: las colecciones TTC no están soportadas")
  assert(sig ~= 0x4F54544F, "ttfglyph: OTF con contornos CFF no soportado (solo TTF/glyf)")
  local ntab = unpack(">I2", data, 5)
  local tab = {}
  for i = 0, ntab - 1 do
    local tag, _, off, len = unpack(">c4I4I4I4", data, 13 + 16 * i)
    tab[tag] = { off = off, len = len }
  end
  for _, t in ipairs { "head", "maxp", "loca", "glyf", "hhea", "hmtx", "cmap" } do
    assert(tab[t], "ttfglyph: falta la tabla " .. t .. " (¿fuente CFF?)")
  end
  local self = setmetatable({ data = data, tab = tab, cache = {} }, Font)
  self.units = unpack(">I2", data, tab.head.off + 19)
  self.loc_long = unpack(">i2", data, tab.head.off + 51) == 1
  self.nglyphs = unpack(">I2", data, tab.maxp.off + 5)
  self.nhm = unpack(">I2", data, tab.hhea.off + 35)
  return self
end

function Font:advance(gid)
  local n = self.nhm
  if gid >= n then gid = n - 1 end
  return (unpack(">I2", self.data, self.tab.hmtx.off + 4 * gid + 1))
end

function Font:gid(cp)
  local data, base = self.data, self.tab.cmap.off
  local nsub = unpack(">I2", data, base + 3)
  local best
  for i = 0, nsub - 1 do
    local pid, eid, off = unpack(">I2I2I4", data, base + 5 + 8 * i)
    local format = unpack(">I2", data, base + off + 1)
    if (format == 12 and (pid == 3 and eid == 10 or pid == 0)) or
       (format == 4 and (pid == 3 and eid == 1 or pid == 0)) then
      if not best or format == 12 then best = { off = base + off, format = format } end
    end
  end
  if not best then return 0 end
  local p = best.off
  if best.format == 12 then
    local ng = unpack(">I4", data, p + 13)
    for i = 0, ng - 1 do
      local s, e, g = unpack(">I4I4I4", data, p + 17 + 12 * i)
      if cp >= s and cp <= e then return g + (cp - s) end
    end
    return 0
  end
  if cp > 0xFFFF then return 0 end
  local segx2 = unpack(">I2", data, p + 7)
  local seg = segx2 // 2
  local endp, startp = p + 15, p + 15 + segx2 + 2
  local deltap, rangep = startp + segx2, startp + 2 * segx2
  for i = 0, seg - 1 do
    local e = unpack(">I2", data, endp + 2 * i)
    if cp <= e then
      local s = unpack(">I2", data, startp + 2 * i)
      if cp < s then return 0 end
      local delta = unpack(">i2", data, deltap + 2 * i)
      local ro = unpack(">I2", data, rangep + 2 * i)
      if ro == 0 then return (cp + delta) % 65536 end
      local g = unpack(">I2", data, rangep + 2 * i + ro + 2 * (cp - s))
      if g == 0 then return 0 end
      return (g + delta) % 65536
    end
  end
  return 0
end

local function glyph_range(self, gid)
  local data, loca = self.data, self.tab.loca.off
  local a, b
  if self.loc_long then
    a = unpack(">I4", data, loca + 4 * gid + 1); b = unpack(">I4", data, loca + 4 * gid + 5)
  else
    a = 2 * unpack(">I2", data, loca + 2 * gid + 1); b = 2 * unpack(">I2", data, loca + 2 * gid + 5)
  end
  return self.tab.glyf.off + a, b - a
end

local function parse(self, gid, depth)
  assert(depth < 8, "ttfglyph: glifos compuestos demasiado anidados")
  local data = self.data
  local p, len = glyph_range(self, gid)
  if len <= 0 then return {} end
  local nc = unpack(">i2", data, p + 1)
  local contours = {}
  if nc >= 0 then
    local pos = p + 11
    local ends = {}
    for i = 1, nc do ends[i] = unpack(">I2", data, pos); pos = pos + 2 end
    local npts = nc > 0 and ends[nc] + 1 or 0
    local ilen = unpack(">I2", data, pos); pos = pos + 2 + ilen
    local flags = {}
    while #flags < npts do
      local f = data:byte(pos); pos = pos + 1
      flags[#flags + 1] = f
      if f & 8 ~= 0 then
        local r = data:byte(pos); pos = pos + 1
        for _ = 1, r do flags[#flags + 1] = f end
      end
    end
    local xs, ys, v = {}, {}, 0
    for i = 1, npts do
      local f = flags[i]
      if f & 2 ~= 0 then
        local d = data:byte(pos); pos = pos + 1
        v = v + ((f & 16 ~= 0) and d or -d)
      elseif f & 16 == 0 then
        v = v + unpack(">i2", data, pos); pos = pos + 2
      end
      xs[i] = v
    end
    v = 0
    for i = 1, npts do
      local f = flags[i]
      if f & 4 ~= 0 then
        local d = data:byte(pos); pos = pos + 1
        v = v + ((f & 32 ~= 0) and d or -d)
      elseif f & 32 == 0 then
        v = v + unpack(">i2", data, pos); pos = pos + 2
      end
      ys[i] = v
    end
    local first = 1
    for c = 1, nc do
      local contour = {}
      for i = first, ends[c] + 1 do
        contour[#contour + 1] = { x = xs[i], y = ys[i], on = flags[i] & 1 ~= 0 }
      end
      contours[#contours + 1] = contour
      first = ends[c] + 2
    end
  else
    local pos = p + 11
    local more = true
    while more do
      local fl, comp = unpack(">I2I2", data, pos); pos = pos + 4
      local dx, dy = 0, 0
      if fl & 1 ~= 0 then
        if fl & 2 ~= 0 then dx, dy = unpack(">i2i2", data, pos) end
        pos = pos + 4
      else
        if fl & 2 ~= 0 then dx, dy = unpack(">i1i1", data, pos) end
        pos = pos + 2
      end
      local a, b, c, d = 1, 0, 0, 1
      local function f214(q) return unpack(">i2", data, q) / 16384 end
      if fl & 8 ~= 0 then
        a = f214(pos); d = a; pos = pos + 2
      elseif fl & 0x40 ~= 0 then
        a, d = f214(pos), f214(pos + 2); pos = pos + 4
      elseif fl & 0x80 ~= 0 then
        a, b, c, d = f214(pos), f214(pos + 2), f214(pos + 4), f214(pos + 6); pos = pos + 8
      end
      for _, contour in ipairs(parse(self, comp, depth + 1)) do
        local t = {}
        for i, q in ipairs(contour) do
          t[i] = { x = a * q.x + c * q.y + dx, y = b * q.x + d * q.y + dy, on = q.on }
        end
        contours[#contours + 1] = t
      end
      more = fl & 0x20 ~= 0
    end
  end
  return contours
end

function Font:contours(gid)
  local c = self.cache[gid]
  if not c then c = parse(self, gid, 0); self.cache[gid] = c end
  return c
end

-- Contorno cuadrático -> operadores PDF (curvas cúbicas)
function Font:path(gid, s, ox, oy, sx)
  s, ox, oy, sx = s or 1, ox or 0, oy or 0, sx or 1
  local out = {}
  local function P(x, y) return fmt(ox + s * sx * x), fmt(oy + s * y) end
  for _, c in ipairs(self:contours(gid)) do
    local n = #c
    if n >= 2 then
      local seq, start = {}, nil
      if c[1].on then
        start = c[1]; for i = 2, n do seq[#seq + 1] = c[i] end
      elseif c[n].on then
        start = c[n]; for i = 1, n - 1 do seq[#seq + 1] = c[i] end
      else
        start = { x = (c[1].x + c[n].x) / 2, y = (c[1].y + c[n].y) / 2, on = true }
        for i = 1, n do seq[#seq + 1] = c[i] end
      end
      local cx, cy, q = start.x, start.y, nil
      local x0, y0 = P(cx, cy)
      out[#out + 1] = x0 .. " " .. y0 .. " m"
      local function quad(x1, y1, x2, y2)
        local ax, ay = cx + 2 / 3 * (x1 - cx), cy + 2 / 3 * (y1 - cy)
        local bx, by = x2 + 2 / 3 * (x1 - x2), y2 + 2 / 3 * (y1 - y2)
        local a1, a2 = P(ax, ay); local b1, b2 = P(bx, by); local e1, e2 = P(x2, y2)
        out[#out + 1] = table.concat({ a1, a2, b1, b2, e1, e2, "c" }, " ")
        cx, cy = x2, y2
      end
      for _, pt in ipairs(seq) do
        if pt.on then
          if q then quad(q.x, q.y, pt.x, pt.y); q = nil
          else
            local e1, e2 = P(pt.x, pt.y); out[#out + 1] = e1 .. " " .. e2 .. " l"; cx, cy = pt.x, pt.y
          end
        else
          if q then
            local mx, my = (q.x + pt.x) / 2, (q.y + pt.y) / 2
            quad(q.x, q.y, mx, my)
          end
          q = pt
        end
      end
      if q then quad(q.x, q.y, start.x, start.y) end
      out[#out + 1] = "h"
    end
  end
  return table.concat(out, "\n")
end

-- Contornos aplanados: lista de polígonos {x1,y1,x2,y2,...} en las mismas coordenadas que path().
-- Las curvas cuadráticas se dividen en `steps` tramos rectos (por defecto 6).
function Font:polylines(gid, s, ox, oy, sx, steps)
  s, ox, oy, sx, steps = s or 1, ox or 0, oy or 0, sx or 1, steps or 6
  local res = {}
  for _, c in ipairs(self:contours(gid)) do
    local n = #c
    if n >= 2 then
      local seq, start = {}, nil
      if c[1].on then
        start = c[1]; for i = 2, n do seq[#seq + 1] = c[i] end
      elseif c[n].on then
        start = c[n]; for i = 1, n - 1 do seq[#seq + 1] = c[i] end
      else
        start = { x = (c[1].x + c[n].x) / 2, y = (c[1].y + c[n].y) / 2, on = true }
        for i = 1, n do seq[#seq + 1] = c[i] end
      end
      local poly, cx, cy, q = {}, start.x, start.y, nil
      local function add(x, y) poly[#poly + 1] = ox + s * sx * x; poly[#poly + 1] = oy + s * y; cx, cy = x, y end
      add(cx, cy)
      local function quad(x1, y1, x2, y2)
        local x0, y0 = cx, cy
        for i = 1, steps do
          local t = i / steps
          local u = 1 - t
          add(u * u * x0 + 2 * u * t * x1 + t * t * x2, u * u * y0 + 2 * u * t * y1 + t * t * y2)
        end
      end
      for _, pt in ipairs(seq) do
        if pt.on then
          if q then quad(q.x, q.y, pt.x, pt.y); q = nil else add(pt.x, pt.y) end
        else
          if q then quad(q.x, q.y, (q.x + pt.x) / 2, (q.y + pt.y) / 2) end
          q = pt
        end
      end
      if q then quad(q.x, q.y, start.x, start.y) end
      res[#res + 1] = poly
    end
  end
  return res
end

return M
