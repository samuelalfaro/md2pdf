# syntax=docker/dockerfile:1
# md2pdf (backends v3: Chromium + v5: Pandoc + LuaLaTeX). Base Debian trixie.
# Multi-stage: el stage builder descarga Pandoc y fuentes; el stage final
# instala los paquetes de sistema y copia solo los artefactos.
#
# Construir:  docker build -t md2pdf .
# Usar v5:    docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" md2pdf documento.md [salida.pdf]
# Usar v3:    docker run --rm --user "$(id -u):$(id -g)" -e MD2PDF_BACKEND=v3 -v "$PWD:/work" md2pdf documento.md [salida.pdf]

# --- Stage builder: descarga Pandoc y fuentes -------------------------------
FROM debian:trixie-slim AS builder

ARG PANDOC_VERSION=3.15
ARG FONTS_UNPINNED=0
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl unzip \
 && rm -rf /var/lib/apt/lists/*

# Pandoc: binario oficial de la release.
RUN ARCH=$(dpkg --print-architecture) \
 && case "$ARCH" in amd64|arm64) ;; *) echo "Arquitectura no soportada: $ARCH" >&2; exit 1;; esac \
 && curl -fsSL -o /tmp/pandoc.tgz \
      "https://github.com/jgm/pandoc/releases/download/${PANDOC_VERSION}/pandoc-${PANDOC_VERSION}-linux-${ARCH}.tar.gz" \
 && mkdir -p /pandoc \
 && tar -xzf /tmp/pandoc.tgz -C /pandoc --strip-components=1 "pandoc-${PANDOC_VERSION}/bin/pandoc" \
 && rm /tmp/pandoc.tgz

# Fuentes con verificación SHA256.
COPY docker/fonts.txt docker/get-fonts.sh /tmp/docker/
RUN FONTS_UNPINNED="$FONTS_UNPINNED" bash /tmp/docker/get-fonts.sh /tmp/docker/fonts.txt /fonts \
 && rm -rf /tmp/docker

# --- Stage final: imagen de ejecución ---------------------------------------
FROM debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl unzip perl poppler-utils chromium qpdf \
      texlive-luatex texlive-latex-base texlive-latex-recommended texlive-latex-extra \
      texlive-pictures texlive-fonts-recommended texlive-lang-spanish texlive-plain-generic \
      texlive-science lmodern \
 && rm -rf /var/lib/apt/lists/*

# Copiar Pandoc y fuentes desde el stage builder.
COPY --from=builder /pandoc/ /usr/local/
COPY --from=builder /fonts/ /usr/local/share/md2pdf/fonts/

COPY docker/check-tex.sh /usr/local/bin/check-tex.sh
RUN check-tex.sh

# Emojis de OpenMoji ya convertidos a PDF (docker/openmoji/rgb).
COPY docker/openmoji/rgb/ /usr/local/share/md2pdf/openmoji-pdf-rgb/
COPY md2pdf_v5.sh /usr/local/bin/md2pdf-v5
COPY md2pdf_v3.sh /usr/local/bin/md2pdf-v3
COPY md2pdf-chromium.css /usr/local/share/md2pdf/md2pdf-chromium.css
COPY lua/ /usr/local/share/md2pdf/lua/
COPY docker/licenses/ /usr/local/share/md2pdf/licenses/
RUN chmod +x /usr/local/bin/md2pdf-v5 /usr/local/bin/md2pdf-v3

# Wrapper: elige backend por MD2PDF_BACKEND (v5 por defecto, v3 para Chromium).
RUN printf '#!/usr/bin/env bash\nset -e\nif [ "${MD2PDF_BACKEND:-v5}" = "v3" ]; then\n  exec /usr/local/bin/md2pdf-v3 "$@"\nelse\n  exec /usr/local/bin/md2pdf-v5 "$@"\nfi\n' > /usr/local/bin/md2pdf \
 && chmod +x /usr/local/bin/md2pdf

ENV MD2PDF_LUA_DIR=/usr/local/share/md2pdf/lua \
    MD_USER_FONTS_PATH=/usr/local/share/md2pdf/fonts \
    OPENMOJI_IMG_DIR=/usr/local/share/md2pdf/openmoji-pdf-rgb \
    MD_CHROMIUM_CSS_SOURCE=/usr/local/share/md2pdf/md2pdf-chromium.css \
    MD_TMP_ROOT=/tmp \
    HOME=/tmp \
    LANG=C.UTF-8 LC_ALL=C.UTF-8 \
    DEBUG=0 SPINNER=0

WORKDIR /work
ENTRYPOINT ["md2pdf"]
