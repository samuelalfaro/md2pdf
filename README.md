# md2pdf
Colección de scripts, para convertir Markdown a PDF de distintas formas

## md2pdf_v5.sh

Convierte un `.md` en un PDF de archivo (PDF/A-2u por defecto; también PDF/A-1b y PDF/A-3u) con Pandoc,
un filtro Lua y LuaLaTeX. Nació para conservar conversaciones con IA como
«píldoras de conocimiento»: preguntas como citas, respuestas debajo, estructura
semántica intacta y texto Unicode/emoji que sobreviva a copiar y pegar.

El script `md2pdf_v5.sh` genera el preámbulo LaTeX y carga los módulos Lua de la carpeta [lua/](lua/), que debe
estar a su lado (o donde diga `MD2PDF_LUA_DIR`). El PDF se escribe junto al `.md`.

### Qué hace

- Fuentes por nivel de encabezado (H1–H6) y cascada de respaldo por contexto
  (cuerpo, cita, código, rejilla) hasta llegar a UnifontEx como última red.
- Emojis en color como PDF vectoriales de OpenMoji, con `ActualText` para que el texto siga siendo texto.
- Bloques de código en rejilla, celda a celda, con las columnas alineadas aunque cada glifo venga de una
  fuente distinta; con margen (ancla de copia y números de línea opcionales) y líneas largas partidas.
- Cortes de página en el código por líneas en blanco, con párrafos sin huérfanas ni viudas
  y rótulos pegados a su contenido.
- Copiar el código desde el PDF con Ctrl+A, Ctrl+C: el texto de cada línea se recupera aunque el código
  esté dibujado como formas (ver [Copiar código](#copiar-código-desde-el-pdf)).
- Enlaces subrayados con salto de tinta y halo, y código en línea con contorno, dibujados con la librería
  de efectos `fxlib` (solo colores planos y recortes: sin transparencias, válido hasta PDF/A-1).
- Comprobación estricta de recursos: si falta una fuente, falla con la lista de lo que falta
  (no cae en silencio a otra fuente).

### Uso

```bash
./md2pdf_v5.sh fichero.md
PDF_A_STANDARD=a-1b ./md2pdf_v5.sh fichero.md              # PDF/A-1b (PDF 1.4)
MD_CODE_COPY=1 MD_CODE_LINENUMBERS=1 ./md2pdf_v5.sh fichero.md   # código como formas, copiable por ancla, con números
```

### Bloques de código

Todos los bloques van por la rejilla, sea cual sea su clase: `terminal`, `console`, `output`, `shell`,
`session`, `grid`, `textgrid` y `screen` se aceptan, pero ya no cambian el resultado.

- **Margen.** Cada línea lógica lleva un *ancla* (por defecto `│`, en gris) y, si se pide, su número de línea
  (algo más pequeño que el código, del mismo gris). El margen es igual con el código como texto o como forma.
- **Líneas largas.** Se parten por celdas al ancho disponible. La primera fila lleva el margen; las siguientes
  llevan en el margen una marca de continuación (`↳`) y el texto sangrado: la sangría de la línea más
  `MD_CODE_WRAP_INDENT` celdas. La marca y los números son formas: no se seleccionan ni se copian.
- **Líneas en blanco.** Con margen son filas numeradas. El corte de página natural cae después del blanco,
  nunca antes, para que no quede un blanco arriba de la página.

### Copiar código desde el PDF

`MD_CODE_COPY` decide cómo se copia el código y qué función tiene el ancla:

| `MD_CODE_COPY` | Código | Ancla | `ActualText` |
|---|---|---|---|
| `0` (por defecto) | texto del PDF | forma, no seleccionable | no |
| `1` | formas (contornos de glifo, sin texto) | texto real, seleccionable | sí: el texto de la línea |

Con `1`, al seleccionar y copiar, el visor sustituye cada ancla por el texto de su línea. El ancla se apaga solo
si se indica explícitamente (`MD_CODE_ANCHOR=` vacío o `0`); con `MD_CODE_COPY=1` y sin ancla el código no se
podría copiar, y el script lo avisa.

Cada visor interpreta el texto a su manera; no es un defecto del PDF. Lo observado hasta ahora:

- xreader respeta el texto de cada línea, pero aplica normalización de compatibilidad Unicode al copiar.
- Chromium conserva las líneas, pero colapsa espacios y tabuladores y pierde las líneas en blanco finales de página.
- Firefox, Ghostscript y versiones antiguas de `mutool` pegan el ancla en lugar del texto.
- Las líneas en blanco al final de página varían según el visor.
- Los tabuladores se expanden a espacios en el texto de copia. Para el texto exacto,
  `MD_ATTACH_SOURCE=1` adjunta el Markdown original (experimental, ver la tabla de variables).

### PDF/A

| `PDF_A_STANDARD` | PDF | Notas |
|---|---|---|
| `a-2u` (por defecto) | 1.7 | se omite el `/CIDSet` que escribe LuaTeX, que veraPDF rechaza |
| `a-1b` | 1.4 | conserva el `/CIDSet` (en PDF/A-1 es obligatorio); ver abajo los emoji |
| `a-3u` | 1.7 | el único que admite adjuntos; solo se usa con `MD_ATTACH_SOURCE` (experimental) |

Validados con veraPDF 1.30.4 (perfiles 1b y 2u): sin fallos en `tests/UTF-8-demo.md` (con y sin código como formas)
y en `tests/enlaces_stress.md` (1b).

**Emoji en color y PDF/A-1.** Los PDF de OpenMoji traen un grupo de transparencia en la página, y PDF/A-1 lo
prohíbe. Con `a-1*`, el script lo neutraliza al copiar cada asset, lo que exige `qpdf`. Es un parche (deuda
técnica): la solución buena es regenerar la carpeta de emojis sin el grupo con
[tools/openmoji-sin-grupo.sh](tools/openmoji-sin-grupo.sh) y quitar el parche.

### Requisitos

- Probado en Linux Mint con TeX Live 2023 (LuaHBTeX 1.17) y pandoc 3.15. También se ha usado en Git Bash (Windows).
- v5: `bash`, `pandoc`, `lualatex`. `qpdf` con `PDF_A_STANDARD=a-1*` y emojis en color (ver arriba).
- v3: `bash`, `pandoc`, `chromium` y `qpdf` (por defecto); `MD_QPDF=0` omite el postprocesado.
  QPDF compacta la estructura del PDF sin redibujar las páginas; con `DEBUG=1` se conserva el original.
  `pdffonts` (poppler-utils) es opcional: permite inspeccionar las fuentes del PDF final en el log.
- La carpeta [lua/](lua/) junto al script, o `MD2PDF_LUA_DIR`.
- Las fuentes **no** van en el repositorio: Fira Sans, Abyssinica SIL, Ubuntu Mono, OpenMoji (black glyf) y UnifontEx.
  Por defecto se buscan en `~/.local/share/md2pdf/fonts/` (Linux) con los nombres de fichero exactos
  que espera el script; los PDFs de OpenMoji, en `~/.local/share/md2pdf/openmoji-pdf-rgb`.
- Licencias de lo anterior: ver [NOTICE.md](NOTICE.md).

### Variables de entorno

| Variable | Por defecto | Para qué |
|---|---|---|
| `MD_USER_FONTS_PATH` | según plataforma | carpeta de fuentes |
| `OPENMOJI_IMG_DIR` | según plataforma | PDFs de OpenMoji |
| `MD_COLOR_EMOJI` | `1` | `0` desactiva los emojis en color |
| `MD_FONT_FILES` | `strict` | `lenient` permite caer a fuentes del sistema |
| `PDF_A_MODE` | `1` | genera PDF/A |
| `PDF_A_STANDARD` | `a-2u` | `a-1b`, `a-2u` o `a-3u` |
| `PDF_A_LANG` | `es-ES` | idioma de los metadatos XMP |
| `MD_CODE_COPY` | `0` | `1` = código como formas, copia por el ancla con `ActualText` |
| `MD_CODE_ANCHOR` | `│` | glifo del ancla en el margen; vacío o `0` = sin ancla |
| `MD_CODE_ANCHOR_COLOR` | `0.6` | gris (`g`) o color (`r g b`, 0–1) del ancla, los números y la marca |
| `MD_CODE_LINENUMBERS` | `0` | `1` = números de línea (siempre forma, nunca se copian) |
| `MD_CODE_LINENUMBER_SIZE` | código − 2 pt | tamaño de los números |
| `MD_CODE_WRAP_INDENT` | `8` | celdas que sangran el texto de las filas de continuación |
| `MD_CODE_WRAP_MARK` | `↳` | marca de continuación en el margen; vacío = sin marca |
| `MD_ATTACH_SOURCE` | `0` | **Experimental, sin validar.** `1` = adjunta el Markdown original; no se ha comprobado qué nivel de conformidad PDF/A exige ni se ha pasado por veraPDF |
| `MD_FOOTER_SHAPE` | `0` | `1` = el número de página se dibuja como forma (no se copia) |
| `MD2PDF_LUA_DIR` | `lua/` junto al script | módulos Lua |
| `MD_CODE_SMART_BREAKS` | `1` | cortes de página inteligentes en el código |
| `MD_BREAK_BASE` / `MD_BREAK_BOX` | `300` / `5000` | penalización entre filas / entre filas con trazos de caja |
| `MD_SELNOLIG` | `1` | `0` quita el paquete `selnolig` |
| `MD_TMP_ROOT` | `/tmp` o `/c/TMP` | raíz de temporales |
| `DEBUG` | `1` | conserva los temporales |
| `VERBOSE` | `0` | muestra los logs en vivo |

La cabecera del script lista más variables (fuentes por rol, espaciados, viñetas…); algunas de
esa lista están desactualizadas respecto al código.

### Estructura del repositorio

- `md2pdf_v5.sh`: el script (LuaLaTeX). `md2pdf_v3.sh` y `md2pdf-chromium.css`: la variante con HTML y Chromium.
- `lua/`: `filter.lua` (filtro de Pandoc), `fxlib.lua` (efectos de enlaces y código en línea),
  `ttfglyph.lua` (contornos de glifo TrueType), `codecopy.lua` (margen y ancla), `gridwrap.lua` (líneas largas).
- `tests/`: documentos de prueba y sus PDF. `tools/`: utilidades de un solo uso. `docker/` y `Dockerfile`: la imagen.
- `lab/`: bancos de pruebas de los experimentos (copia de código, efectos, contornos de glifo).

### Pruebas

Los `.md` de [tests/](tests/) cubren casos difíciles; el detalle está en [tests/README.md](tests/README.md).

## The Breakfast Club

Cada tipografía hace de personaje de *The Breakfast Club*: Fira Sans es Brian, UnifontEx es Andrew,
Abyssinica SIL es Allison, OpenMoji es Claire y Ubuntu Mono es Bender.

## Licencia

La licencia [WTFPL v2](LICENSE) se aplica **únicamente al código original de md2pdf
publicado en este repositorio**, salvo indicación expresa de otra licencia en un componente.
No se extiende a las obras, recursos ni dependencias de terceros.

- Las tipografías ([Fira Sans](https://github.com/bBoxType/FiraSans),
  [Abyssinica SIL](https://github.com/silnrsi/font-abyssinica),
  [Ubuntu Mono](https://canonical.com/legal/font-licence) y
  [UnifontEx](https://github.com/stgiga/UnifontEX)) conservan las licencias y
  derechos de sus respectivos titulares. Lo mismo se aplica a los gráficos y fuentes
  de [OpenMoji](https://github.com/hfg-gmuend/openmoji), bajo CC BY-SA 4.0,
  incluidas sus versiones convertidas a PDF. Véase [NOTICE.md](NOTICE.md).
- Los Markdown de ejemplo y sus PDF pueden contener obras ajenas, utilizadas como
  material de prueba. Se mantiene la atribución y la licencia de cada obra:
  [UTF-8-demo](https://www.cl.cam.ac.uk/~mgk25/ucs/examples/UTF-8-demo.txt) de
  Markus Kuhn (CC BY, versión no indicada en el original);
  [math.js de bici](https://github.com/kenperlin/bici/blob/main/core/js/math.js)
  de Ken Perlin (MIT según el
  [package.json del proyecto](https://github.com/kenperlin/bici/blob/main/package.json));
  e [Improved Noise](https://mrl.cs.nyu.edu/~perlin/noise/) de Ken Perlin
  (copyright 2002; no se ha localizado una licencia explícita de redistribución
  para esa implementación concreta). La atribución no sustituye al permiso:
  los materiales cuya licencia no esté acreditada quedan fuera de WTFPL y
  no deben redistribuirse sin verificar la autorización correspondiente.

### Distribución de la imagen Docker

La imagen reúne programas y recursos independientes; no se ofrece su contenido
íntegro bajo WTFPL. El hecho de empaquetarlos juntos no cambia las licencias
individuales (véase, por ejemplo, la [sección 5 de GPLv3](https://www.gnu.org/licenses/gpl-3.0.html#section5)
y las [FAQ de Creative Commons sobre colecciones](https://creativecommons.org/faq/#if-i-create-a-collection-that-includes-a-work-offered-under-a-cc-license-which-licenses-may-i-choose-for-the-collection)).

Antes de publicar una imagen binaria se deberán incluir las licencias completas,
los avisos de copyright y las atribuciones de los componentes distribuidos
(incluidas las fuentes y OpenMoji), además de facilitar el código fuente
correspondiente cuando lo exijan sus licencias. Publicar un Dockerfile no
equivale a cumplir todas las obligaciones de redistribución de una imagen.
Los documentos de prueba no forman parte de la imagen.

Si se incorpora iText Core Community como biblioteca de un futuro motor Java,
el módulo que lo utilice deberá distribuirse conforme a
[AGPLv3 y las condiciones de iText](https://itextpdf.com/how-buy/AGPLv3-license)
(o con una licencia comercial adecuada). Esto no implica relicenciar los
otros motores independientes por compartir la misma imagen. VeraPDF puede
ejecutarse como herramienta CLI independiente, bajo su propia licencia
[GPLv3+ o MPLv2+](https://github.com/veraPDF/veraPDF-apps).
