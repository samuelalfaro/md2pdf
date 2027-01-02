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

Todos los bloques, con o sin lenguaje, usan la misma presentación: rejilla en v5 y filas HTML alineadas
por Chromium en v3. `txt` (o `default`) es un lexer neutro; los nombres de lenguajes reconocidos conservan
su resaltado. No hace falta ninguna clase para activar la rejilla.

La única clase editorial reservada es `old-terminal`. Combina el lenguaje con esta clase mediante atributos
de cerca estándar de Pandoc:

````markdown
```{.java .old-terminal}
public class Demo {}
```
````

Usa exclusivamente la cara regular de `UnifontExMono.ttf` (sin cascada de fuentes en v5; en v3 se declara
sólo esa cara y Chromium conserva su mecanismo de último recurso para caracteres ausentes). El resto de la
rejilla —numeración, cortes, copia— es el mismo. Al habilitar el lexer, los tokens usan una paleta de color
común sin negrita ni cursiva: en v5 con `MD_CODE_HIGHLIGHT=mono`, en v3 salvo `MD_CHROMIUM_HIGHLIGHT=none`.
Sin lexer, sigue siendo texto negro. En v5 un glifo ausente en esa fuente es un error explícito, no una
sustitución silenciosa que pueda incumplir PDF/A.

Experimentalmente, ` {.ascii-art .old-terminal} ` interpreta los colores ANSI SGR (primer plano y fondo),
sin lexer ni emulación del cursor. Véase [el laboratorio ANSI art](lab/ansi-art/README.md).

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

### Copiar enlaces

Con `MD_LINK_COPY=1`, al copiar un enlace se pega `[texto](url)`; lo visible y seleccionable sigue siendo solo el texto.
Se pone `/ActualText` en la primera palabra (`[palabra`) y en la última (`palabra](url)`), cada una en una caja
indivisible (una sola palabra: `[palabra](url)`); las intermedias no cambian. Esas dos palabras no se parten con guion
al final de línea. No se envuelven los autoenlaces (`<https://…>`, URL o correo con texto igual al destino) ni los
enlaces internos (`#ancla`). Se copia el texto plano, sin el formato del interior (negrita, código) y sin el título del
enlace. Los visores que ignoran `/ActualText` (Firefox, Ghostscript) pegan solo el texto. Banco de pruebas: [lab/enlaces](lab/enlaces).

### Fórmulas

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
- **Fuentes en v3**: tras generar el PDF se comprueba con `pdffonts` que todas las fuentes son las del proyecto y
  están incrustadas. Si Chromium resuelve algún símbolo con una fuente del sistema, se muestra cuál, el PDF no se
  publica y queda en el directorio temporal. Sin `pdffonts` o `fc-scan` la comprobación se omite.
- **EPUB**: `md2epub.sh` emite MathML en las dos etapas (`properties="mathml"` en el OPF) y embebe Fira Math junto a las demás fuentes,
  con su licencia (`fonts/licenses/FiraMath-OFL.txt`). Muchos lectores no soportan MathML (MuPDF, Kindle), así que cada
  fórmula lleva también una imagen SVG de respaldo: Chromium compone el MathML, `pdftocairo` lo pasa a SVG y el CSS
  del EPUB muestra el MathML donde hay soporte (`@supports`) y la imagen donde no. El respaldo escala con el texto,
  pero no se parte en líneas ni se puede seleccionar.
- **Copia**: en ambos motores, las fórmulas se copian como los símbolos que se ven; no hay una copia en TeX como
  la del código o los enlaces.

Bancos de prueba: [tests/Formulas.md](tests/Formulas.md) y [tests/FormulasErrores.md](tests/FormulasErrores.md).

### Formularios (v5)

`[[____]]` en el Markdown se convierte en un campo de texto que se puede rellenar en el visor de PDF:

```markdown
Nombre: [[______________________________]]

DNI: [[_________]] Turno (M o T): [[_]]
```

- **Tamaño**: el número de guiones bajos es el máximo de caracteres y marca el ancho (`n` caracteres + 1em).
  Un campo largo baja entero a la línea siguiente y nunca pasa del ancho de la línea o de la celda.
- **Aspecto**: una caja tenue con solo el borde inferior (`MD_FIELD_FILL_GRAY`, `MD_FIELD_BORDER_GRAY`,
  `MD_FIELD_BORDER_WIDTH`).
- **Fuente**: Ubuntu Mono Regular (`MD_FIELD_FONT_FILE`), incrustada completa y solo si hay campos. Admite el
  alfabeto latino occidental, no griego ni cirílico. Cada visor decide cómo escribe: los basados en PDFium (Chrome, Edge)
  la usan; MuPDF la cambia por Helvetica.
- **Dónde**: párrafos, listas, citas, tablas y notas. El código, los títulos y los enlaces se dejan como están;
  para escribir `[[_]]` literal, ponlo como código.
- **PDF/A**: el formulario vacío se genera sin acciones ni `NeedAppearances` y con apariencia en cada campo. Al rellenarlo,
  el visor reescribe el fichero y la conformidad de esa copia no se garantiza.
- **Otros formatos**: v3 y EPUB muestran `[[____]]` tal cual. GitHub también, pero con dos campos en un mismo párrafo
  interpreta los guiones como negrita.

Ejemplo: [tests/Formulario.md](tests/Formulario.md).

### Tablas en Chromium (v3)

El CSS aplica el estilo de libro de cuentas: anchos naturales entre 48 % y 94 %,
cabecera Abyssinica SIL, cuerpo Fira Sans, esquinas redondeadas, un filete bajo
la cabecera y una cebra discreta. Chromium conserva su propia composición y
fragmentación de tablas; no se fuerza una réplica de v5. Las alineaciones de
Pandoc y los enlaces HTML siguen siendo nativos.

Se pueden ajustar las variables `--table-*` de `md2pdf-chromium.css`, o
sobrescribir los parámetros compartidos `MD_TABLE_{MIN,MAX}_FRACTION`,
`MD_TABLE_{BODY,HEADER}_SIZE`, `MD_TABLE_LINE_HEIGHT`, `MD_TABLE_PADDING_X`,
`MD_TABLE_RADIUS`, `MD_TABLE_{BORDER,RULE}_{WIDTH,COLOR}` y
`MD_TABLE_{HEADER,ODD,EVEN}_FILL`. Los colores son gris o RGB en 0–1;
`none` y blanco en un relleno significan transparente.

```bash
MD_CHROMIUM_CSS_SOURCE="$PWD/md2pdf-chromium.css" ./md2pdf_v3.sh tests/Tablas.md
bash tests/table-chromium.sh
```

### PDF/A

| `PDF_A_STANDARD` | PDF | Notas |
|---|---|---|
| `a-2u` (por defecto) | 1.7 | se omite el `/CIDSet` que escribe LuaTeX, que veraPDF rechaza |
| `a-1b` | 1.4 | conserva el `/CIDSet` (en PDF/A-1 es obligatorio); ver abajo los emoji |
| `a-3u` | 1.7 | el único que admite adjuntos; solo se usa con `MD_ATTACH_SOURCE` (experimental) |

Validados con veraPDF 1.30.4 (perfiles 1b y 2u): sin fallos en `tests/UTF-8-demo.md` (con y sin código como formas)
y en `tests/enlaces_stress.md` (1b).

**Validación final opcional.** Si ya tienes el ejecutable de veraPDF (CLI)
instalado, puedes incorporarlo al último paso de v5:

```bash
MD_VERAPDF=1 ./md2pdf_v5.sh tests/Herramientas.md
MD_VERAPDF=1 PDF_A_STANDARD=a-1b ./md2pdf_v5.sh fichero.md
MD_VERAPDF=1 VERAPDF=/ruta/a/verapdf ./md2pdf_v5.sh fichero.md
```

Se valida el PDF publicado, después de inspeccionar las fuentes incrustadas,
con el perfil explícito derivado de `PDF_A_STANDARD` (nunca autodetectado).
El informe XML completo se incorpora a `pipeline.log` y a `verapdf.xml`
en el directorio temporal; `DEBUG=1` (por defecto) los conserva.
La validación se hace sobre el PDF de los temporales, antes de publicarlo.
Si no es conforme, el paso falla, muestra las reglas incumplidas (cláusula y
número de comprobaciones fallidas), no publica nada y deja el PDF y el informe
en el directorio temporal, que en ese caso se conserva aunque `DEBUG=0`.
Los errores de ejecución del validador también se propagan. Con `MD_VERAPDF=0` o `PDF_A_MODE=0`
no se ejecuta veraPDF. No se instala Java ni se cambia Docker en esta fase.
Si ya se dispone de la imagen local `verapdf/cli:latest`, en Linux puede
probarse sin instalar la CLI nativa usando el lanzador de prueba:

```bash
MD_VERAPDF=1 VERAPDF="$PWD/test_tools/verapdf-docker.sh" ./md2pdf_v5.sh fichero.md
```

El lanzador no descarga imágenes, no usa red y monta solo el PDF en modo
lectura. Referencia: [CLI de veraPDF](https://docs.verapdf.org/cli/validation/).

**Emoji en color y PDF/A-1.** Los PDF de OpenMoji traen un grupo de transparencia en la página, y PDF/A-1 lo
prohíbe. Con `a-1*`, el script lo neutraliza al copiar cada asset, lo que exige `qpdf`. Es un parche (deuda
técnica): la solución buena es regenerar la carpeta de emojis sin el grupo con
[tools/openmoji-sin-grupo.sh](tools/openmoji-sin-grupo.sh) y quitar el parche.

### EPUB 3 reajustable

`md2epub.sh` conserva la misma receta Pandoc HTML5 y el CSS de Chromium
(`md2pdf-chromium.css`), sin lanzar Chromium ni crear un PDF. Después
empaqueta el HTML como EPUB 3, con índice navegable, metadatos del Markdown,
enlaces internos entre capítulos e imágenes locales. `md2epub.css` es una
pequeña adaptación de lectura: tamaños relativos, márgenes y código ajustable;
se elimina la regla de página A4 de la copia temporal del CSS.

```bash
./md2epub.sh tests/EPUB.md
./md2epub.sh documento.md libro.epub
MD_EPUBCHECK=1 ./md2epub.sh tests/EPUB.md
MD_EPUB_SUBSET=1 ./md2epub.sh documento.md libro-ligero.epub
bash test_tools/epub.sh
bash test_tools/epub-optional.sh
```

Utiliza `pandoc`, Bash, Perl, `zip`, `unzip` y `cmp`; `epubcheck` es opcional.
Python 3 y fontTools son opcionales (`sudo apt install python3-fonttools` en Mint/Debian).
Solo se consultan si `MD_EPUB_SUBSET=1`; si falta cualquiera de los dos,
se muestra un aviso y se publica el EPUB con las fuentes completas.
No necesita LuaLaTeX ni QPDF. Chromium y `pdftocairo` (`poppler-utils`) solo se usan para el respaldo SVG de las
fórmulas; si faltan, se muestra un aviso y el EPUB sale sin ese respaldo (`MD_EPUB_MATH_SVG=0` lo desactiva). Si no se especifica el CSS común, usa el
situado junto al script (si existe), o la copia instalada.

| Variable | Predeterminado | Función |
|---|---|---|
| `MD_CHROMIUM_CSS_SOURCE` | CSS común | Misma hoja de estilo editorial de v3 |
| `MD_EPUB_CSS_SOURCE` | `md2epub.css` junto al script | Adaptación de lectura |
| `MD_USER_FONTS_PATH` | ruta habitual de md2pdf | Fuentes locales |
| `MD_FONT_LICENSES_PATH` | `fonts/licenses` o junto al directorio de fuentes | Avisos y licencias originales |
| `MD_COLOR_EMOJI` | `0` | OpenMoji Black; 1 empaqueta COLRv0 y Black |
| `MD_CHROMIUM_HIGHLIGHT` | tema editorial | Resaltado de código de Pandoc |
| `MD_EPUB_LANG` | `es-ES` | Idioma si el YAML no lo especifica |
| `MD_EPUB_SPLIT_LEVEL` / `MD_EPUB_TOC_DEPTH` | `1` / `3` | Capítulos e índice |
| `MD_EPUB_TITLE_PAGE` | `0` | 1 crea una página de título |
| `MD_EPUBCHECK` | `0` | 1 comprueba el EPUB antes de publicarlo |
| `MD_EPUB_SUBSET` | `0` | 1 reduce las fuentes si Python y fontTools están disponibles |
| `MD_EPUB_MATH_SVG` | `1` | 1 añade a cada fórmula un respaldo SVG (requiere Chromium y `pdftocairo`) |
| `PYTHON` | `python3` | Intérprete para el subconjuntado |
| `SPINNER` / `VERBOSE` | `1` / `0` | Progreso animado en terminal o log en vivo, como los motores PDF |

Por defecto el EPUB incluye **los ficheros TTF completos** declarados en el CSS.
Con `MD_EPUB_SUBSET=1` y las dependencias opcionales presentes, un paso posterior de fontTools trabaja sobre el EPUB ya
generado, sin alterar XHTML, CSS, metadatos ni recursos. Conserva un repertorio
común a todas las caras y fallbacks, obtenido del contenido final (incluidos
índice, SVG y CSS), más caracteres de seguridad para marcadores, numeración,
guiones de división y transformaciones Unicode. Mantiene contornos, hinting,
funciones OpenType y cierre de glifos compuestos/ligaduras, incluidos colores
COLR, si existen. No convierte a WOFF ni modifica las fuentes instaladas.
Las fuentes con composición alternativa no soportada o restricciones de
subconjuntado se conservan completas; en UnifontExMono se omite BASE solo si
es ilegible. Los nombres internos de los subconjuntos distinguen la copia
específica del libro, manteniendo los avisos de autoría y licencia originales.
El log detalla cada reducción y el ahorro total. Si no hay ahorro se conserva
el EPUB original. Las fuentes siguen perteneciendo a sus autores (ver
[NOTICE.md](NOTICE.md)). El paso de licencias añade una entrada discreta de créditos en el índice,
con una línea por familia. Los textos completos se guardan intactos en
`EPUB/licenses/` como recursos de metadatos, fuera de la lectura; un registro
TSV identifica cada fichero y si fue subconjuntado. Los enlaces de los
créditos apuntan a los proyectos originales. También se pueden extraer los
textos completos sin conexión abriendo el EPUB como ZIP.
Se distribuyen los textos originales de [fonts/licenses](fonts/licenses/README.md);
si se utilizan fuentes distintas del repertorio habitual, debe proporcionarse
su aviso y licencia en `MD_FONT_LICENSES_PATH/<fichero.ttf>.txt`.
Una fuente sin licencia disponible impide publicar el EPUB.
El lector controla la paginación,
fuente, tamaño y presentación final; OpenMoji Black es la opción inicial por
compatibilidad, y el color dependerá del soporte del lector.

### Requisitos

- Probado en Linux Mint con TeX Live 2023 (LuaHBTeX 1.17) y pandoc 3.15. También se ha usado en Git Bash (Windows).
- v5: `bash`, `pandoc`, `lualatex`. `qpdf` con `PDF_A_STANDARD=a-1*` y emojis en color (ver arriba).
- v3: `bash`, `pandoc`, `chromium` y `qpdf` (por defecto); `MD_QPDF=0` omite el postprocesado.
  QPDF compacta la estructura del PDF sin redibujar las páginas; con `DEBUG=1` se conserva el original.
- La carpeta [lua/](lua/) junto al script, o `MD2PDF_LUA_DIR`.
- Las fuentes **no** van en el repositorio: Fira Sans (con su compañera matemática Fira Math), Abyssinica SIL, Ubuntu Mono, OpenMoji (black glyf, COLRv0 para v3 en color) y UnifontEx.
  Por defecto se buscan en `~/.local/share/md2pdf/fonts/` (Linux) con los nombres de fichero exactos
  que espera el script; los PDFs de OpenMoji, en `~/.local/share/md2pdf/openmoji-pdf-rgb`.
- Licencias de lo anterior: ver [NOTICE.md](NOTICE.md).

### Variables de entorno

| Variable | Por defecto | Para qué |
|---|---|---|
| `MD_USER_FONTS_PATH` | según plataforma | carpeta de fuentes |
| `OPENMOJI_IMG_DIR` | según plataforma | PDFs de OpenMoji |
| `MD_COLOR_EMOJI` | `1` | `0` desactiva los emojis en color; código siempre en negro |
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
| `MD_LINK_COPY` | `0` | `1` = al copiar un enlace `[texto](url)` se pega con su destino (ver «Copiar enlaces») |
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

### Encabezados y pies de página (v5)

Cada encabezado y pie tiene tres zonas de una línea, configurables por separado
para páginas impares (`ODD`) y pares (`EVEN`). El centro está en el centro
del área de texto; exterior e interior intercambian izquierda y derecha.

| | Interior (`INNER`) | Centro (`CENTER`) | Exterior (`OUTER`) |
|---|---|---|---|
| Impar | izquierda | centro | derecha |
| Par | derecha | centro | izquierda |

Las doce variables siguen el patrón
`MD_HEADER_{ODD,EVEN}_{INNER,CENTER,OUTER}` y
`MD_FOOTER_{ODD,EVEN}_{INNER,CENTER,OUTER}`.
Por defecto, las dos zonas exteriores del pie contienen `\pagemark` (número de
página); las otras diez están vacías. Asignar una cadena vacía desactiva incluso
el número de página. Los valores son fragmentos **LaTeX de una línea** (texto
breve, con los caracteres especiales escapados; cada zona ocupa un tercio).
Se pueden usar `\pagemark`, `\today`, `\leftmark` (último H1) y `\rightmark`
(último H2 de la página, o el vigente si no hay uno nuevo); un H1 reinicia H2.
Las marcas contienen el texto de los títulos, sin enlaces ni imágenes.

El color del texto y el separador horizontal de cada banda son independientes:

| Variables | Valor por defecto | Función |
|---|---|---|
| `MD_HEADER_COLOR` / `MD_FOOTER_COLOR` | `0,0,0` | Color del texto (RGB 0–255) |
| `MD_HEADER_RULE` / `MD_FOOTER_RULE` | `0pt` | Grosor de la línea; cero la desactiva |
| `MD_HEADER_RULE_COLOR` / `MD_FOOTER_RULE_COLOR` | `120,120,120` | Color de la línea (RGB 0–255) |
| `MD_HEADER_RULE_GAP` / `MD_FOOTER_RULE_GAP` | `2pt` | Separación de la caja tipográfica |

La línea de cabecera queda debajo del texto y la de pie encima. Ambas recorren
el ancho del área de texto y son reglas vectoriales, sin transparencia. No
cambian los saltos de página ni el ancho del cuerpo. Ajusta la separación
teniendo en cuenta los márgenes de página.

Las fuentes usadas deben cubrir los caracteres elegidos. El estilo `plain`
respeta la misma configuración y `empty` sigue sin encabezado ni pie.

```bash
MD_HEADER_EVEN_INNER='\leftmark' \
MD_HEADER_ODD_INNER='\rightmark' \
MD_HEADER_ODD_OUTER='\today' \
MD_HEADER_COLOR=37,64,92 MD_HEADER_RULE=0.5pt MD_HEADER_RULE_COLOR=37,64,92 \
MD_FOOTER_COLOR=80,80,80 MD_FOOTER_RULE=0.35pt \
MD_HEADER_FOOTER_COPY=0 \
./md2pdf_v5.sh tests/PageMargins.md
```

`MD_HEADER_FOOTER_COPY` sustituye **e invierte** `MD_FOOTER_SHAPE`. Con su valor
predeterminado `0`, las doce zonas se dibujan mediante contornos TrueType, sin
texto PDF seleccionable. Si una fuente no permite extraer los contornos, se
notifica un error en lugar de dejar texto copiable inadvertidamente.
Con `1` se componen como texto normal; la copia del cuerpo, los enlaces y los
bloques de código sigue siendo independiente. No se modifica la geometría del
cuerpo ni el modo de copia de v3.

La cabecera del script lista más variables (fuentes por rol, espaciados, viñetas…); algunas de
esa lista están desactualizadas respecto al código.

### Tablas editoriales (v5)

Las tablas rectangulares de celdas de texto se miden con las fuentes activas, se
centran y ocupan entre el 48 % y el 94 % del ancho disponible por defecto. El
texto largo se envuelve sin reducir su tamaño. Se mantiene la composición TeX,
los enlaces y `ActualText` (incluido `MD_LINK_COPY=1`). Las cabeceras usan el
rol H1 y sus fallbacks; las celdas, el cuerpo. Las tablas largas conservan
`longtable`, repiten la cabecera y conservan la alternancia de las filas en
cada fragmento de página.

| Variable | Predeterminado |
|---|---|
| `MD_TABLE_EDITORIAL` | `1` (0 recupera el estilo anterior) |
| `MD_TABLE_MIN_FRACTION` / `MD_TABLE_MAX_FRACTION` | `0.48` / `0.94` |
| `MD_TABLE_MIN_COLUMN` / `MD_TABLE_PADDING_X` | `35pt` / `8pt` |
| `MD_TABLE_BODY_SIZE` / `MD_TABLE_HEADER_SIZE` / `MD_TABLE_LINE_HEIGHT` | `9.5pt` / `10.5pt` / `12.8pt` |
| `MD_TABLE_ROW_STRETCH` | `1.35` |
| `MD_TABLE_RADIUS` / `MD_TABLE_BORDER_WIDTH` / `MD_TABLE_RULE_WIDTH` | `4pt` / `0.45pt` / `0.35pt` |
| `MD_TABLE_BORDER_COLOR` / `MD_TABLE_RULE_COLOR` | `0.27` / `0.27` |
| `MD_TABLE_HEADER_FILL` / `MD_TABLE_ODD_FILL` / `MD_TABLE_EVEN_FILL` | `none` / `none` / `0.965` |

Los colores son gris o `r g b` en 0–1. Para los rellenos, `none`, `1` y
`1 1 1` significan ausencia de pintura. El contorno de cada fragmento se
dibuja vectorialmente; no hay cuadrícula entre filas ni transparencia.

Las tablas complejas con celdas fusionadas, bloques de varias partes o pies de
tabla conservan el escritor anterior de Pandoc para no perder sus estructuras.
Una leyenda simple sí se admite en la composición editorial.

```bash
./md2pdf_v5.sh tests/Tablas.md
MD_LINK_COPY=1 MD_TABLE_MAX_FRACTION=0.65 ./md2pdf_v5.sh tests/enlaces_stress.md
bash tests/table-editorial.sh
```

### Estructura del repositorio

- `md2pdf_v5.sh`: el script (LuaLaTeX). `md2pdf_v3.sh` y `md2pdf-chromium.css`: la variante con HTML y Chromium.
- `lua/`: `filter.lua` (filtro v5), `chromium-code.lua` (filas de código v3), `fxlib.lua` (efectos de enlaces y código en línea),
  `ttfglyph.lua` (contornos de glifo TrueType), `codecopy.lua` (margen y ancla), `gridwrap.lua` (líneas largas),
  `linkcopy.lua` (copia de enlaces), `tablefx.lua` (ancho y pintura de las tablas editoriales),
  `formfield.lua` (campos de formulario).
- `tests/`: documentos de prueba y sus PDF. `tools/`: utilidades de un solo uso. `docker/` y `Dockerfile`: la imagen.
- `lab/`: bancos de pruebas de los experimentos (copia de código, efectos, contornos de glifo).

### Pruebas

Los `.md` de [tests/](tests/) cubren casos difíciles; el detalle está en [tests/README.md](tests/README.md).

## The Breakfast Club

Cinco arquetipos claros:

- **El deportista**  
  Fuerte, competitivo, acostumbrado a ganar.  
  Lleva el peso de las expectativas ajenas y apenas
  se permite mostrar debilidad.

- **La princesa**  
  Popular, cuidadosa de su imagen, siempre en el centro.  
  Sabe moverse entre las apariencias, aunque por dentro
  también carga con sus propias dudas.

- **El cerebrito**  
  Inteligente, responsable, el que siempre tiene la respuesta.  
  Se esconde detrás del conocimiento porque le resulta
  más seguro que arriesgarse a fallar.

- **La rara**  
  Silenciosa, impredecible, difícil de catalogar.  
  Observa más de lo que habla y guarda un mundo
  propio al que casi nadie tiene acceso.

- **El rebelde**  
  Provocador, desafiante, el que se niega a encajar.  
  Usa la confrontación como escudo y esconde,
  detrás de la actitud, una vulnerabilidad real.

La combinación de tipografías es deliberadamente ecléctica, al estilo
más ochentero de Cyndi Lauper: tutú de bailarina, mallas de colores
y botas de seguridad, todo a la vez. Ninguna pertenece a un grupo
homogéneo ni pretende completar a las demás; cada una aporta lo suyo
y carga con sus propias carencias.

- **Abyssinica SIL**  
  Diseñada originalmente para traducir la Biblia al etíope (geʽez).  
  Sin negrita ni cursiva. Curiosamente, una de las serif latinas más
  hermosas y equilibradas que existen.

- **Fira Sans**  
  Grotesca humanista creada para el desaparecido Firefox OS.  
  Amplia gama de pesos. Soporta sin destacar, sin caer nunca en lo
  corporativo soso.

- **OpenMoji**  
  Diseño plano extremadamente cuidado, con una paleta de colores
  especialmente bien elegida. Aporta el color y el gesto donde las
  tipografías de texto no llegan.

- **Ubuntu Mono**  
  Una de las monoespaciadas más características y con personalidad.  
  Casi nunca se usa para programar (otras están más de moda), pero
  en un documento de texto destaca e identifica de inmediato.

- **UnifontEx**  
  La pixelada. Cubre prácticamente todo Unicode y aparece justo
  donde las demás no alcanzan.

Asignar cada arquetipo a una tipografía (o al revés) sería hacer lo mismo
que el subdirector Richard Vernon. Mejor describirlos y dejar que cada 
uno los asocie como quiera.

[Simple Minds: Don't You (Forget About Me)](https://www.youtube.com/watch?v=4gLVqjIvokc)

## Licencia

La licencia [WTFPL v2](LICENSE) se aplica **únicamente al código original de md2pdf
publicado en este repositorio**, salvo indicación expresa de otra licencia en un componente.
No se extiende a las obras, recursos ni dependencias de terceros.

### Tipografías

| Fuente            | Archivo                     | Licencia                                                      | Autor                     |
|-------------------|-----------------------------|---------------------------------------------------------------|---------------------------|
| Abyssinica SIL    | `AbyssinicaSIL-Regular.ttf` | [SIL OFL 1.1](AbyssinicaSIL-OFL.txt)                          | SIL International         |
| Fira Sans         | `FiraSans-*.ttf`            | [SIL OFL 1.1](FiraSans-OFL.txt)                               | bBoxType / Carrousel      |
| Fira Math         | `FiraMath-Regular.otf`      | [SIL OFL 1.1](https://github.com/firamath/firamath/blob/main/LICENSE) | Xiangdong Zeng            |
| OpenMoji          | `OpenMoji-*.ttf` y PDFs     | [CC BY-SA 4.0](OpenMoji-CC-BY-SA.txt)                         | HfG Schwäbisch Gmünd      |
| Ubuntu Mono       | `UbuntuMono-*.ttf`          | [Ubuntu Font License 1.0](UbuntuMono-License.txt)             | Dalton Maag / Canonical   |
| UnifontExMono     | `UnifontExMono.ttf`         | [GPL-2.0+ con excepción de fuente](UnifontExMono-License.txt) | Proyecto Unifont / stgiga |

### Materiales de ejemplo

Los Markdown de ejemplo y sus PDF incluyen obras ajenas elegidas
conscientemente, tanto por su valor técnico como por la calidad de
su escritura. Se mantiene la atribución y la licencia de cada una:

- [UTF-8-demo](https://www.cl.cam.ac.uk/~mgk25/ucs/examples/UTF-8-demo.txt) de
  Markus Kuhn (CC BY, versión exacta no indicada en el original).

- [math.js del proyecto bici](https://github.com/kenperlin/bici/blob/main/core/js/math.js)
  de Ken Perlin (MIT según el
  [package.json del proyecto](https://github.com/kenperlin/bici/blob/main/package.json)).

- [Improved Noise](https://mrl.cs.nyu.edu/~perlin/noise/) de Ken Perlin 
  (copyright 2002). Se incluye la implementación de referencia original 
  tal como la publicó el autor (incluidos los tabuladores de 3 espacios 
  y el formato original), como homenaje a uno de los algoritmos más 
  influyentes y elegantemente escritos de la historia de los gráficos 
  por ordenador. 

  **No se ha localizado ninguna licencia explícita de redistribución** 
  para ese código concreto. Por tanto, ese archivo **no está cubierto 
  por la WTFPL** ni por ninguna otra licencia de este repositorio. 
  Se proporciona únicamente como material de prueba y referencia 
  histórica. Quien desee redistribuirlo debe verificar por sí mismo 
  la situación de derechos o sustituirlo por una reimplementación 
  propia o de terceros ya licenciada.

La atribución no sustituye al permiso. Todos los materiales de terceros
se incluyen solo como prueba y homenaje; en ningún caso se pretende
relicenciarlos ni modificar sus términos originales.



## Scripts modulares y distribución autocontenida

Los tres motores tienen una única implementación. `bash/pipeline.sh` contiene
el ejecutor de pasos, cronómetro, progreso y gestión de estados opcionales.
LaTeX v5 vive en `latex/*.tex.in`: son plantillas de texto, con marcadores
`@@VARIABLE@@` sustituidos literalmente (sin `eval` ni un motor de plantillas).

Para desarrollar, ejecutar `./md2pdf_v3.sh`, `./md2pdf_v5.sh` o
`./md2epub.sh` dentro del checkout. Para distribuirlos:

```bash
./build_scripts.sh             # genera dist/{md2epub,md2pdf_v3,md2pdf_v5}.sh
./build_scripts.sh /ruta/salida
```

Cada fichero de distribución se puede copiar y ejecutar **por separado**.
Contiene su código, el ejecutor común y los recursos de texto necesarios
(CSS, tema, LaTeX, Lua y, para EPUB, licencias y el subconjuntador opcional).
No descarga nada ni instala dependencias. El constructor ensambla el motor y
los módulos Bash como código ejecutable directamente (sin extraer scripts ni
lanzar otro intérprete). Los heredocs literales contienen exclusivamente
recursos que requieren fichero: se materializan en el subdirectorio
`resources/` del único directorio temporal de cada conversión. No se crea
un directorio externo `md2pdf-standalone-*`. Cada motor incluye sólo los
recursos propios: v3 usa CSS, tema y filtros HTML; EPUB añade su CSS, filtro,
JavaScript de fórmulas, subconjuntador y licencias; v5 usa las plantillas LaTeX
y sus módulos Lua.
El motor `run_engine` aparece primero, los recursos de texto se agrupan en
`unpack_resources` y la secuencia completa de pasos (`run_pipeline`) queda
al final. El propio fichero se puede leer, editar y adaptar sin
el repositorio ni los módulos originales; el Bash se comprueba con `bash -n`.
`DEBUG=1` conserva también esos recursos para poder reproducir el diagnóstico;
`DEBUG=0` limpia los temporales al completar correctamente el trabajo;
si falla una conversión, conserva su directorio y log.

Los programas externos (Pandoc, Chromium, LuaLaTeX, QPDF, etc.), las TTF y
los PDF de OpenMoji siguen siendo infraestructura externa. Python y fontTools
siguen siendo opcionales en EPUB. El CSS integrado se utiliza por defecto en
la versión autónoma, y las variables de configuración y las rutas explícitas
siguen disponibles. Docker o los instaladores pueden distribuir los mismos
artefactos sin mantener otras variantes del código.

`test_tools/standalone.sh` prueba la distribución y la versión modular en una
infraestructura preparada, comparando texto y primera página de los PDF.
