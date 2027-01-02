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

El `SOURCE_DATE_EPOCH` se pasa como build arg (por defecto `1735689600`).
Para usar la fecha de un commit concreto:

```bash
docker build -t md2pdf --build-arg SOURCE_DATE_EPOCH=$(git log -1 --format=%ct) .
```

## Fuentes

La imagen **no incluye fuentes**. Se montan externamente en
`/usr/share/md2pdf/fonts`:

```bash
docker run --rm --user "$(id -u):$(id -g)" \
  -v "$HOME/.local/share/md2pdf/fonts:/usr/share/md2pdf/fonts:ro" \
  -v "$PWD:/work" md2pdf documento.md
```

Sin fuentes montadas, el script falla con la lista de las que faltan.

## Uso

```bash
# Backend v5 (LuaLaTeX, default)
docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" md2pdf documento.md [salida.pdf]

# Backend v3 (Chromium)
docker run --rm --user "$(id -u):$(id -g)" -e MD2PDF_BACKEND=v3 -v "$PWD:/work" md2pdf documento.md [salida.pdf]
```

## Contenido

- **Paquetes .deb**: `md2pdf-common`, `md2pdf-v3`, `md2pdf-v5`
- **Recursos OpenMoji**: PDFs RGB en `fonts/openmoji/rgb/`
- **Licencias**: en `fonts/licenses/`, copiadas a `/usr/share/doc/md2pdf-resources/licenses/`

## Directorios

- `fonts/openmoji/` — SVGs y PDFs RGB de OpenMoji
- `fonts/licenses/` — licencias de fuentes
