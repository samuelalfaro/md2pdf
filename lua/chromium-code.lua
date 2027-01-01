-- Todos los bloques usan las filas que genera Pandoc/Skylighting, incluso
-- sin lenguaje. default es el lexer neutro; si se solicita none, se antepone
-- a cualquier lenguaje para conservar la presentación sin resaltar.
function CodeBlock(el)
  if os.getenv("MD_CHROMIUM_HIGHLIGHT") == "none" then
    el.classes:insert(1, "default")
  elseif not el.classes:includes("default") then
    el.classes:insert("default")
  end
  return el
end
