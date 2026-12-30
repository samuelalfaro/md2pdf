-- Laboratorio independiente: trama vectorial + contorno interior, sin tocar fxlib.
-- Uso desde la raíz:
--   texlua lab/grabado/grabado.lua RUTA/FiraSans-Medium.ttf grabado.pdf
-- Todas las medidas en bp (1/72 de pulgada); ángulo en grados.
-- luminosidad = blanco ideal de la trama (sin contar el contorno).
-- contorno = grosor interior visible; el trazo centrado mide el doble.
-- PDF 1.4, sin imágenes, transparencias, patrones raster ni tonos intermedios.
-- Los rótulos también son contornos. No es una prueba de PDF/A ni de copia de texto.
local here = arg[0]:match("^(.*)/[^/]*$") or "."
local ttfglyph = dofile(here .. "/../../lua/ttfglyph.lua")
assert(arg[1] and arg[2], "uso: texlua lab/grabado/grabado.lua fuente.ttf salida.pdf")
local font = ttfglyph.open(arg[1])
local W, H = 595, 842
local out = { "0 g 0 G" }
local function emit(s) out[#out + 1] = s end
local function fmt(n) return (string.format("%.4f", n):gsub("0+$", ""):gsub("%.$", "")) end
local function xy(x, y) return fmt(x) .. " " .. fmt(y) end

-- Un único trazado por muestra, con todas sus contraformas. Las coordenadas
-- de los puntos de control dan una caja conservadora que cubre las curvas.
local function outline(text, size, x, y)
  local scale = size / font.units
  local paths = {}
  local xmin, ymin, xmax, ymax = math.huge, math.huge, -math.huge, -math.huge
  for _, cp in utf8.codes(text) do
    local gid = font:gid(cp)
    assert(gid ~= 0, string.format("La fuente no contiene U+%04X", cp))
    local p = font:path(gid, scale, x, y)
    if p ~= "" then
      paths[#paths + 1] = p
      for _, contour in ipairs(font:contours(gid)) do
        for _, pt in ipairs(contour) do
          local px, py = x + pt.x * scale, y + pt.y * scale
          xmin, ymin = math.min(xmin, px), math.min(ymin, py)
          xmax, ymax = math.max(xmax, px), math.max(ymax, py)
        end
      end
    end
    x = x + font:advance(gid) * scale
  end
  return table.concat(paths, "\n"), {xmin, ymin, xmax, ymax}
end

local function label(text, size, x, y)
  local path = outline(text, size, x, y)
  emit(path .. "\nf")
end

-- El paso y el ancho se miden perpendicularmente a las líneas. Sus puntos
-- extremos cubren toda la caja proyectada. La fase está anclada a la página,
-- por lo que la trama es continua entre letras, no reiniciada por glifo.
local function hatch(box, angle, step, coverage, phase)
  assert(step > 0 and coverage >= 0 and coverage <= 1)
  if coverage == 0 then return end
  local a = math.rad(angle)
  local dx, dy = math.cos(a), math.sin(a)
  local nx, ny = -dy, dx
  local lo, hi, tlo, thi = math.huge, -math.huge, math.huge, -math.huge
  for _, x in ipairs{box[1], box[3]} do
    for _, y in ipairs{box[2], box[4]} do
      local n, t = nx*x + ny*y, dx*x + dy*y
      lo, hi = math.min(lo,n), math.max(hi,n)
      tlo, thi = math.min(tlo,t), math.max(thi,t)
    end
  end
  local width = step * coverage
  -- Aporte adicional para no truncar la primera/última banda en los bordes.
  local start = math.floor((lo - width/2 - phase) / step)
  local stop = math.ceil((hi + width/2 - phase) / step)
  tlo, thi = tlo - step, thi + step
  emit(fmt(width) .. " w 0 J")
  for i = start, stop do
    local n = phase + i*step
    emit(xy(dx*tlo + nx*n, dy*tlo + ny*n) .. " m " ..
         xy(dx*thi + nx*n, dy*thi + ny*n) .. " l")
  end
  emit("S")
end

local function grabado(text, size, x, y, fx)
  local path, box = outline(text, size, x, y)
  if path == "" then return end
  local coverage = 1 - fx.luminosidad
  assert(coverage >= 0 and coverage <= 1 and fx.contorno >= 0)
  -- En PDF el clip debe establecerse ANTES de pintar. W usa winding no nulo,
  -- como el relleno de TrueType, y conserva los huecos de los glifos.
  emit("q\n0 g 0 G\n" .. path .. "\nW n")
  if coverage == 1 then emit(path .. "\nf")
  else hatch(box, fx.angulo, fx.paso, coverage, fx.fase or 0) end
  -- Trazo centrado, recortado al contorno original: queda sólo la mitad interior.
  if fx.contorno > 0 then
    emit(fmt(2*fx.contorno) .. " w 1 J 1 j\n" .. path .. "\nS")
  end
  emit("Q")
end

local function specimen(text, size, x, y, step, luminosity, border)
  grabado(text, size, x, y, {angulo=45, paso=step, luminosidad=luminosity, contorno=border})
end

label("Laboratorio FX / grabado", 23, 36, 808)
label("Negro vectorial. Trama a 45 grados y contorno recortados al glifo.", 11, 36, 788)
local cols = {36, 213, 390}
local sample = "Agé8"
label("1. Frecuencia / misma cobertura (40 %), sin contorno", 14, 36, 750)
for i, step in ipairs{0.6, 1.2, 2.4} do
  label("Paso " .. step .. " bp", 10, cols[i], 728)
  specimen(sample, 60, cols[i], 658, step, 0.6, 0)
end
label("2. Contorno / mismo paso (1.2 bp) y luminosidad (60 %)", 14, 36, 620)
for i, border in ipairs{0, 0.3, 0.65} do
  label("Interior " .. border .. " bp", 10, cols[i], 598)
  specimen(sample, 60, cols[i], 528, 1.2, 0.6, border)
end
label("3. Luminosidad / mismo paso y contorno interior de 0.3 bp", 14, 36, 490)
for i, lum in ipairs{0.8, 0.6, 0.35} do
  label("L = " .. math.floor(lum*100+0.5) .. " %", 10, cols[i], 468)
  specimen(sample, 60, cols[i], 398, 1.2, lum, 0.3)
end
label("4. Escala / 40 % de cobertura, contorno proporcional al cuerpo", 14, 36, 354)
label("Cuerpo", 11, 36, 330)
label("Paso fijo: 0.8 bp", 11, 102, 330)
label("Paso proporcional: 0.8 bp a 24 bp", 11, 320, 330)
for i, size in ipairs{9, 12, 18, 24, 36} do
  local y = ({300, 267, 226, 176, 108})[i]
  local border = 0.012 * size
  label(size .. " bp", 10, 36, y)
  specimen("Grabado", size, 102, y, 0.8, 0.6, border)
  specimen("Grabado", size, 320, y, 0.8*size/24, 0.6, border)
end
label("L es la luminosidad de la trama ideal; el borde añade cobertura negra.", 10, 36, 52)
label("Prueba al 100 % y ampliada: la frecuencia física importa en papel.", 10, 36, 37)

-- Escritor mínimo como en lab/glyph/test-ttf.lua. Sólo un flujo de geometría.
local content = table.concat(out, "\n") .. "\n"
local objects = {
  "<< /Type /Catalog /Pages 2 0 R >>",
  "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
  string.format("<< /Type /Page /Parent 2 0 R /MediaBox [0 0 %d %d] /Resources << >> /Contents 4 0 R >>", W,H),
  string.format("<< /Length %d >>\nstream\n%sendstream", #content, content),
}
local pdf = {"%PDF-1.4\n%\226\227\207\211\n"}
local pos, offsets = #pdf[1], {}
for i, obj in ipairs(objects) do
  offsets[i] = pos
  local s = string.format("%d 0 obj\n%s\nendobj\n", i, obj)
  pdf[#pdf+1] = s; pos = pos + #s
end
local xref = {string.format("xref\n0 %d\n0000000000 65535 f \n", #objects+1)}
for _, o in ipairs(offsets) do xref[#xref+1] = string.format("%010d 00000 n \n", o) end
pdf[#pdf+1] = table.concat(xref)
pdf[#pdf+1] = string.format("trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n", #objects+1,pos)
local fh = assert(io.open(arg[2], "wb")); fh:write(table.concat(pdf)); fh:close()
print("Grabado vectorial -> " .. arg[2])
