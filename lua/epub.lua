-- Segunda etapa de md2epub: el contenido viene del HTML5, no se recompone
-- desde el Markdown; del original conservamos únicamente sus metadatos.
local function clean_div(d)
  if d.identifier=="title-block-header" or d.identifier=="TOC" then
    return {}
  end
  -- Pandoc HTML lee el div contenedor de cada pre resaltado y el pre como
  -- CodeBlock. Al reescribir EPUB se generaría otro div con el mismo id.
  if d.classes:includes("sourceCode") and #d.content==1 and d.content[1].t=="CodeBlock" then
    local c=d.content[1]
    if c.identifier=="" then c.identifier=d.identifier end
    for _,class in ipairs(d.classes) do
      if class~="sourceCode" and not c.classes:includes(class) then c.classes:insert(class) end
    end
    -- sourceCode es una clase de presentación, no un lexer.
    c.classes=c.classes:filter(function(s) return s~="sourceCode" end)
    return c
  end
end
function Pandoc(doc)
  local source=os.getenv("MD_EPUB_SOURCE_MD")
  local explicit_title=doc.meta.title and pandoc.utils.stringify(doc.meta.title)~=""
  if source then
    local f=assert(io.open(source,"rb"))
    local original=pandoc.read(f:read("*a"),"markdown+definition_lists+fenced_code_blocks+backtick_code_blocks+smart")
    f:close()
    for k,v in pairs(original.meta) do doc.meta[k]=v end
    explicit_title=original.meta.title and pandoc.utils.stringify(original.meta.title)~=""
  end
  doc=doc:walk({Div=clean_div})
  if not explicit_title then
    local title
    doc:walk({Header=function(h)
      if not title and h.level==1 then title=pandoc.utils.stringify(h.content) end
    end})
    doc.meta.title=pandoc.MetaString(title or os.getenv("MD_EPUB_FALLBACK_TITLE") or "Documento")
  end
  if not doc.meta.lang or pandoc.utils.stringify(doc.meta.lang)=="" then
    doc.meta.lang=pandoc.MetaString(os.getenv("MD_EPUB_LANG") or "es-ES")
  end
  return doc
end
