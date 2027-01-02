# syntax=docker/dockerfile:1
# md2pdf — imagen Docker basada en paquetes .deb de Debian Trixie.
# El Dockerfile construye los .deb desde el repo y los instala con APT,
# delegando las dependencias a los metadatos de los paquetes.
#
# Construir:  docker build -t md2pdf .
# Usar v5:    docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" md2pdf documento.md [salida.pdf]
# Usar v3:    docker run --rm --user "$(id -u):$(id -g)" -e MD2PDF_BACKEND=v3 -v "$PWD:/work" md2pdf documento.md [salida.pdf]
# Usar v4:    docker run --rm --user "$(id -u):$(id -g)" -e MD2PDF_BACKEND=v4 -v "$PWD:/work" md2pdf documento.md [salida.pdf]
# Validar:    docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" md2pdf-validate documento.pdf

# --- Stage builder: construye los paquetes .deb ------------------------------
FROM debian:trixie-slim AS builder

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      dpkg-dev devscripts git \
 && rm -rf /var/lib/apt/lists/*

COPY . /src
WORKDIR /src

# Construir los paquetes .deb (common, v3, v5, metapaquete).
RUN ./packaging/debian/build.sh --out /deb

# --- Stage final: instala los .deb con APT -----------------------------------
FROM debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive

# Copiar los .deb construidos.
COPY --from=builder /deb /tmp/deb

# Instalar los paquetes. APT resuelve las dependencias automáticamente.
RUN apt-get update && apt-get install -y --no-install-recommends \
      /tmp/deb/md2pdf-common_*_all.deb \
      /tmp/deb/md2pdf-v3_*_all.deb \
      /tmp/deb/md2pdf-v5_*_all.deb \
      openjdk-21-jre-headless \
 && rm -rf /var/lib/apt/lists/* /tmp/deb

# Recursos OpenMoji (PDFs vectoriales) — se copian si existen en el repo.
COPY fonts/openmoji/rgb/ /usr/share/md2pdf/openmoji-pdf-rgb/

# Licencias de fuentes.
COPY fonts/licenses/ /usr/share/doc/md2pdf-resources/licenses/

# Placeholder para v4 (iText/Java) y veraPDF — se añade cuando se publique.
# COPY --from=builder /itext/ /usr/local/share/md2pdf/itext/
# COPY --from=builder /verapdf/ /usr/local/share/md2pdf/verapdf/

# Wrapper de validación PDF/A con veraPDF (placeholder).
RUN printf '#!/usr/bin/env bash\nset -e\nPDF="$1"\njava -jar /usr/local/share/md2pdf/verapdf/veraPDF-cli.jar --format text "$PDF"\n' > /usr/local/bin/md2pdf-validate \
 && chmod +x /usr/local/bin/md2pdf-validate

# Wrapper: elige backend por MD2PDF_BACKEND (v5 por defecto, v3/v4 opcionales).
# Los binarios md2pdf_v3, md2pdf_v5 ya están en PATH via los .deb.
RUN printf '#!/usr/bin/env bash\nset -e\ncase "${MD2PDF_BACKEND:-v5}" in\n  v3) exec md2pdf_v3 "$@" ;;\n  v4) exec /usr/local/bin/md2pdf-v4 "$@" ;;\n  *) exec md2pdf_v5 "$@" ;;\nesac\n' > /usr/local/bin/md2pdf \
 && chmod +x /usr/local/bin/md2pdf

ENV MD2PDF_LUA_DIR=/usr/share/md2pdf/lua \
    MD_USER_FONTS_PATH=/usr/share/md2pdf/fonts \
    OPENMOJI_IMG_DIR=/usr/share/md2pdf/openmoji-pdf-rgb \
    MD_CHROMIUM_CSS_SOURCE=/usr/share/md2pdf/md2pdf-chromium.css \
    MD_TMP_ROOT=/tmp \
    HOME=/tmp \
    LANG=C.UTF-8 LC_ALL=C.UTF-8 \
    DEBUG=0 SPINNER=0

WORKDIR /work
ENTRYPOINT ["md2pdf"]
