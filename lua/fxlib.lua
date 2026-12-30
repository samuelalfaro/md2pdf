-- fxlib.lua: efectos de texto para LuaTeX (laboratorio). Requiere el módulo global ttfglyph (lab/glyph).
--
-- Orden de pintado de cada segmento (una línea de una pasada de texto con el mismo efecto):
--   1 fondo de la caja      2 línea de subrayado     3 halo (contornos de los glifos con trazo)
--   4 texto normal          5 tachado                6 borde de la caja
--
-- Estilo (fx.define): todas las medidas admiten número (pt) o cadena con unidad ("1.5pt", "0.3mm"):
--   box       = { radius, border_w, border_color, fill, pad_x, pad_y | pad_top, pad_bottom }
--   underline = { offset, w, color }            offset: distancia de la línea a la línea base
--   halo      = { offset, color, crown = { w, color } }   offset: distancia a la envolvente del glifo;
--                                                         crown: anillo exterior de ancho w (doble trazo)
--   grabado   = { paso, angulo, luminosidad, contorno, fase }
--               o { paso, contorno, degradado = { cap_height, x_height, baseline } }
--               trama negra del texto como forma; luminosidad 0=negro, 1=blanco;
--               el degradado usa líneas horizontales y métricas tipográficas reales.
--   shape     = true                          el texto del tramo se dibuja como forma (sin texto PDF)
--   strike    = { w, color, pos }               pos: fracción de la altura de x (0.5 = centro)
-- Colores: "g" (gris) o "r g b" con valores 0-1. Un campo ausente desactiva el efecto.
--
-- Recorte (clip par-impar, sin transparencia): subrayado, tachado y borde de caja admiten
--   cut = { "box", "underline", "halo", "text", "strike" }   capas inferiores a recortar
--   cut_margin = n                                            holgura extra alrededor de la parte
--   color = false                                             la parte no pinta, solo recorta
-- Subrayado con salto de tinta: underline = { skip = true, skip_margin = n } deja sin línea los tramos
--   a menos de halo.offset + skip_margin de algún glifo (geometría, sin clips; vale sobre cualquier fondo).
-- Solo colores sólidos y clips: sin transparencia (válido también en PDF/A-1). El halo no recorta.
-- Una parte solo puede recortar capas que se pintan antes que ella (orden de arriba).

local fx = {}

local H, V = node.id("hlist"), node.id("vlist")
local G, R = node.id("glyph"), node.id("rule")
local S, K = node.id("glue"), node.id("kern")
local P, D, W = node.id("penalty"), node.id("disc"), node.id("whatsit")

local attr_style = luatexbase.attributes.FxStyle
local attr_run   = luatexbase.attributes.FxRun
local attr_skip  = luatexbase.attributes.FxSkip   -- glifos que los efectos no dibujan (portador invisible de linkcopy)
local styles, run_count = {}, 0
local engraving_defined = false

local function bp(sp) return string.format("%.4f", sp / 65781.76) end
local function len(v, default)
  if v == nil then return default end
  if type(v) == "number" then return tex.sp(v .. "pt") end
  return tex.sp(v)
end
local function color(c, stroke)
  if not c then return nil end
  local n = 0
  for _ in c:gmatch("%S+") do n = n + 1 end
  if n == 3 then return c .. (stroke and " RG" or " rg") end
  return c .. (stroke and " G" or " g")
end

function fx.define(name, spec)
  local s = {}
  if spec.box then
    local b = spec.box
    s.box = { radius = len(b.radius, 0), border_w = len(b.border_w, 0), border = color(b.border_color, true),
              cut = b.cut, cut_margin = len(b.cut_margin, 0),
              fill = color(b.fill, false), pad_x = len(b.pad_x, 0),
              pad_top = len(b.pad_top or b.pad_y, 0), pad_bottom = len(b.pad_bottom or b.pad_y, 0) }
  end
  if spec.underline then
    local u = spec.underline
    s.underline = { offset = len(u.offset, tex.sp("1.2pt")), w = len(u.w, tex.sp("0.4pt")), color = color(u.color == nil and "0" or u.color or nil, true),
                    cut = u.cut, cut_margin = len(u.cut_margin, 0), skip = u.skip, skip_margin = len(u.skip_margin, 0) }
  end
  if spec.halo then
    local h = spec.halo
    s.halo = { offset = len(h.offset, tex.sp("1pt")), color = color(h.color or "1", true) }
    if h.crown then
      -- corona: segundo anillo de ancho w por fuera del halo (doble trazo, el exterior se pinta antes)
      s.halo.crown = { w = len(h.crown.w, tex.sp("0.6pt")), color = color(h.crown.color or "0", true) }
      s.halo.reach = s.halo.offset + s.halo.crown.w
    end
    s.halo.reach = s.halo.reach or s.halo.offset
  end
  if spec.strike then
    local t = spec.strike
    s.strike = { w = len(t.w, tex.sp("0.4pt")), color = color(t.color == nil and "0" or t.color or nil, true), pos = t.pos or 0.5,
                cut = t.cut, cut_margin = len(t.cut_margin, 0) }
  end
  if spec.grabado ~= nil then
    local g = spec.grabado
    s.grabado = false
    if g then
      engraving_defined = true
      local function luminance(v)
        assert(type(v) == "number" and v >= 0 and v <= 1, "fx: luminosidad fuera de [0,1]")
        return v
      end
      s.grabado = { paso = len(g.paso, tex.sp("1.2pt")), contorno = len(g.contorno, 0),
                    fase = len(g.fase, 0), angulo = g.angulo or 45 }
      assert(s.grabado.paso > 0 and s.grabado.contorno >= 0, "fx: paso debe ser positivo y contorno no negativo")
      if g.degradado then
        s.grabado.degradado = { cap_height = luminance(g.degradado.cap_height),
                               x_height = luminance(g.degradado.x_height), baseline = luminance(g.degradado.baseline) }
      else
        s.grabado.luminosidad = luminance(g.luminosidad == nil and 0.6 or g.luminosidad)
      end
    end
  end
  -- false se conserva: al combinar estilos, un estilo con shape = false desactiva el shape del activo
  if spec.shape ~= nil then s.shape = spec.shape and true or false end
  styles[#styles + 1] = s
  styles[name] = #styles
end

-- Si ya hay un estilo activo (por ejemplo, código en línea dentro de un enlace) se combinan:
-- cada componente del estilo nuevo sustituye al del activo.
local merged = {}
-- Sin estilo activo. Las rutinas de salida (pie de página) se ejecutan con el atributo que haya en ese
-- momento: si el corte cae dentro de un bloque con shape, el pie lo heredaría.
function fx.reset()
  tex.attribute[attr_style] = -0x7FFFFFFF
  tex.attribute[attr_run] = -0x7FFFFFFF
end

function fx.begin(name)
  assert(styles[name], "fx: estilo no definido: " .. tostring(name))
  local id, current = styles[name], tex.attribute[attr_style]
  if current and current > 0 and current ~= id then
    local key = current .. "+" .. id
    if not merged[key] then
      local m = {}
      for k, v in pairs(styles[current]) do m[k] = v end
      for k, v in pairs(styles[id]) do m[k] = v end
      styles[#styles + 1] = m
      merged[key] = #styles
    end
    id = merged[key]
  end
  run_count = run_count + 1
  tex.attribute[attr_style] = id
  tex.attribute[attr_run] = run_count
end

-- Rectángulo redondeado como trazado (esquinas con Bézier).
local function rrect(x0, y0, x1, y1, r)
  r = math.max(0, math.min(r, (x1 - x0) / 2, (y1 - y0) / 2))
  if r == 0 then
    return string.format("%s %s %s %s re", bp(x0), bp(y0), bp(x1 - x0), bp(y1 - y0))
  end
  local k = 0.5522847498 * r
  local function p(x, y) return bp(x) .. " " .. bp(y) end
  return table.concat({
    p(x0 + r, y0) .. " m",
    p(x1 - r, y0) .. " l",
    p(x1 - r + k, y0) .. " " .. p(x1, y0 + r - k) .. " " .. p(x1, y0 + r) .. " c",
    p(x1, y1 - r) .. " l",
    p(x1, y1 - r + k) .. " " .. p(x1 - r + k, y1) .. " " .. p(x1 - r, y1) .. " c",
    p(x0 + r, y1) .. " l",
    p(x0 + r - k, y1) .. " " .. p(x0, y1 - r + k) .. " " .. p(x0, y1 - r) .. " c",
    p(x0, y0 + r) .. " l",
    p(x0, y0 + r - k) .. " " .. p(x0 + r - k, y0) .. " " .. p(x0 + r, y0) .. " c h",
  }, " ")
end

local function lit(data)
  local l = node.new("whatsit", "pdf_literal"); l.mode = 0; l.data = data; return l
end

-- Contornos del halo. El texto no se copia ni se mueve: cada glifo del tramo se dibuja como
-- trazado (sin texto PDF, así no hay nada que duplicar al copiar). La posición de cada glifo sale
-- de node.dimensions sobre la propia caja, que ya incluye el glue estirado, los kerns y la
-- expansión de fuente. Requiere ttfglyph (global) y fuentes TrueType con glifos cuadráticos.
local ttf_cache = {}
local function ttf_for(f)
  local file = f.filename
  if not file then return nil end
  -- con Renderer=HarfBuzz luaotfload antepone "harfloaded:" a la ruta del fichero
  file = file:gsub("^harfloaded:", "")
  local t = ttf_cache[file]
  if t == nil then
    local ok, res = pcall(ttfglyph.open, file)
    if not ok then texio.write_nl("log", "fx: sin contornos para " .. file .. ": " .. tostring(res)) end
    t = ok and res or false
    ttf_cache[file] = t
  end
  return t or nil
end

-- Índice de glifo: luaotfload lo guarda en characters[c].index; si falta (o es un carácter sin entrada),
-- se busca el carácter en la tabla cmap de la fuente.
local function glyph_id(ttf, f, n)
  local c = f.characters[n.char]
  return c and c.index or ttf:gid(n.char) or n.char
end

local SP_BP = 65781.76
local function collect(head, gs, gsign, gorder, x0, y0, emit)
  local n = head
  while n do
    if n.id == G and not (attr_skip and node.has_attribute(n, attr_skip)) then
      local f = font.getfont(n.font)
      local ttf = f and ttf_for(f)
      if ttf then
        local x = x0 + node.dimensions(gs, gsign, gorder, head, n)
        local gid = glyph_id(ttf, f, n)
        local s = f.size / SP_BP / ttf.units
        emit(ttf, gid, s, (x + (n.xoffset or 0)) / SP_BP, (y0 + (n.yoffset or 0)) / SP_BP,
             1 + (n.expansion_factor or 0) / 1000)
      end
    elseif n.id == H and n.list then
      local x = x0 + node.dimensions(gs, gsign, gorder, head, n)
      collect(n.list, n.glue_set, n.glue_sign, n.glue_order, x, y0 - n.shift, emit)
    elseif n.id == D and n.replace then
      local x = x0 + node.dimensions(gs, gsign, gorder, head, n)
      collect(n.replace, 0, 0, 0, x, y0, emit)
    end
    n = n.next
  end
end

-- Recorre el tramo [first, last] llamando a emit(ttf, gid, escala, x_bp, y_bp, sx) por cada glifo.
local function walk(box, first, last, emit)
  local stop = last.next
  -- se recorre solo el tramo: se corta la lista temporalmente
  last.next = nil
  collect(first, box.glue_set, box.glue_sign, box.glue_order, 0, 0, emit)
  last.next = stop
end

local function halo_paths(box, first, last)
  local out = {}
  walk(box, first, last, function(ttf, gid, s, x, y, sx) out[#out + 1] = ttf:path(gid, s, x, y, sx) end)
  return table.concat(out, "\n")
end

-- Subrayado con salto de tinta: intervalos x (bp) de la línea que quedan a menos de r de algún
-- glifo. La línea ocupa y en [y0, y1]. Para un punto de tinta a distancia vertical dy de la franja,
-- la línea queda tapada en x +- sqrt(r^2 - dy^2); en un segmento recto basta con muestrear.
local function skip_intervals(box, first, last, y0, y1, r)
  local iv = {}
  local function seg(ax, ay, bx, by)
    -- recorta el segmento al rango vertical [y0 - r, y1 + r]
    local lo, hi = y0 - r, y1 + r
    local t0, t1 = 0, 1
    local dy = by - ay
    if dy == 0 then
      if ay < lo or ay > hi then return end
    else
      local ta, tb = (lo - ay) / dy, (hi - ay) / dy
      if ta > tb then ta, tb = tb, ta end
      t0, t1 = math.max(t0, ta), math.min(t1, tb)
      if t0 > t1 then return end
    end
    local N = 4
    local mn, mx = math.huge, -math.huge
    for i = 0, N do
      local t = t0 + (t1 - t0) * i / N
      local px, py = ax + (bx - ax) * t, ay + dy * t
      local d = 0
      if py < y0 then d = y0 - py elseif py > y1 then d = py - y1 end
      local hw = math.sqrt(math.max(0, r * r - d * d))
      if px - hw < mn then mn = px - hw end
      if px + hw > mx then mx = px + hw end
    end
    iv[#iv + 1] = { mn, mx }
  end
  walk(box, first, last, function(ttf, gid, s, x, y, sx)
    for _, poly in ipairs(ttf:polylines(gid, s, x, y, sx)) do
      local n = #poly
      for i = 1, n - 3, 2 do seg(poly[i], poly[i + 1], poly[i + 2], poly[i + 3]) end
      seg(poly[n - 1], poly[n], poly[1], poly[2])
    end
  end)
  table.sort(iv, function(a, b) return a[1] < b[1] end)
  local merged = {}
  for _, v in ipairs(iv) do
    local m = merged[#merged]
    if m and v[1] <= m[2] then if v[2] > m[2] then m[2] = v[2] end else merged[#merged + 1] = { v[1], v[2] } end
  end
  return merged
end

-- Texto como forma: cada glifo cuyo estilo tiene shape = true se sustituye por su contorno relleno (con el
-- color de texto activo). Sin texto PDF no hay nada que copiar ni duplicar. Es una operación local al
-- glifo, así que se hace en una pasada sobre toda la página, a cualquier profundidad. Los glifos de
-- fuentes sin contornos TrueType se dejan como texto.
--
-- Diccionario de glifos: el contorno de cada (fuente, glifo, tamaño, ancho, expansión, desplazamiento)
-- se guarda una sola vez como formulario PDF (recurso de caja) y cada aparición es un "Do". El formulario
-- no fija el color, así que hereda el del texto. Necesita un registro de caja libre: \FxBoxNum.
local glyph_forms = {}
local function glyph_form(ttf, f, gid, n)
  local key = table.concat({ f.filename, gid, f.size, n.width, n.expansion_factor or 0, n.xoffset or 0, n.yoffset or 0 }, "|")
  local form = glyph_forms[key]
  if form == nil then
    local path = ttf:path(gid, f.size / SP_BP / ttf.units, (n.xoffset or 0) / SP_BP, (n.yoffset or 0) / SP_BP,
                          1 + (n.expansion_factor or 0) / 1000)
    form = false
    if path ~= "" then
      -- Un nodo rule de ancho cero (marcas combinantes) no se emite: se usa 1 sp y se compensa con un kern.
      local w = n.width
      local tiny = w <= 0
      if tiny then w = 1 end
      local box = node.new(H)
      box.head = lit(path .. "\nf")
      box.width, box.height, box.depth = w, f.size, 0
      local reg = tex.count["FxBoxNum"]
      tex.setbox("global", reg, box)
      -- margen: el recuadro del formulario debe abarcar el contorno (puede salirse de la caja del glifo)
      form = { idx = tex.saveboxresource(reg, "", "", true, nil, f.size), w = w, h = f.size, d = 0, tiny = tiny }
      tex.setbox("global", reg, nil)
    end
    glyph_forms[key] = form
  end
  return form
end

-- Trama en negro vectorial. El paso es perpendicular a las líneas; el contorno
-- visible es la mitad interior de un trazo centrado, recortado al propio glifo.
-- La fase usa coordenadas de la línea, no las del glifo.
local metrics_cache = {}
local function engraving_metrics(ttf)
  local cached = metrics_cache[ttf]
  if cached then return cached[1], cached[2] end
  local os2 = ttf.tab["OS/2"]
  local xh, ch
  if os2 and os2.len >= 90 and string.unpack(">I2", ttf.data, os2.off + 1) >= 2 then
    xh, ch = string.unpack(">i2i2", ttf.data, os2.off + 87)
  end
  local function top(cp)
    local gid, y = ttf:gid(cp), 0
    if gid == 0 then return y end
    for _, contour in ipairs(ttf:contours(gid)) do
      for _, p in ipairs(contour) do y = math.max(y, p.y) end
    end
    return y
  end
  if not xh or xh <= 0 then xh = top(0x78) end
  if not ch or ch <= 0 then ch = top(0x48) end
  if xh <= 0 or ch <= xh then return nil end
  xh, ch = xh / ttf.units, ch / ttf.units
  metrics_cache[ttf] = { xh, ch }
  return xh, ch
end

local function gradient_lum(t, xh, ch, g)
  if t <= 0 then return g.baseline end
  if t >= ch then return g.cap_height end
  if t <= xh then
    return g.baseline + (g.x_height - g.baseline) * t / xh
  end
  return g.x_height + (g.cap_height - g.x_height) * (t - xh) / (ch - xh)
end

local function engraving_path(ttf, f, gid, n, g, line_x, line_y)
  local size = f.size / SP_BP
  local s, sx = size / ttf.units, 1 + (n.expansion_factor or 0) / 1000
  local ox, oy = (n.xoffset or 0) / SP_BP, (n.yoffset or 0) / SP_BP
  local path = ttf:path(gid, s, ox, oy, sx)
  if path == "" then return "" end
  local xmin, ymin, xmax, ymax = math.huge, math.huge, -math.huge, -math.huge
  for _, contour in ipairs(ttf:contours(gid)) do
    for _, p in ipairs(contour) do
      local x, y = ox + p.x*s*sx, oy + p.y*s
      xmin, ymin, xmax, ymax = math.min(xmin,x), math.min(ymin,y), math.max(xmax,x), math.max(ymax,y)
    end
  end
  -- W (winding no nulo, como TrueType) conserva las contraformas.
  local out = {"q 0 g 0 G", path, "W n"}
  local function emit(v) out[#out + 1] = v end
  local step, border = g.paso / SP_BP, g.contorno / SP_BP
  if g.degradado then
    local xh, ch = engraving_metrics(ttf)
    if not xh then return nil end  -- sin métricas fiables, conserva el texto
    -- Rejilla horizontal anclada a la línea base. El desplazamiento de una
    -- marca combinante no desplaza las bandas ni las anclas tipográficas.
    local start = math.floor(ymin / step - 0.5)
    local stop = math.ceil(ymax / step + 0.5)
    local bands = {}
    for i = start, stop do
      local y = i * step
      local width = step * (1 - gradient_lum(y / size, xh, ch, g.degradado))
      if width > 0.00005 then
        bands[#bands+1] = string.format("%.4f %.4f %.4f %.4f re", xmin-step, y-width/2, xmax-xmin+2*step, width)
      end
    end
    if #bands > 0 then emit(table.concat(bands, "\n") .. "\nf") end
  else
    local coverage = 1 - g.luminosidad
    if coverage == 1 then emit(path .. "\nf")
    elseif coverage > 0 then
      local angle = math.rad(g.angulo)
      local dx, dy = math.cos(angle), math.sin(angle)
      local nx, ny = -dy, dx
      local lo, hi, tlo, thi = math.huge, -math.huge, math.huge, -math.huge
      for _, x in ipairs{ xmin, xmax } do
        for _, y in ipairs{ ymin, ymax } do
          local v, t = nx*x+ny*y, dx*x+dy*y
          lo, hi, tlo, thi = math.min(lo,v), math.max(hi,v), math.min(tlo,t), math.max(thi,t)
        end
      end
      local width = step * coverage
      local phase = g.fase / SP_BP - nx*line_x - ny*line_y
      local start = math.floor((lo-width/2-phase)/step)
      local stop = math.ceil((hi+width/2-phase)/step)
      tlo, thi = tlo-step, thi+step
      emit(string.format("%.4f w 0 J", width))
      for i = start, stop do
        local v = phase + i*step
        emit(string.format("%.4f %.4f m %.4f %.4f l", dx*tlo+nx*v, dy*tlo+ny*v, dx*thi+nx*v, dy*thi+ny*v))
      end
      emit("S")
    end
  end
  if border > 0 then emit(string.format("%.4f w 1 J 1 j\n%s\nS", 2*border, path)) end
  emit("Q")
  return table.concat(out, "\n")
end

local function shape_pass(head, parent, x0, y0)
  x0, y0 = x0 or 0, y0 or 0
  local function position(n)
    if engraving_defined and parent and parent.id == H then
      return x0 + node.dimensions(parent.glue_set, parent.glue_sign, parent.glue_order, head, n) / SP_BP, y0
    end
    return x0, y0
  end
  local n = head
  while n do
    local nxt = n.next
    if n.id == G then
      local sid = node.has_attribute(n, attr_style)
      local st = sid and sid > 0 and styles[sid]
      local f = st and (st.shape or st.grabado) and font.getfont(n.font)
      local ttf = f and ttf_for(f)
      if ttf and st.grabado and not (attr_skip and node.has_attribute(n, attr_skip)) then
        local x, y = position(n)
        local data = engraving_path(ttf, f, glyph_id(ttf, f, n), n, st.grabado, x, y)
        if data ~= nil then
          -- El literal no tiene ancho. Se conserva el avance exacto y no se
          -- añade texto PDF: igual que shape, la copia necesita ActualText.
          if data ~= "" then head = node.insert_before(head, n, lit(data)) end
          local r = node.new("kern")
          r.kern = node.dimensions(0, 0, 0, n, nxt)
          head = node.insert_before(head, n, r)
          head = node.remove(head, n)
          node.free(n)
        end
      elseif ttf and st.shape and not st.grabado then
        local form = glyph_form(ttf, f, glyph_id(ttf, f, n), n)
        local r
        if form then
          r = tex.useboxresource(form.idx, form.w, form.h, form.d)
        else
          r = node.new("kern"); r.kern = n.width
        end
        head = node.insert_before(head, n, r)
        if form and form.tiny then
          local back = node.new("kern"); back.kern = -1
          head = node.insert_before(head, n, back)
        end
        head = node.remove(head, n)
        node.free(n)
      end
    elseif (n.id == H or n.id == V) and n.list then
      local x, y = position(n)
      if parent and parent.id == H then
        y = y - n.shift / SP_BP
      elseif parent and parent.id == V then
        x, y = x + n.shift / SP_BP, 0
      end
      n.list = shape_pass(n.list, n, x, y)
    end
    n = nxt
  end
  return head
end

local function xheight(first, last)
  local n = first
  while n and n ~= last.next do
    if n.id == G then
      local tfm = font.getfont(n.font)
      local p = tfm and tfm.parameters
      return p and p.x_height or 0
    end
    n = n.next
  end
  return 0
end

-- Orden de las capas; una parte solo recorta capas con índice menor que el suyo.
local LAYER = { box = 1, underline = 2, halo = 3, text = 4, strike = 5, border = 6 }

-- Trazado (en coordenadas locales desplazadas ox) de la zona que una parte recorta.
local function hole_path(part, g, ox)
  local m = part.cut_margin
  local function r(x0, y0, x1, y1, rad) return rrect(x0 + ox, y0, x1 + ox, y1, rad) end
  if part.kind == "underline" then
    local u = g.st.underline
    local y = -u.offset
    return r(-m, y - u.w / 2 - m, g.w + m, y + u.w / 2 + m, 0)
  elseif part.kind == "strike" then
    local t = g.st.strike
    local y = g.xh * t.pos
    return r(-m, y - t.w / 2 - m, g.w + m, y + t.w / 2 + m, 0)
  elseif part.kind == "border" then
    local b = g.st.box
    local e = b.border_w / 2 + m
    local x0, y0, x1, y1 = -g.pad_x, -g.d - g.pad_b, g.w + g.pad_x, g.h + g.pad_t
    local path = r(x0 - e, y0 - e, x1 + e, y1 + e, b.radius + e)
    if x1 - x0 > 2 * e and y1 - y0 > 2 * e then
      path = path .. " " .. r(x0 + e, y0 + e, x1 - e, y1 - e, math.max(0, b.radius - e))
    end
    return path
  end
end

-- Cadena "clip" para una capa: un clip par-impar por cada recortador, que se acumulan (intersección).
local function clip_for(layer, cutters, g, ox)
  local out = {}
  local L = g.margin
  local big = string.format("%s %s %s %s re", bp(-L + ox), bp(-g.d - L), bp(g.w + 2 * L), bp(g.h + g.d + 2 * L))
  for _, c in ipairs(cutters) do
    if c.targets[layer] then
      out[#out + 1] = big .. " " .. hole_path(c, g, ox) .. " W* n"
    end
  end
  return table.concat(out, " ")
end

local function apply(box, seg)
  local first, last, st = seg.first, seg.last, styles[seg.style]
  local w, h, d = node.dimensions(box.glue_set, box.glue_sign, box.glue_order, first, last.next)
  if w <= 0 then return end
  local pad_x = st.box and st.box.pad_x or 0
  local pad_t = st.box and st.box.pad_top or 0
  local pad_b = st.box and st.box.pad_bottom or 0
  local g = { w = w, h = h, d = d, pad_x = pad_x, pad_t = pad_t, pad_b = pad_b, st = st, xh = xheight(first, last),
              margin = tex.sp("12pt") + (st.halo and st.halo.reach or 0) + math.abs(pad_x) + math.abs(pad_t) + math.abs(pad_b) }

  -- recortadores y capas que recortan
  local cutters = {}
  local function add_cutter(kind, part, idx)
    if not part or not part.cut then return end
    local c = { kind = kind, cut_margin = part.cut_margin or 0, targets = {} }
    for _, name in ipairs(part.cut) do
      assert(LAYER[name], "fx: capa desconocida en cut: " .. tostring(name))
      assert(LAYER[name] < idx, "fx: '" .. kind .. "' solo puede recortar capas inferiores, no '" .. name .. "'")
      c.targets[name] = true
    end
    cutters[#cutters + 1] = c
  end
  add_cutter("underline", st.underline, LAYER.underline)
  add_cutter("strike", st.strike, LAYER.strike)
  if st.box and st.box.border_w > 0 then add_cutter("border", st.box, LAYER.border) end

  local pre, post = {}, {}
  local function layer_str(layer, ox, body)
    return clip_for(layer, cutters, g, ox) .. " " .. body
  end
  -- capa de un solo literal: el recorte va dentro de su propio q ... Q
  local function lit_layer(list, layer, ox, body)
    list[#list + 1] = lit("q " .. layer_str(layer, ox, body) .. " Q")
  end
  -- capa de nodos: q + clip antes, Q después
  local function wrap_nodes(layer)
    local clip = clip_for(layer, cutters, g, 0)
    if clip == "" then return nil, nil end
    return lit("q " .. clip), lit("Q")
  end

  local function put(list, layer, ox, body) lit_layer(list, layer, ox, body) end

  if st.box and st.box.fill then
    put(pre, "box", 0, string.format("%s %s f", st.box.fill,
      rrect(-pad_x, -d - pad_b, w + pad_x, h + pad_t, st.box.radius)))
  end
  if st.underline and st.underline.color then
    local u = st.underline
    local yb = -u.offset / SP_BP
    local spans = { { 0, w / SP_BP } }
    if u.skip then
      -- el halo y el subrayado se reparten el espacio: la línea se interrumpe donde el halo la tocaría
      local r = ((st.halo and st.halo.reach or 0) + u.skip_margin) / SP_BP
      local gaps = skip_intervals(box, first, last, yb - u.w / 2 / SP_BP, yb + u.w / 2 / SP_BP, r)
      local local_x = 0
      spans = {}
      for _, gp in ipairs(gaps) do
        if gp[1] > local_x then spans[#spans + 1] = { local_x, math.min(gp[1], w / SP_BP) } end
        if gp[2] > local_x then local_x = gp[2] end
      end
      if local_x < w / SP_BP then spans[#spans + 1] = { local_x, w / SP_BP } end
    end
    local parts = {}
    for _, sp in ipairs(spans) do
      if sp[2] - sp[1] > (u.skip and 3 * u.w / SP_BP or 0) then parts[#parts + 1] = string.format("%.4f %.4f m %.4f %.4f l", sp[1], yb, sp[2], yb) end
    end
    if #parts > 0 then
      put(pre, "underline", 0, string.format("%s %s w 0 J %s S", u.color, bp(u.w), table.concat(parts, " ")))
    end
  end

  local text_first, text_last = first, last
  if st.halo then
    local paths = halo_paths(box, first, last)
    if paths ~= "" then
      local body = string.format("%s %s w 1 J 1 j\n%s\nS", st.halo.color, bp(2 * st.halo.offset), paths)
      if st.halo.crown then
        body = string.format("%s %s w 1 J 1 j\n%s\nS\n", st.halo.crown.color, bp(2 * st.halo.reach), paths) .. body
      end
      put(pre, "halo", 0, body)
    end
  end
  do
    -- q y Q deben quedar en la misma posición horizontal: LuaTeX coloca el origen del literal con
    -- un cm antes y otro después, y un Q entre ambos descuadraría el resto de la línea.
    local q, Q = wrap_nodes("text")
    if q then
      local back, fwd = node.new("kern"), node.new("kern")
      back.kern, fwd.kern = -w, w
      pre[#pre + 1] = q
      post[#post + 1] = back; post[#post + 1] = Q; post[#post + 1] = fwd
    end
  end

  if st.strike and st.strike.color then
    local y = g.xh * st.strike.pos
    lit_layer(post, "strike", -w, string.format("%s %s w %s %s m %s %s l S", st.strike.color,
      bp(st.strike.w), bp(-w), bp(y), "0", bp(y)))
  end
  if st.box and st.box.border_w > 0 and st.box.border then
    lit_layer(post, "border", -w, string.format("%s %s w %s S", st.box.border, bp(st.box.border_w),
      rrect(-w - pad_x, -d - pad_b, pad_x, h + pad_t, st.box.radius)))
  end

  for _, l in ipairs(pre) do box.head = node.insert_before(box.head, text_first, l) end
  local tail_node = text_last
  -- los trazos de "post" van fuera de un /ActualText que acabe justo aqui (poppler descarta el reemplazo si lleva
  -- el borde dentro)
  while tail_node.next and tail_node.next.id == node.id("whatsit") and tail_node.next.subtype == node.subtype("pdf_literal")
        and tail_node.next.data == "EMC" do
    tail_node = tail_node.next
  end
  for _, l in ipairs(post) do node.insert_after(box.head, tail_node, l); tail_node = l end
end

-- skip: run de la caja atomica que se esta recorriendo; sus segmentos con ese mismo run ya los dibuja el padre.
local function visit(box, skip)
  local list = box.head
  if not list then return end
  if box.id == H then
    local segs, cur = {}, nil
    local function close() cur = nil end
    local n = list
    while n do
      local visible = n.id == G or n.id == H or n.id == R
      local run = node.has_attribute(n, attr_run)
      if visible then
        if run and run > 0 then
          if cur and cur.run ~= run then close() end
          if not cur then
            cur = { first = n, last = n, run = run, style = node.has_attribute(n, attr_style) }
            segs[#segs + 1] = cur
          end
          cur.last = n
        else
          close()
        end
      elseif cur and not (n.id == S or n.id == K or n.id == P or n.id == D or n.id == W) then
        close()
      end
      n = n.next
    end
    for i = #segs, 1, -1 do if segs[i].run ~= skip then apply(box, segs[i]) end end
  end
  for child in node.traverse(box.head) do
    -- una caja con efecto dentro de una línea es un elemento más de su segmento; dentro de una caja
    -- vertical (líneas de un bloque de código) es una línea que se recorre por su cuenta
    local atomic = box.id == H and child.id == H and (node.has_attribute(child, attr_run) or 0) > 0
    if child.id == H or child.id == V then
      -- una caja atomica se dibuja entera como parte del segmento de su efecto, pero puede envolver
      -- palabras con otros efectos (p. ej. codigo en linea dentro de la palabra de un enlace)
      if atomic then visit(child, node.has_attribute(child, attr_run)) else visit(child) end
    end
  end
end

luatexbase.add_to_callback("pre_output_filter", function(head)
  for n in node.traverse(head) do
    if n.id == H or n.id == V then visit(n) end
  end
  return shape_pass(head)
end, "fxlib")

-- Cabeceras y pies se añaden dentro de la rutina de salida, después de pre_output_filter: el kernel de
-- LaTeX ofrece pre_shipout_filter con la página completa. En LuaTeX plano no existe y basta con la pasada anterior.
if luatexbase.callbacktypes and luatexbase.callbacktypes.pre_shipout_filter then
  luatexbase.add_to_callback("pre_shipout_filter", function(head) return shape_pass(head) end, "fxlib_shape")
end

return fx
