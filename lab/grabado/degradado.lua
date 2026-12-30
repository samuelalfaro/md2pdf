-- Segundo ensayo de laboratorio: degradado vertical de trama horizontal.
-- Uso: texlua lab/grabado/degradado.lua fuente.ttf salida.pdf
-- Luminancia de la trama: 0 = negro, 1 = blanco (sin contar el contorno).
-- Anclas: cap_height, x_height, baseline. Se usan las métricas de la fuente;
-- por encima y por debajo se conserva el valor del extremo más próximo.
-- Todas las medidas en bp; PDF 1.4 de geometría negra, no PDF/A ni texto real.
local here = arg[0]:match("^(.*)/[^/]*$") or "."
local ttfglyph = dofile(here .. "/../../lua/ttfglyph.lua")
assert(arg[1] and arg[2], "uso: texlua lab/grabado/degradado.lua fuente.ttf salida.pdf")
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

-- Métricas OpenType, tabla OS/2 v2+: sxHeight (86) y sCapHeight (88).
-- Si faltan, se toma la altura de los glifos x y H de esta misma fuente.
-- No se confunde el cuerpo en bp con la altura real de sus letras.
local function glyph_height(cp)
  local gid = font:gid(cp)
  assert(gid ~= 0, "La fuente carece del glifo de referencia")
  local top = -math.huge
  for _, contour in ipairs(font:contours(gid)) do
    for _, pt in ipairs(contour) do top = math.max(top, pt.y) end
  end
  return top
end
local function metrics()
  local os2 = font.tab["OS/2"]
  local xh, ch
  if os2 and os2.len >= 90 and string.unpack(">I2", font.data, os2.off + 1) >= 2 then
    xh, ch = string.unpack(">i2i2", font.data, os2.off + 87)
  end
  if not xh or xh <= 0 then xh = glyph_height(0x78) end
  if not ch or ch <= 0 then ch = glyph_height(0x48) end
  assert(xh > 0 and ch > xh, "Se requieren alturas 0 < x-height < cap-height")
  return xh / font.units, ch / font.units
end
local x_height, cap_height = metrics()

-- Interpolación lineal por tramos, en coordenadas tipográficas (base = 0).
-- Se evalúa en el centro de cada línea; no se reescala por glifo.
local function luminosity(t, fx)
  if t <= 0 then return fx.baseline end
  if t >= cap_height then return fx.cap_height end
  if t <= x_height then
    return fx.baseline + (fx.x_height - fx.baseline) * t / x_height
  end
  return fx.x_height + (fx.cap_height - fx.x_height) * (t - x_height) / (cap_height - x_height)
end

-- Verificación de las cinco condiciones independientemente de la impresión.
local test = {baseline=0.17, x_height=0.81, cap_height=0.36}
local function near(a,b) assert(math.abs(a-b) < 1e-10) end
near(luminosity(-0.2,test), test.baseline)
near(luminosity(0,test), test.baseline)
near(luminosity(x_height,test), test.x_height)
near(luminosity(cap_height,test), test.cap_height)
near(luminosity(cap_height+0.2,test), test.cap_height)
near(luminosity(x_height/2,test), (test.baseline+test.x_height)/2)
near(luminosity((x_height+cap_height)/2,test), (test.x_height+test.cap_height)/2)

local function gradiente(text, size, x, baseline, fx)
  local path, box = outline(text, size, x, baseline)
  if path == "" then return end
  local pitch = fx.paso
  assert(pitch > 0 and fx.contorno >= 0)
  for _, k in ipairs{"cap_height", "x_height", "baseline"} do
    assert(fx[k] >= 0 and fx[k] <= 1, k .. " debe estar entre 0 y 1")
  end
  -- Toda la palabra comparte rejilla y anclas (fase = línea base).
  -- Rectángulos horizontales de anchura fija y altura variable: un único f
  -- evita juntas entre bandas adyacentes cuando la cobertura llega al 100 %.
  emit("q\n0 g 0 G\n" .. path .. "\nW n")
  local left, right = box[1]-pitch, box[3]+pitch
  local start = math.floor((box[2]-baseline)/pitch - 0.5)
  local stop = math.ceil((box[4]-baseline)/pitch + 0.5)
  local bands = 0
  for i = start, stop do
    local y = baseline + i*pitch
    local L = luminosity((y-baseline)/size, fx)
    local thickness = pitch * (1-L)
    if thickness > 0.00005 then
      emit(xy(left, y-thickness/2) .. " " .. fmt(right-left) .. " " .. fmt(thickness) .. " re")
      bands = bands + 1
    end
  end
  if bands > 0 then emit("f") end
  if fx.contorno > 0 then
    emit(fmt(2*fx.contorno) .. " w 1 J 1 j\n" .. path .. "\nS")
  end
  emit("Q")
end

label("ARCHIVO CONFIDENCIAL", 28, 36, 807)
label("FX / degradado vertical con tramas horizontales de tinta negra", 11, 36, 785)
label(string.format("Métricas reales: cap-height %.3f em, x-height %.3f em, base 0",cap_height,x_height), 11, 36, 767)
local cases = {
  {name="1. Reflejo en la línea de x",      cap_height=0.05, x_height=0.95, baseline=0.05},
  {name="2. Luz por arriba",                cap_height=0.95, x_height=0.45, baseline=0.05},
  {name="3. Luz por abajo",                 cap_height=0.05, x_height=0.45, baseline=0.95},
  {name="4. Sombra en la línea de x",       cap_height=0.95, x_height=0.05, baseline=0.95},
}
for i, fx in ipairs(cases) do
  local y = ({645, 501, 357, 213})[i]
  fx.paso, fx.contorno = 1.3, 0.40
  label(fx.name, 14, 36, y+94)
  label(string.format("Cap %.2f / x %.2f / base %.2f", fx.cap_height, fx.x_height, fx.baseline), 11, 36, y+76)
  gradiente("DETECTIVE", 57, 36, y, fx)
  gradiente("Héxgy", 57, 370, y, fx)
end
label("Cuerpos pequeños / reflejo en x", 13, 36, 151)
local light = {cap_height=0.05,x_height=0.95,baseline=0.05,paso=0.65,contorno=0.18}
gradiente("Detective privado", 24, 36, 109, light)
gradiente("Detective privado", 12, 326, 109, light)
label("L = 0 negro; L = 1 blanco. El contorno queda dentro del glifo.", 10, 36, 57)
label("Paso fijo de 1.3 bp arriba, 0.65 bp en cuerpos pequeños. Sin grises reales.", 10, 36, 41)
print(string.format("x-height = %.3f em; cap-height = %.3f em", x_height,cap_height))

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
print("Degradado de grabado -> " .. arg[2])
