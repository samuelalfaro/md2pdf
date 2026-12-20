# md2pdf
Colección de scripts, para convertir Markdown a PDF de distintas formas

## md2pdf_v5.sh

Convierte un `.md` en un PDF de archivo (objetivo: PDF/A-2u) con Pandoc, un filtro Lua
generado al vuelo y LuaLaTeX. Nació para conservar conversaciones con IA como
«píldoras de conocimiento»: preguntas como citas, respuestas debajo, estructura
semántica intacta y texto Unicode/emoji que sobreviva a copiar y pegar.

Todo el script (bash + Lua + LaTeX) vive en un solo fichero. El PDF se escribe junto al `.md`.

### Qué hace

- Fuentes por nivel de encabezado (H1–H6) y cascada de respaldo por contexto
  (cuerpo, cita, código, rejilla) hasta llegar a UnifontEx como última red.
- Emojis en color como PDF vectoriales de OpenMoji, con `ActualText` para que el texto siga siendo texto.
- Bloques `.grid` / `.terminal`: rejilla celda a celda, con las columnas alineadas aunque
  cada glifo venga de una fuente distinta.
- Cortes de página en `.grid` por líneas en blanco, con párrafos sin huérfanas ni viudas
  y rótulos pegados a su contenido.
- Comprobación estricta de recursos: si falta una fuente, falla con la lista de lo que falta
  (no cae en silencio a otra fuente).

### Uso

```bash
./md2pdf_v5.sh fichero.md
```

### Requisitos

- Probado en Linux Mint con TeX Live 2023 (LuaHBTeX 1.17) y pandoc 3.15. También se ha usado en Git Bash (Windows).
- `bash`, `pandoc`, `lualatex`.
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
| `MD_CODE_SMART_BREAKS` | `1` | cortes de página inteligentes en `.grid` |
| `MD_BREAK_BASE` / `MD_BREAK_BOX` | `300` / `5000` | penalización entre filas / entre filas con trazos de caja |
| `MD_SELNOLIG` | `1` | `0` quita el paquete `selnolig` |
| `MD_TMP_ROOT` | `/tmp` o `/c/TMP` | raíz de temporales |
| `DEBUG` | `1` | conserva los temporales |
| `VERBOSE` | `0` | muestra los logs en vivo |

La cabecera del script lista más variables (fuentes por rol, espaciados, viñetas…); algunas de
esa lista están desactualizadas respecto al código.

### Pruebas

Los `.md` de [tests/](tests/) cubren casos difíciles; la validación con veraPDF está pendiente de repetir.

## The Breakfast Club

Cada tipografía hace de personaje de *The Breakfast Club*: Fira Sans es Brian, UnifontEx es Andrew,
Abyssinica SIL es Allison, OpenMoji es Claire y Ubuntu Mono es Bender.

## Licencia

El código, bajo [WTFPL](LICENSE). Las fuentes, los emojis y los textos de prueba conservan las suyas.
