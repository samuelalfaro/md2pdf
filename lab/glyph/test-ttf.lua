-- Uso: texlua test-ttf.lua fuente.ttf salida.pdf ["texto"]
-- Dibuja el texto como relleno de los contornos de la fuente (sin texto PDF) y, debajo,
-- el mismo texto como trazo de 4 pt (el halo) y, abajo, un calado con clip par-impar.
local ttfglyph = dofile((arg[0]:match("^(.*)/[^/]*$") or ".") .. "/../../lua/ttfglyph.lua")
assert(arg[1] and arg[2], "uso: texlua test-ttf.lua fuente.ttf salida.pdf [texto]")
local font = ttfglyph.open(arg[1])
local text = arg[3] or "gAé@8&Q Áñ"
local size = 100

local function line(y, op)
  local out, x = {}, 20
  for _, cp in utf8.codes(text) do
    local gid = font:gid(cp)
    out[#out + 1] = font:path(gid, size / font.units, x, y) .. "\n" .. op
    x = x + font:advance(gid) * size / font.units
  end
  return table.concat(out, "\n"), x
end
local fill, w = line(310, "f")
local stroke = line(190, "S")
local hole = line(60, "")
local W, H = math.ceil(w + 20), 420
-- Tercera fila: calado. Fondo azul y, encima, un relleno naranja recortado con un clip par-impar
-- formado por un rectángulo y los contornos de los glifos (el texto queda como hueco).
local content = "0 g\n" .. fill .. "\n0.1 0.3 0.7 RG 4 w 1 j 1 J\n" .. stroke ..
  string.format("\n0.2 0.4 0.8 rg 0 0 %d 130 re f\nq 0 0 %d 130 re\n%s\nW* n 0.95 0.65 0.2 rg 0 0 %d 130 re f Q", W, W, hole, W)

local objs = {
  "<< /Type /Catalog /Pages 2 0 R >>",
  "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
  string.format("<< /Type /Page /Parent 2 0 R /MediaBox [0 0 %d %d] /Contents 4 0 R >>", W, H),
  string.format("<< /Length %d >>\nstream\n%s\nendstream", #content, content),
}
local pdf, offs = { "%PDF-1.4\n" }, {}
local pos = #pdf[1]
for i, o in ipairs(objs) do
  offs[i] = pos
  local s = string.format("%d 0 obj\n%s\nendobj\n", i, o)
  pdf[#pdf + 1] = s; pos = pos + #s
end
local xref = { string.format("xref\n0 %d\n0000000000 65535 f \n", #objs + 1) }
for _, o in ipairs(offs) do xref[#xref + 1] = string.format("%010d 00000 n \n", o) end
pdf[#pdf + 1] = table.concat(xref)
pdf[#pdf + 1] = string.format("trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n", #objs + 1, pos)
local fh = assert(io.open(arg[2], "wb")); fh:write(table.concat(pdf)); fh:close()
print(string.format("%s: %d unidades/em, %d glifos -> %s", arg[1], font.units, font.nglyphs, arg[2]))
