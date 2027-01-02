# Fórmulas

[← md2pdf](../README.md)

Se escriben como en Pandoc: `$…$` en línea y `$$…$$` en bloque.

- **v5**: LuaLaTeX con `unicode-math` y **Fira Math** como fuente matemática (`MD_MATH_FONT_FILE`, `MD_MATH_FONT_NAME`),
  con el mismo `Scale=MatchLowercase` que el texto. El fichero `FiraMath-Regular.otf` se busca junto al resto de fuentes.
  Fira Math no incluye `\vdots`, `\ddots`, `\adots`, los alfabetos `\mathcal` y `\mathfrak`, ni `\Re` y `\Im`;
  esos símbolos se toman de la fuente de respaldo (UnifontEx, `MD_FALLBACK_FONT_FILE`) sin añadir ninguna familia nueva.
  Fira Math solo existe en peso normal: las fórmulas dentro de negritas o títulos no engrosan.
  Si LuaLaTeX falla, el pipeline resume los errores (comando desconocido, llaves o `$` sin cerrar) con el fragmento
  afectado y, para los comandos desconocidos, la línea probable del `.md`; el log completo se indica al final.
- **v3**: Pandoc emite MathML (`--mathml`) y Chromium lo compone con la misma fuente. Al imprimir, Chromium incrusta sus glifos
  como Type 3. Una fórmula que el conversor de Pandoc no entiende (un paquete como `mhchem`, un comando desconocido)
  queda como TeX sin interpretar: el pipeline la lista, termina con error y no publica; el PDF (o EPUB) queda en el
  directorio temporal para revisarlo.
- **EPUB**: `md2epub.sh` emite MathML en las dos etapas (`properties="mathml"` en el OPF) y embebe Fira Math junto a las demás fuentes,
  con su licencia (`fonts/licenses/FiraMath-OFL.txt`). Muchos lectores no soportan MathML (MuPDF, Kindle), así que cada
  fórmula lleva también una imagen SVG de respaldo: Chromium compone el MathML, `pdftocairo` lo pasa a SVG y el CSS
  del EPUB muestra el MathML donde hay soporte (`@supports`) y la imagen donde no. El respaldo escala con el texto,
  pero no se parte en líneas ni se puede seleccionar.
- **Copia**: en ambos motores, las fórmulas se copian como los símbolos que se ven; no hay una copia en TeX como
  la del código o los enlaces.

Bancos de prueba: [tests/Formulas.md](../tests/Formulas.md) y [tests/FormulasErrores.md](../tests/FormulasErrores.md).
