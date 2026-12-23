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
--
-- Recorte (clip par-impar, sin transparencia): subrayado, tachado y borde de caja admiten
--   cut = { "box", "underline", "halo", "text", "strike" }   capas inferiores a recortar
--   cut_margin = n                                            holgura extra alrededor de la parte
--   color = false                                             la parte no pinta, solo recorta (también en halo)
--   halo.cut solo admite "box" y "underline" y usa SMask (transparencia, PDF/A-2 o posterior)
-- Una parte solo puede recortar capas que se pintan antes que ella (orden de arriba).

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
              cut = b.cut, cut_margin = len(b.cut_margin, 0),
              fill = color(b.fill, false), pad_x = len(b.pad_x, 0), pad_y = len(b.pad_y, 0) }
  end
  if spec.underline then
    local u = spec.underline
    s.underline = { offset = len(u.offset, tex.sp("1.2pt")), w = len(u.w, tex.sp("0.4pt")), color = color(u.color == nil and "0" or u.color or nil, true),
                    cut = u.cut, cut_margin = len(u.cut_margin, 0) }
  end
  if spec.halo then
    local h = spec.halo
    s.halo = { offset = len(h.offset, tex.sp("1pt")), color = color(h.color == nil and "1" or h.color or nil, true), cut = h.cut }
  end
  if spec.strike then
    local t = spec.strike
    s.strike = { w = len(t.w, tex.sp("0.4pt")), color = color(t.color == nil and "0" or t.color or nil, true), pos = t.pos or 0.5,
                cut = t.cut, cut_margin = len(t.cut_margin, 0) }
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
-- El relleno (texto normal) queda en el lugar del tramo; la caja de anchura cero con el halo se
-- devuelve suelta, para que apply() decida dónde va. Devuelve nil, nil si el tramo no se puede mover.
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
  solid.prev = prev; solid.next = nxt
  if prev then prev.next = solid else box.head = solid end
  if nxt then nxt.prev = solid end
  return halo, solid, idx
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
    local x0, y0, x1, y1 = -g.pad_x, -g.d - g.pad_y, g.w + g.pad_x, g.h + g.pad_y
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
  local pad_y = st.box and st.box.pad_y or 0
  local g = { w = w, h = h, d = d, pad_x = pad_x, pad_y = pad_y, st = st, xh = xheight(first, last),
              margin = tex.sp("12pt") + (st.halo and st.halo.offset or 0) + pad_x + pad_y }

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

  -- El halo se prepara primero: su formulario sirve también de máscara para halo.cut.
  local halo_node, solid, idx
  if st.halo then
    halo_node, solid, idx = halo_pair(box, first, last, st, st.halo.offset + tex.sp("2pt"))
  end
  local masked = {}
  if halo_node and st.halo.cut then
    for _, name in ipairs(st.halo.cut) do
      assert(name == "box" or name == "underline", "fx: halo solo recorta 'box' y 'underline' (necesita SMask)")
      masked[name] = true
    end
  end
  local mask_obj, M, X0, Ybot, Wf, Hf
  local function make_mask()
    M = g.margin
    X0, Ybot = -(pad_x + M), -(d + pad_y + M)
    Wf, Hf = w + 2 * (pad_x + M), (h + pad_y + M) - Ybot
    local reg = tex.count["FxBoxNum"]
    local k = node.new("kern"); k.kern = -X0
    local use = tex.useboxresource(idx)
    local off = lit("0 Tr EMC")
    use.next = off; off.prev = use
    local inner = node.new("hlist")
    inner.head = use; inner.width, inner.height, inner.depth = 0, 0, 0
    inner.shift = -(d + pad_y + M)
    k.next = inner; inner.prev = k
    local head = lit(string.format("/Span <</ActualText <FEFF>>> BDC 1 g 0 0 %s %s re f 0 g 0 G %s w 1 J 1 j 1 Tr", bp(Wf), bp(Hf), bp(2 * st.halo.offset)))
    head.next = k; k.prev = head
    local mbox = node.new("hlist")
    mbox.head = head; mbox.width, mbox.height, mbox.depth = Wf, Hf, 0
    tex.setbox("global", reg, mbox)
    mask_obj = pdf.maxobjnum() + 1
    tex.saveboxresource(reg, "/Group << /S /Transparency /CS /DeviceGray >>", "", true)
    tex.setbox("global", reg, nil)
  end
  -- Capa pintada dentro de un formulario con SMask (la máscara contiene el halo en negro).
  local function masked_layer(list, layer, body)
    if not mask_obj then make_mask() end
    local reg = tex.count["FxBoxNum"]
    local content = lit(string.format("q /MDGS gs 1 0 0 1 %s %s cm %s Q", bp(-X0), bp(-Ybot), layer_str(layer, 0, body)))
    local ubox = node.new("hlist")
    ubox.head = content; ubox.width, ubox.height, ubox.depth = Wf, Hf, 0
    tex.setbox("global", reg, ubox)
    local uidx = tex.saveboxresource(reg, "", string.format(
      "/ExtGState << /MDGS << /Type /ExtGState /SMask << /Type /Mask /S /Luminosity /G %d 0 R >> >> >>", mask_obj), true)
    tex.setbox("global", reg, nil)
    local k = node.new("kern"); k.kern = X0
    local use = tex.useboxresource(uidx)
    k.next = use; use.prev = k
    local holder = node.new("hlist")
    holder.head = k; holder.width, holder.height, holder.depth = 0, 0, 0
    holder.shift = -Ybot
    list[#list + 1] = holder
  end
  local function put(list, layer, ox, body)
    if masked[layer] then masked_layer(list, layer, body) else lit_layer(list, layer, ox, body) end
  end

  if st.box and st.box.fill then
    put(pre, "box", 0, string.format("%s %s f", st.box.fill,
      rrect(-pad_x, -d - pad_y, w + pad_x, h + pad_y, st.box.radius)))
  end
  if st.underline and st.underline.color then
    put(pre, "underline", 0, string.format("%s %s w 0 %s m %s %s l S", st.underline.color,
      bp(st.underline.w), bp(-st.underline.offset), bp(w), bp(-st.underline.offset)))
  end

  local text_first, text_last = first, last
  if halo_node then
    text_first, text_last = solid, solid
    if st.halo.color then
      local q, Q = wrap_nodes("halo")
      if q then pre[#pre + 1] = q end
      pre[#pre + 1] = halo_node
      if Q then pre[#pre + 1] = Q end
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
      rrect(-w - pad_x, -d - pad_y, pad_x, h + pad_y, st.box.radius)))
  end

  for _, l in ipairs(pre) do box.head = node.insert_before(box.head, text_first, l) end
  local tail_node = text_last
  for _, l in ipairs(post) do node.insert_after(box.head, tail_node, l); tail_node = l end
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
