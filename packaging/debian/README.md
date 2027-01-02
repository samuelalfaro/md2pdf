# Paquetes .deb experimentales para Debian 13 (Trixie)

Los paquetes gestionan **el código y sus dependencias**, no la imagen Docker.
Los motores siguen siendo los mismos scripts Bash del repositorio. La
separación permite instalar solo lo necesario:

| Paquete | Qué instala / arrastra mediante APT |
| --- | --- |
| `md2pdf-common` | Lanzador, CSS, tema y Lua; Bash, Perl, Pandoc, Poppler y utilidades básicas |
| `md2pdf-v3` | Chromium y QPDF (sin TeX Live) |
| `md2pdf-v5` | TeX Live con LuaLaTeX, castellano y los paquetes del Dockerfile actual; QPDF |
| `md2pdf` | Metapaquete con v3 y v5 |
| `md2pdf-resources` | Opcional: TTF y PDF OpenMoji preparados localmente, con sus licencias originales |

Construir desde el repositorio (no necesita root, debhelper ni Docker):

```bash
./packaging/debian/build.sh
```

Por defecto genera cuatro paquetes `Architecture: all` en
`packaging/debian/out/`. Las dependencias y su disponibilidad dependen de la
arquitectura de Trixie. Puede indicarse `--version VERSION` y `--out DIRECTORIO`.
Los metadatos de los archivos se fijan con `SOURCE_DATE_EPOCH` (por defecto
la fecha del commit).

## Instalación con APT

Desde la raíz del repositorio, para ambos motores:

```bash
sudo apt update
sudo apt install --no-install-recommends ./packaging/debian/out/*.deb
```

Para v5 **sin Chromium** (recuerda proporcionar también el paquete local común):

```bash
sudo apt install --no-install-recommends \
  ./packaging/debian/out/md2pdf-common_*_all.deb \
  ./packaging/debian/out/md2pdf-v5_*_all.deb
```

Para v3, sustituir el segundo por `md2pdf-v3_*_all.deb`; no se instala
TeX Live. Instalar una sola versión de los paquetes locales a la vez.

```bash
md2pdf_v3 apuntes.md apuntes_v3.pdf
md2pdf_v5 apuntes.md apuntes_v5.pdf
md2pdf apuntes.md                 # alias del motor v5
```

También se mantienen los nombres históricos `md2pdf_v3.sh` y
`md2pdf_v5.sh` como lanzadores en PATH. Los scripts reales están en
`/usr/lib/md2pdf/`; los estilos, filtros y recursos compartidos en
`/usr/share/md2pdf/`.

## Pandoc de Trixie

Trixie instala Pandoc **3.1.11.1** por APT. El motor v5 detecta la opción
disponible para desactivar el lexer nativo de LaTeX (`--no-highlight` o
`--syntax-highlighting=none`), ya que el filtro Lua se encarga del código.
No se descarga un Pandoc de GitHub ni se fuerza una versión fuera de Debian.
El CLI de veraPDF y Java para v4 todavía no forman parte de las dependencias.

## Fuentes y emojis

APT puede resolver las herramientas, pero no puede sustituir las **fuentes
exactas** que utiliza md2pdf por tipografías parecidas. Si ya están en
`~/.local/share/md2pdf/fonts/` (o $XDG_DATA_HOME), se reutilizan. También puedes
indicar `MD_USER_FONTS_PATH` y `OPENMOJI_IMG_DIR`. El paquete no registra fuentes
globales. Si falta la infraestructura de color, el lanzador indica que usa
Black por defecto; un valor explícito de `MD_COLOR_EMOJI` tiene prioridad.

Opcionalmente, prepara una carpeta de recursos, con `fonts/*.ttf`, opcional
`openmoji-pdf-rgb/*.pdf`, y `licenses/` con las licencias originales de
**todos** los recursos exactos. Conserva la atribución y usa la misma versión
de OpenMoji para TTF y assets. La compilación no descarga nada:

```bash
./packaging/debian/build.sh --resources /ruta/a/recursos
```

Añade un quinto .deb, `md2pdf-resources`, que instala en
`/usr/share/md2pdf/fonts/` y `/usr/share/md2pdf/openmoji-pdf-rgb/`.
Los avisos se conservan en `/usr/share/doc/md2pdf-resources/`. No se
sobreponen tipografías del sistema ni se atribuye la WTFPL a fuentes o emojis.

## Integración futura con Docker

Este es un ejemplo de **cómo podría** simplificarse una imagen de v5,
no un cambio del Dockerfile compartido. Los .deb deben estar construidos
previamente, incluida la variante de recursos si se desea una imagen lista
para generar documentos sin recursos externos:

```dockerfile
FROM debian:trixie-slim
COPY out/md2pdf-common_*_all.deb out/md2pdf-v5_*_all.deb out/md2pdf-resources_*_all.deb /tmp/debs/
RUN apt-get update \
 && apt-get install -y --no-install-recommends /tmp/debs/*.deb \
 && rm -rf /var/lib/apt/lists/* /tmp/debs
ENV DEBUG=0 SPINNER=0
WORKDIR /work
ENTRYPOINT ["md2pdf"]
```

El paquete no elimina el tamaño físico de TeX Live o Chromium: simplifica su
instalación y permite seleccionar el motor (evitando el otro). Para reproducir
exactamente una infraestructura en el futuro, fijar también la imagen base y
las versiones de paquetes de Debian (por ejemplo, con snapshot).

## Pruebas

`bash packaging/debian/tests/packages.sh` comprueba contenido, lanzadores,
overrides, recursos opcionales y reproducibilidad. La prueba de integración
en Debian Trixie instala los .deb con APT, ejecuta ambos motores con
tipografías sustitutas **solo como prueba** y analiza los PDF. Los recursos
reales conservan sus propios nombres, licencias y versiones; no se
distribuyen fuentes sustitutas.
