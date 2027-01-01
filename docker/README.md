# Imagen Docker (basada en paquetes .deb)

Imagen Docker que construye e instala los paquetes `.deb` de `packaging/debian/`.
Las dependencias (Chromium, TeX Live, Pandoc, etc.) se delegan a APT vía los
metadatos de los paquetes.

## Build

```bash
docker build -t md2pdf .
```

El stage builder ejecuta `packaging/debian/build.sh` para generar los `.deb`,
y el stage final los instala con `apt-get`.

## Uso

```bash
# Backend v5 (LuaLaTeX, default)
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" md2pdf documento.md [salida.pdf]

# Backend v3 (Chromium)
docker run --rm --user "$(id -u):$(id -g)" -e MD2PDF_BACKEND=v3 -v "$PWD:/work" md2pdf documento.md [salida.pdf]

# Validar PDF/A (placeholder — requiere veraPDF)
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" md2pdf-validate documento.pdf
```

## Contenido

- **Paquetes .deb**: `md2pdf-common`, `md2pdf-v3`, `md2pdf-v5`
- **Java**: `openjdk-21-jre-headless` (para v4/iText y veraPDF, placeholder)
- **Recursos OpenMoji**: PDFs RGB en `docker/openmoji/rgb/`
- **Licencias**: en `docker/licenses/`, copiadas a `/usr/share/doc/md2pdf-resources/licenses/`

## Directorios

- `openmoji/` — SVGs descargables y PDFs RGB de OpenMoji
- `licenses/` — licencias de fuentes (Fira, Abyssinica, Ubuntu, Unifont, OpenMoji)
- `JAVA-VERAPDF.md` — evaluación de Java + veraPDF
