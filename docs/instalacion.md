# Instalación

[← md2pdf](../README.md)

Probado en Linux Mint con TeX Live 2023 (LuaHBTeX 1.17) y pandoc 3.15. También se ha usado en Git Bash (Windows).

## Programas

- v5: `bash`, `pandoc`, `lualatex`. `qpdf` con `PDF_A_STANDARD=a-1*` y emojis en color (ver [PDF/A](pdf-a.md)).
- v3: `bash`, `pandoc`, `chromium` y `qpdf` (por defecto); `MD_QPDF=0` omite el postprocesado.
  QPDF compacta la estructura del PDF sin redibujar las páginas; con `DEBUG=1` se conserva el original.
- EPUB: ver [EPUB 3](epub.md).
- La carpeta [lua/](../lua/) junto al script, o `MD2PDF_LUA_DIR`. Los scripts de un solo fichero de `dist/` ya la llevan dentro.

## Fuentes

Las fuentes **no** van en el repositorio: Fira Sans (con su compañera matemática Fira Math), Abyssinica SIL, Ubuntu Mono, OpenMoji (black glyf, COLRv0 para v3 en color) y UnifontEx.
Por defecto se buscan en `~/.local/share/md2pdf/fonts/` (Linux) con los nombres de fichero exactos
que espera el script; los PDFs de OpenMoji, en `~/.local/share/md2pdf/openmoji-pdf-rgb`.

Licencias de lo anterior: ver [NOTICE.md](../NOTICE.md).
