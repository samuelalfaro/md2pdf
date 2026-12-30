# syntax=docker/dockerfile:1
# md2pdf (backends v3: Chromium + v4: iText/Java + v5: Pandoc + LuaLaTeX). Base Debian trixie.
# Multi-stage: el stage builder descarga Pandoc, fuentes, iText y veraPDF;
# el stage final instala los paquetes de sistema y copia solo los artefactos.
#
# Construir:  docker build -t md2pdf .
# Usar v5:    docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" md2pdf documento.md [salida.pdf]
# Usar v3:    docker run --rm --user "$(id -u):$(id -g)" -e MD2PDF_BACKEND=v3 -v "$PWD:/work" md2pdf documento.md [salida.pdf]
# Usar v4:    docker run --rm --user "$(id -u):$(id -g)" -e MD2PDF_BACKEND=v4 -v "$PWD:/work" md2pdf documento.md [salida.pdf]
# Validar:    docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" md2pdf-validate documento.pdf

# --- Stage builder: descarga Pandoc, fuentes, iText y veraPDF ---------------
FROM debian:trixie-slim AS builder

ARG PANDOC_VERSION=3.15
ARG ITAL_VERSION=9.0.0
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

# iText Core 9 (Java) desde Maven Central.
RUN mkdir -p /itext && cd /itext \
 && for artifact in kernel layout io; do \
      curl -fsSL -o "${artifact}-${ITAL_VERSION}.jar" \
        "https://repo1.maven.org/maven2/com/itextpdf/${artifact}/${ITAL_VERSION}/${artifact}-${ITAL_VERSION}.jar"; \
    done

# veraPDF CLI (placeholder — URL a confirmar cuando se publique v4).
# RUN mkdir -p /verapdf && cd /verapdf \
#  && curl -fsSL -o verapdf-cli.zip "URL_A_CONFIRMAR" \
#  && unzip -q verapdf-cli.zip && rm verapdf-cli.zip

# --- Stage final: imagen de ejecución ---------------------------------------
FROM debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl unzip perl poppler-utils chromium qpdf \
      openjdk-21-jre-headless \
      texlive-luatex texlive-latex-base texlive-latex-recommended texlive-latex-extra \
      texlive-pictures texlive-fonts-recommended texlive-lang-spanish texlive-plain-generic \
      texlive-science lmodern \
 && rm -rf /var/lib/apt/lists/*

# Copiar Pandoc, fuentes, iText y veraPDF desde el stage builder.
COPY --from=builder /pandoc/ /usr/local/
COPY --from=builder /fonts/ /usr/local/share/md2pdf/fonts/
COPY --from=builder /itext/ /usr/local/share/md2pdf/itext/
# COPY --from=builder /verapdf/ /usr/local/share/md2pdf/verapdf/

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

# Placeholder para v4 (iText/Java) — se añade cuando se publique el código.
# COPY md2pdf_v4.sh /usr/local/bin/md2pdf-v4
# RUN chmod +x /usr/local/bin/md2pdf-v4

# Wrapper de validación PDF/A con veraPDF.
RUN printf '#!/usr/bin/env bash\nset -e\nPDF="$1"\njava -jar /usr/local/share/md2pdf/verapdf/veraPDF-cli.jar --format text "$PDF"\n' > /usr/local/bin/md2pdf-validate \
 && chmod +x /usr/local/bin/md2pdf-validate

# Wrapper: elige backend por MD2PDF_BACKEND (v5 por defecto, v3/v4 opcionales).
RUN printf '#!/usr/bin/env bash\nset -e\ncase "${MD2PDF_BACKEND:-v5}" in\n  v3) exec /usr/local/bin/md2pdf-v3 "$@" ;;\n  v4) exec /usr/local/bin/md2pdf-v4 "$@" ;;\n  *) exec /usr/local/bin/md2pdf-v5 "$@" ;;\nesac\n' > /usr/local/bin/md2pdf \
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
