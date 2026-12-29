# Imagen Docker (backends v3 + v5)

Base Debian trixie, TeX Live de Debian, Pandoc oficial (`PANDOC_VERSION`), Chromium para v3,
y las fuentes descargadas en el build desde su origen con verificación SHA256.

Incluye:
- **v5** (default): Pandoc + LuaLaTeX — `md2pdf documento.md`
- **v3**: Chromium + HTML5 — `MD2PDF_BACKEND=v3 md2pdf documento.md`
- Fuentes: Fira Sans, Abyssinica SIL, Ubuntu Mono, UnifontExMono, OpenMoji
- Licencias de fuentes en `/usr/local/share/md2pdf/licenses/`

## Build

```bash
docker build -t md2pdf .
```

Los hashes de `docker/fonts.txt` ya están fijados. Si necesitas recalcularlos:

```bash
docker build -t md2pdf --build-arg FONTS_UNPINNED=1 .
```

`check-tex.sh` verifica que TeX Live tiene los paquetes necesarios y que compila PDF/A-2u.

## Uso

```bash
# Backend v5 (LuaLaTeX, default)
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" md2pdf documento.md [salida.pdf]

# Backend v3 (Chromium)
docker run --rm --user "$(id -u):$(id -g)" -e MD2PDF_BACKEND=v3 -v "$PWD:/work" md2pdf documento.md [salida.pdf]
```

## Emojis de color

Los PDF vectoriales de OpenMoji (RGB) se colocan en `docker/openmoji/rgb/` antes del build.
Sin ellos, la imagen falla al arrancar si el script exige el directorio.

## Licencias

Las licencias de cada fuente están en `docker/licenses/` y se copian a
`/usr/local/share/md2pdf/licenses/` en la imagen. El índice es `README.md`.
