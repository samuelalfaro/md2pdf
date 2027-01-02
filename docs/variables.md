# Variables de entorno (v5)

[← md2pdf](../README.md)

Las de EPUB están en [EPUB 3](epub.md); las de tablas, en [Tablas](tablas.md); las de cabecera y pie, en
[Encabezados y pies](encabezados-y-pies.md).

| Variable | Por defecto | Para qué |
|---|---|---|
| `MD_USER_FONTS_PATH` | según plataforma | carpeta de fuentes |
| `OPENMOJI_IMG_DIR` | según plataforma | PDFs de OpenMoji |
| `MD_COLOR_EMOJI` | `1` si están los PDF de OpenMoji | `0` desactiva los emojis en color; código siempre en negro |
| `MD_FONT_FILES` | `strict` | `lenient` permite caer a fuentes del sistema |
| `MD_MATH_FONT_FILE` | `FiraMath-Regular.otf` | fichero de la fuente matemática (v5) |
| `MD_MATH_FONT_NAME` | `Fira Math` | nombre de respaldo si falta el fichero y `MD_FONT_FILES=lenient` |
| `PDF_A_MODE` | `1` | genera PDF/A |
| `PDF_A_STANDARD` | `a-2u` | `a-1b`, `a-2u` o `a-3u` |
| `PDF_A_LANG` | `es-ES` | idioma de los metadatos XMP |
| `MD_VERAPDF` | `0` | 1 valida el PDF/A final con veraPDF |
| `VERAPDF` | `verapdf` | ejecutable o ruta al lanzador de veraPDF |
| `MD_CODE_COPY` | `0` | `1` = código como formas, copia por el ancla con `ActualText` |
| `MD_CODE_ANCHOR` | `│` | glifo del ancla en el margen; vacío o `0` = sin ancla |
| `MD_CODE_ANCHOR_COLOR` | `0.6` | gris (`g`) o color (`r g b`, 0–1) del ancla, los números y la marca |
| `MD_CODE_LINENUMBERS` | `0` | `1` = números de línea (siempre forma, nunca se copian) |
| `MD_CODE_LINENUMBER_SIZE` | código − 2 pt | tamaño de los números |
| `MD_CODE_WRAP_INDENT` | `8` | celdas que sangran el texto de las filas de continuación |
| `MD_CODE_WRAP_MARK` | `↳` | marca de continuación en el margen; vacío = sin marca |
| `MD_LINK_COPY` | `0` | `1` = al copiar un enlace `[texto](url)` se pega con su destino (ver [Copiar enlaces](codigo-y-enlaces.md#copiar-enlaces)) |
| `MD_FIELD_FONT_FILE` | `UbuntuMono-R.ttf` | fuente (TTF) de los campos de formulario; se incrusta completa |
| `MD_FIELD_FILL_GRAY` / `MD_FIELD_BORDER_GRAY` | `0.95` / `0.45` | gris del fondo y del borde inferior de los campos |
| `MD_FIELD_BORDER_WIDTH` | `0.5pt` | grosor del borde inferior de los campos |
| `MD_ATTACH_SOURCE` | `0` | **Experimental, sin validar.** `1` = adjunta el Markdown original; no se ha comprobado qué nivel de conformidad PDF/A exige ni se ha pasado por veraPDF |
| `MD_HEADER_FOOTER_COPY` | `0` | `0` = encabezados y pies como formas; `1` = texto copiable |
| `MD2PDF_LUA_DIR` | `lua/` junto al script | módulos Lua |
| `MD_CODE_SMART_BREAKS` | `1` | cortes de página inteligentes en el código |
| `MD_BREAK_BASE` / `MD_BREAK_BOX` | `300` / `5000` | penalización entre filas / entre filas con trazos de caja |
| `MD_SELNOLIG` | `1` | `0` quita el paquete `selnolig` |
| `MD_TMP_ROOT` | `/tmp` o `/c/TMP` | raíz de temporales |
| `DEBUG` | `1` | conserva los temporales |
| `VERBOSE` | `0` | muestra los logs en vivo |
