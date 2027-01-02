# OpenMoji en md2pdf

## Fuentes (release 17.0.0)

OpenMoji se descarga de la **release 17.0.0** en dos ZIPs:

| ZIP | Hash SHA256 | Contenido |
|-----|-------------|-----------|
| `openmoji-font.zip` | `1de61d8d...` | Fuentes TTF (black + color COLR0) |
| `openmoji-svg-color.zip` | `59b0cd9f...` | SVGs en color individuales |

Las fuentes se descargan via `../fonts.txt` (gestionado por `../get-fonts.sh`).
Los SVGs se descargan via `download-svgs.sh`.

## Estructura

- `rgb/` — PDFs vectoriales RGB de OpenMoji, listos para usar en la imagen Docker.
  Se colocan aquí antes del build. Sin ellos, la imagen no incluye emojis de color.
- `download-svgs.sh` — descarga SVGs en color desde el ZIP de la release.
  Úsalo para obtener los SVGs fuente si quieres regenerar los PDFs.

## Regenerar los PDFs

1. Descarga los SVGs:
   ```bash
   ./download-svgs.sh ./svgs/ 1F600 1F601 1F602
   ```
   (sin codepoints, extrae una lista curta de emojis comunes)

2. Convierte los SVGs a PDFs RGB. El script de generación que uses debe:
   - Leer los SVGs de `svgs/`
   - Generar PDFs vectoriales en `rgb/`
   - Mantener la licencia CC BY-SA 4.0 (ver `../licenses/OpenMoji-CC-BY-SA.txt`)

3. Sube los PDFs generados a `rgb/` y haz commit.

## Fuentes incluidas

- `OpenMoji-black-glyf.ttf` — monocromo (usado por v3/Chromium CSS)
- `OpenMoji-color-glyf_colr_0.ttf` — color COLR0 (formato de fuente color)

## Licencia

OpenMoji: CC BY-SA 4.0 — HfG Schwäbisch Gmünd.
Ver `../licenses/OpenMoji-CC-BY-SA.txt`.
