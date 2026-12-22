-- fxlib.lua: efectos de texto para LuaTeX (laboratorio). Sin dependencias de md2pdf.
--
-- Orden de pintado de cada segmento (una línea de una pasada de texto con el mismo efecto):
--   1 fondo de la caja      2 línea de subrayado     3 halo (texto con trazo)
--   4 texto normal          5 tachado                6 borde de la caja
--
-- Estilo (fx.define): todas las medidas admiten número (pt) o cadena con unidad ("1.5pt", "0.3mm"):
--   box       = { radius, border_w, border_color, fill, pad_x, pad_y }
--   underline = { offset, w, color }            offset: distancia de la línea a la línea base
--   halo      = { offset, color }               offset: distancia a la envolvente del glifo
--   strike    = { w, color, pos }               pos: fracción de la altura de x (0.5 = centro)
-- Colores: "g" (gris) o "r g b" con valores 0-1. Un campo ausente desactiva el efecto.

local fx = {}

local H, V = node.id("hlist"), node.id("vlist")
local G, R = node.id("glyph"), node.id("rule")
local S, K = node.id("glue"), node.id("kern")
local P, D, W = node.id("penalty"), node.id("disc"), node.id("whatsit")

local attr_style = luatexbase.attributes.FxStyle
local attr_run   = luatexbase.attributes.FxRun
local styles, run_count = {}, 0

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
              fill = color(b.fill, false), pad_x = len(b.pad_x, 0), pad_y = len(b.pad_y, 0) }
  end
  if spec.underline then
    local u = spec.underline
    s.underline = { offset = len(u.offset, tex.sp("1.2pt")), w = len(u.w, tex.sp("0.4pt")), color = color(u.color or "0", true) }
  end
  if spec.halo then
    local h = spec.halo
    s.halo = { offset = len(h.offset, tex.sp("1pt")), color = color(h.color or "1", true) }
  end
  if spec.strike then
    local t = spec.strike
    s.strike = { w = len(t.w, tex.sp("0.4pt")), color = color(t.color or "0", true), pos = t.pos or 0.5 }
  end
  styles[#styles + 1] = s
  styles[name] = #styles
end

function fx.begin(name)
  assert(styles[name], "fx: estilo no definido: " .. tostring(name))
  run_count = run_count + 1
  tex.attribute[attr_style] = styles[name]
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

-- Mueve los nodos reales a un formulario y lo coloca dos veces: trazo (halo) y relleno.
-- Devuelve la caja de anchura cero con el halo y el nodo del texto normal, o nil si no se puede.
local function halo_pair(box, first, last, st, margin)
  local lit_sub = node.subtype("pdf_literal")
  local n = first
  while n do
    if n.id == W and n.subtype ~= lit_sub then return nil end
    if n == last then break end
    n = n.next
  end
  local reg = tex.count["FxBoxNum"]
  local prev, nxt = first.prev, last.next
  last.next = nil; first.prev = nil
  if prev then prev.next = nxt else box.head = nxt end
  if nxt then nxt.prev = prev end
  local seg = node.new("hlist")
  seg.head = first
  seg.width = node.dimensions(box.glue_set, box.glue_sign, box.glue_order, first, nil)
  seg.height, seg.depth = box.height, box.depth
  seg.glue_set, seg.glue_sign, seg.glue_order = box.glue_set, box.glue_sign, box.glue_order
  tex.setbox("global", reg, seg)
  local idx = tex.saveboxresource(reg, "", "", true, nil, margin)
  tex.setbox("global", reg, nil)
  local on  = lit(string.format("/Span <</ActualText <FEFF>>> BDC %s %s w 1 J 1 j 1 Tr", st.halo.color, bp(2 * st.halo.offset)))
  local off = lit("0 Tr EMC")
  local use1 = tex.useboxresource(idx)
  on.next = use1; use1.prev = on; use1.next = off; off.prev = use1
  local halo = node.new("hlist")
  halo.head = on
  halo.width, halo.height, halo.depth = 0, 0, 0
  local solid = tex.useboxresource(idx)
  halo.next = solid; solid.prev = halo
  solid.next = nxt; if nxt then nxt.prev = solid end
  if prev then prev.next = halo; halo.prev = prev else box.head = halo; halo.prev = nil end
  return halo, solid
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

local function apply(box, seg)
  local first, last, st = seg.first, seg.last, styles[seg.style]
  local w, h, d = node.dimensions(box.glue_set, box.glue_sign, box.glue_order, first, last.next)
  if w <= 0 then return end
  local before, after = {}, {}
  local pad_x = st.box and st.box.pad_x or 0
  local pad_y = st.box and st.box.pad_y or 0

  if st.box and st.box.fill then          -- 1 fondo
    before[#before + 1] = lit(string.format("q %s %s f Q", st.box.fill,
      rrect(-pad_x, -d - pad_y, w + pad_x, h + pad_y, st.box.radius)))
  end
  if st.underline then                    -- 2 subrayado
    before[#before + 1] = lit(string.format("q %s %s w 0 %s m %s %s l S Q", st.underline.color,
      bp(st.underline.w), bp(-st.underline.offset), bp(w), bp(-st.underline.offset)))
  end
  if st.strike then                       -- 5 tachado (centro entre la línea base y la altura de x)
    local y = xheight(first, last) * st.strike.pos
    after[#after + 1] = lit(string.format("q %s %s w %s %s m %s %s l S Q", st.strike.color,
      bp(st.strike.w), bp(-w), bp(y), "0", bp(y)))
  end
  if st.box and st.box.border_w > 0 and st.box.border then   -- 6 borde
    after[#after + 1] = lit(string.format("q %s %s w %s S Q", st.box.border, bp(st.box.border_w),
      rrect(-w - pad_x, -d - pad_y, pad_x, h + pad_y, st.box.radius)))
  end

  local tail_node = last
  if st.halo then                         -- 3 y 4 halo + texto normal
    local margin = st.halo.offset + tex.sp("2pt")
    local halo, solid = halo_pair(box, first, last, st, margin)
    if halo then tail_node = solid; first = halo end
  end
  for _, l in ipairs(before) do box.head = node.insert_before(box.head, first, l) end
  for _, l in ipairs(after) do node.insert_after(box.head, tail_node, l); tail_node = l end
end

local function visit(box)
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
    for i = #segs, 1, -1 do apply(box, segs[i]) end
  end
  for child in node.traverse(box.head) do
    local atomic = child.id == H and (node.has_attribute(child, attr_run) or 0) > 0
    if (child.id == H or child.id == V) and not atomic then visit(child) end
  end
end

luatexbase.add_to_callback("pre_output_filter", function(head)
  for n in node.traverse(head) do
    if n.id == H or n.id == V then visit(n) end
  end
  return head
end, "fxlib")

return fx
