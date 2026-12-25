# Imagen Docker (backend v5)

Base Debian trixie, TeX Live de Debian, Pandoc oficial (`PANDOC_VERSION`) y las fuentes descargadas
en el build desde su origen. **Primera versión, sin construir todavía.**

## Primer build

```bash
docker build -t md2pdf --build-arg FONTS_UNPINNED=1 .
```

El build imprime el `sha256` de cada descarga. Cópialos a `docker/fonts.txt` (sustituyendo `TODO`) y
construye de nuevo sin `FONTS_UNPINNED`. Las URLs de `fonts.txt` están sin verificar.
`check-tex.sh` falla si falta algún paquete de TeX o si no compila PDF/A-2u.

## Uso

```bash
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" md2pdf documento.md [salida.pdf]
```

## Emojis de color

Los PDF vectoriales de OpenMoji (RGB) se colocan en `docker/openmoji/rgb/` antes del build.
Sin ellos, la imagen falla al arrancar si el script exige el directorio.
