# OpenMoji en md2pdf

## Estructura

- `rgb/` — PDFs vectoriales RGB de OpenMoji, listos para usar en la imagen Docker.
  Se colocan aquí antes del build. Sin ellos, la imagen no incluye emojis de color.
- `download-svgs.sh` — descarga SVGs en color desde el repo oficial de OpenMoji.
  Úsalo para obtener los SVGs fuente si quieres regenerar los PDFs.

## Regenerar los PDFs

1. Descarga los SVGs:
   ```bash
   ./download-svgs.sh ./svgs/ 1F600 1F601 1F602
   ```
   (sin codepoints, descarga una lista curta de emojis comunes)

2. Convierte los SVGs a PDFs RGB. El script de generación que uses debe:
   - Leer los SVGs de `svgs/`
   - Generar PDFs vectoriales en `rgb/`
   - Mantener la licencia CC BY-SA 4.0 (ver `../licenses/OpenMoji-CC-BY-SA.txt`)

3. Sube los PDFs generados a `rgb/` y haz commit.

## Licencia

OpenMoji: CC BY-SA 4.0 — HfG Schwäbisch Gmünd.
Ver `../licenses/OpenMoji-CC-BY-SA.txt`.
