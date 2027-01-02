-- Todos los bloques usan las filas que genera Pandoc/Skylighting, incluso
-- sin lenguaje. default es el lexer neutro; si se solicita none, se antepone
-- a cualquier lenguaje para conservar la presentación sin resaltar.
local ansi = dofile(pandoc.path.join({pandoc.path.directory(PANDOC_SCRIPT_FILE), "ansi-art.lua"}))

local function escape(s)
  return (s:gsub("[&<>\"]", {['&']='&amp;', ['<']='&lt;', ['>']='&gt;', ['"']='&quot;'}))
end

local art_id = 0
local function art_block(el)
  local plain, styles = ansi.parse(el.text)
  art_id = art_id + 1
  local id = el.identifier ~= "" and escape(el.identifier) or "ansi-art-" .. art_id
  local numbered = el.classes:includes("numberLines") or el.classes:includes("number-lines") or el.classes:includes("number")
  local out = {'<div class="sourceCode" id="' .. id .. '"><pre class="sourceCode old-terminal ascii-art'
    .. (numbered and ' numberSource' or '') .. '"><code class="sourceCode">'}
  local offset = 1
  if plain:sub(-1) ~= "\n" then plain = plain .. "\n" end
  for line in plain:gmatch("(.-)\n") do
    out[#out+1] = '<span>'
    local pos = 1
    while pos <= #line do
      local style, stop = styles[offset+pos-1], pos + 1
      while stop <= #line and styles[offset+stop-1] == style do stop = stop + 1 end
      local text = escape(line:sub(pos, stop-1))
      if style then
        local vars = (style.fg and '--ansi-fg:#' .. style.fg .. ';' or '')
          .. (style.bg and '--ansi-bg:#' .. style.bg .. ';' or '')
        out[#out+1] = '<span class="ansi-color" style="' .. vars .. '">' .. text .. '</span>'
      else
        out[#out+1] = text
      end
      pos = stop
    end
    out[#out+1] = '</span>\n'
    offset = offset + #line + 1
  end
  out[#out+1] = '</code></pre></div>'
  return pandoc.RawBlock("html", table.concat(out))
end

function CodeBlock(el)
  if el.classes:includes("old-terminal") and el.classes:includes("ascii-art") then
    return art_block(el)
  end
  if os.getenv("MD_CHROMIUM_HIGHLIGHT") == "none" then
    el.classes:insert(1, "default")
  elseif not el.classes:includes("default") then
    el.classes:insert("default")
  end
  return el
end
