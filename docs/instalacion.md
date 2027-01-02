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

Las fuentes **no** van en el repositorio, pero se descargan con una orden (necesita `curl` y `unzip`):

```bash
./fonts/get-fonts.sh
```

Baja de los sitios originales las que falten: Fira Sans, Fira Math, Abyssinica SIL, Ubuntu Mono, UnifontEx y OpenMoji. Las
deja en `~/.local/share/md2pdf/fonts/`, o en `MD_USER_FONTS_PATH`, con los nombres que esperan los scripts. No toca
las que ya tengas; si alguna no es la versión esperada, avisa.

Las versiones están fijadas en [fonts.txt](../fonts/fonts.txt) y sus huellas, en `fonts/SHA256SUMS`. Para regenerar las
huellas a partir de tus fuentes: `./fonts/get-fonts.sh --fijar`.

**Emojis en color.** v3 usa una de esas fuentes. v5 necesita además los dibujos de OpenMoji en PDF, en
`~/.local/share/md2pdf/openmoji-pdf-rgb`; si no están, los pone en blanco y negro y avisa.

Licencias de lo anterior: ver [NOTICE.md](../NOTICE.md).
