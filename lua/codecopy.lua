-- codecopy.lua: margen de los bloques de código (ancla de copia, números de línea y su color).
--
-- Con MD_CODE_COPY=1 el código se dibuja como forma (fx "shape") y no es texto. Cada línea lógica lleva en el
-- margen un "ancla": un glifo real y discreto, envuelto en un Span con /ActualText. Al copiar, el visor sustituye
-- el ancla por el texto de la línea. El texto lo da el filtro Lua de Pandoc (UTF-16 en hexadecimal), que es quien
-- conoce la línea entera antes de partirla en filas.
--
-- Uso desde TeX, dentro del margen de cada fila (\MDGutterBox):
--   \directlua{codecopy.gutter_open("FEFF...")} ... \directlua{codecopy.gutter_close()}   ancla con ActualText
--   \directlua{codecopy.tint()} ... \directlua{codecopy.untint()}                         solo color (sin ActualText)
-- Los números de línea y las marcas de continuación van fuera del Span: nunca llegan al texto copiado.

local codecopy = {}

local W = node.id("whatsit")
local literal = node.subtype("pdf_literal")

local color = "0.6"

local function fill(c) return c .. (select(2, c:gsub("%S+", "")) == 3 and " rg" or " g") end
function codecopy.color(c) color = c end

local function emit(data)
  local w = node.new(W, literal)
  w.mode, w.data = 2, data
  node.write(w)
end

function codecopy.gutter_open(hex) emit("/Span << /ActualText <" .. hex .. "> >> BDC " .. fill(color)) end
function codecopy.gutter_close() emit("0 g EMC") end

-- Sin ancla de texto (código como texto) solo se tiñen el ancla y los números, que van como forma.
function codecopy.tint() emit(fill(color)) end
function codecopy.untint() emit("0 g") end

return codecopy
