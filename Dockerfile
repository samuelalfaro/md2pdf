# syntax=docker/dockerfile:1
# md2pdf (backend v5: Pandoc + LuaLaTeX). Primera versión, base Debian.
# Construir:  docker build -t md2pdf --build-arg FONTS_UNPINNED=1 .   (la primera vez, para sacar los hashes)
# Usar:       docker run --rm --user "$(id -u):$(id -g)" -v "$PWD:/work" md2pdf documento.md [salida.pdf]
FROM debian:trixie-slim

ARG PANDOC_VERSION=3.15
ARG TARGETARCH
ARG FONTS_UNPINNED=0
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl unzip perl poppler-utils \
      texlive-luatex texlive-latex-base texlive-latex-recommended texlive-latex-extra \
      texlive-pictures texlive-fonts-recommended texlive-lang-spanish texlive-plain-generic \
      texlive-science lmodern \
 && rm -rf /var/lib/apt/lists/*

# Pandoc: binario oficial de la release (el de Debian es más antiguo que el 3.8 requerido).
RUN case "$TARGETARCH" in amd64|arm64) ;; *) echo "Arquitectura no soportada: $TARGETARCH" >&2; exit 1;; esac \
 && curl -fsSL -o /tmp/pandoc.tgz \
      "https://github.com/jgm/pandoc/releases/download/${PANDOC_VERSION}/pandoc-${PANDOC_VERSION}-linux-${TARGETARCH}.tar.gz" \
 && tar -xzf /tmp/pandoc.tgz -C /usr/local --strip-components=1 "pandoc-${PANDOC_VERSION}/bin/pandoc" \
 && rm /tmp/pandoc.tgz && pandoc --version | head -n1

COPY docker/check-tex.sh /usr/local/bin/check-tex.sh
RUN check-tex.sh

COPY docker/fonts.txt docker/get-fonts.sh /tmp/docker/
RUN FONTS_UNPINNED="$FONTS_UNPINNED" bash /tmp/docker/get-fonts.sh /tmp/docker/fonts.txt /usr/local/share/md2pdf/fonts \
 && rm -rf /tmp/docker

# Emojis de OpenMoji ya convertidos a PDF (docker/openmoji/rgb), generados fuera de la imagen.
COPY docker/openmoji/rgb/ /usr/local/share/md2pdf/openmoji-pdf-rgb/
COPY md2pdf_v5.sh /usr/local/bin/md2pdf
COPY lua/ /usr/local/share/md2pdf/lua/
RUN chmod +x /usr/local/bin/md2pdf

ENV MD2PDF_LUA_DIR=/usr/local/share/md2pdf/lua \
    MD_USER_FONTS_PATH=/usr/local/share/md2pdf/fonts \
    OPENMOJI_IMG_DIR=/usr/local/share/md2pdf/openmoji-pdf-rgb \
    MD_TMP_ROOT=/tmp \
    HOME=/tmp \
    LANG=C.UTF-8 LC_ALL=C.UTF-8 \
    DEBUG=0 SPINNER=0

WORKDIR /work
ENTRYPOINT ["md2pdf"]
