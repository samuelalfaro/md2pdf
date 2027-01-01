-- Colores SGR ANSI, no emulador de terminal: no ejecuta OSC, CSI de cursor ni
-- comandos. Devuelve únicamente texto visible y un estilo por byte de UTF-8.
local ansi = {}
local ESC = string.char(27)
local palette = {
  "000000", "AA0000", "00AA00", "AA5500", "0000AA", "AA00AA", "00AAAA", "AAAAAA",
  "555555", "FF5555", "55FF55", "FFFF55", "5555FF", "FF55FF", "55FFFF", "FFFFFF",
}
local levels = {0, 95, 135, 175, 215, 255}

local function rgb(r, g, b)
  local function valid(n) return n and n >= 0 and n <= 255 and n % 1 == 0 end
  if valid(r) and valid(g) and valid(b) then
    return string.format("%02X%02X%02X", r, g, b)
  end
end

local function indexed(n)
  if not n or n < 0 or n > 255 or n % 1 ~= 0 then return nil end
  if n < 16 then return palette[n+1] end
  if n < 232 then
    local i = n - 16
    return rgb(levels[i // 36 + 1], levels[(i // 6) % 6 + 1], levels[i % 6 + 1])
  end
  local v = 8 + 10 * (n - 232)
  return rgb(v, v, v)
end

local function sgr(state, params)
  local p = {}
  for v in (params .. ";"):gmatch("(.-);") do p[#p+1] = tonumber(v) or 0 end
  local i = 1
  while i <= #p do
    local n = p[i]
    if n == 0 then state.fg, state.bg, state.reverse = nil, nil, false
    elseif n == 7 then state.reverse = true
    elseif n == 27 then state.reverse = false
    elseif n == 39 then state.fg = nil
    elseif n == 49 then state.bg = nil
    elseif n >= 30 and n <= 37 then state.fg = palette[n-30+1]
    elseif n >= 40 and n <= 47 then state.bg = palette[n-40+1]
    elseif n >= 90 and n <= 97 then state.fg = palette[n-90+9]
    elseif n >= 100 and n <= 107 then state.bg = palette[n-100+9]
    elseif n == 38 or n == 48 then
      local target = n == 38 and "fg" or "bg"
      local mode, color = p[i+1]
      if mode == 5 then color = indexed(p[i+2]); i = i + 2
      elseif mode == 2 then color = rgb(p[i+2], p[i+3], p[i+4]); i = i + 4
      else
        -- Un modo extendido desconocido no convierte sus argumentos en otros SGR.
        break
      end
      if color then state[target] = color end
    end
    -- Negrita, cursiva y otros atributos no cromáticos no se aplican.
    i = i + 1
  end
end

function ansi.parse(input)
  input = input:gsub("\r\n", "\n"):gsub("\r", "\n")
  local state, out, styles, length = {}, {}, {}, 0
  local active
  local function update()
    local fg, bg = state.fg, state.bg
    if state.reverse then fg, bg = bg or "FFFFFF", fg or "000000" end
    active = (fg or bg) and {fg = fg, bg = bg} or nil
  end
  local function append(s)
    if s == "" then return end
    out[#out+1] = s
    if active then for i = 1, #s do styles[length+i] = active end end
    length = length + #s
  end
  local pos = 1
  while pos <= #input do
    local a = input:find("[%z\1-\8\11\12\14-\31\127]", pos)
    if not a then append(input:sub(pos)); break end
    append(input:sub(pos, a-1))
    local param, finish = input:match("^" .. ESC .. "%[([%d;]*)m()", a)
    if param then
      sgr(state, param); update(); pos = finish
    else
      -- Un control no soportado se representa de forma visible, nunca se ejecuta
      -- ni se deja dentro del texto copiable (p. ej. ESC -> U+241B).
      local cp = input:byte(a)
      append(utf8.char(cp == 127 and 0x2421 or 0x2400 + cp))
      pos = a + 1
    end
  end
  return table.concat(out), styles
end

return ansi
