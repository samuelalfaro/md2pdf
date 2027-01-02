# EPUB 3

[← md2pdf](../README.md)

`md2epub.sh` conserva la misma receta Pandoc HTML5 y el CSS de Chromium
(`md2pdf-chromium.css`), sin pasar por el PDF. Después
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
[NOTICE.md](../NOTICE.md)). El paso de licencias añade una entrada discreta de créditos en el índice,
con una línea por familia. Los textos completos se guardan intactos en
`EPUB/licenses/` como recursos de metadatos, fuera de la lectura; un registro
TSV identifica cada fichero y si fue subconjuntado. Los enlaces de los
créditos apuntan a los proyectos originales. También se pueden extraer los
textos completos sin conexión abriendo el EPUB como ZIP.
Se distribuyen los textos originales de [fonts/licenses](../fonts/licenses/README.md);
si se utilizan fuentes distintas del repertorio habitual, debe proporcionarse
su aviso y licencia en `MD_FONT_LICENSES_PATH/<fichero.ttf>.txt`.
Una fuente sin licencia disponible impide publicar el EPUB.
El lector controla la paginación,
fuente, tamaño y presentación final; OpenMoji Black es la opción inicial por
compatibilidad, y el color dependerá del soporte del lector.
