# Avisos de terceros y agradecimientos

Este repositorio **no** incluye fuentes ni emojis: los scripts los esperan en disco
(ver README). Cada recurso se distribuye bajo su propia licencia y pertenece a sus autores.
Gracias a todas las personas y equipos que los hacen posibles.

Los PDF generados incrustan subconjuntos de estas fuentes y, en v5, dibujos de OpenMoji.
Quien publique esos PDF debe conservar la atribución que se indica abajo.

Los EPUB de `md2epub.sh` empaquetan las fuentes locales completas o, con
`MD_EPUB_SUBSET=1`, subconjuntos específicos del libro generados con fontTools.
El subconjuntado conserva los avisos de copyright y licencia de las fuentes y
distingue sus nombres internos; no cambia las fuentes instaladas. Al
redistribuir un EPUB, conserva la página de créditos, los textos de licencia
y el registro por fuente incorporados en `EPUB/licenses/`, que identifica los ficheros subconjuntados
(incluido OpenMoji, CC BY-SA 4.0).
No se les aplica la WTFPL.


## Fuentes y emojis

| Recurso | Autoría | Licencia |
|---|---|---|
| **OpenMoji** (emojis; `OpenMoji-black-glyf.ttf`, `OpenMoji-color-glyf_colr_0.ttf` y los PDF vectoriales de color) | [OpenMoji](https://openmoji.org), proyecto de código abierto de la **HfG Schwäbisch Gmünd** (Universidad de Diseño de Schwäbisch Gmünd, Alemania). Creado por Benedikt Groß y Daniel Utz, con más de 70 estudiantes y colaboradores externos. Equipo completo: <https://openmoji.org/about/#team> | CC BY-SA 4.0 (gráficos). Su código, LGPL-3.0 |
| **Fira Sans** | Erik Spiekermann y Ralph du Carrois (Carrois Type Design), con Edenspiekermann, para Mozilla | SIL Open Font License 1.1 |
| **Fira Math** (`FiraMath-Regular.otf`) | Xiangdong Zeng, sobre Fira Sans y FiraGO | SIL Open Font License 1.1 |
| **Abyssinica SIL** | SIL International (Global Software Support / Non-Roman Script Initiative) | SIL Open Font License 1.1 |
| **Ubuntu Mono** | Dalton Maag, para Canonical y la comunidad Ubuntu | Ubuntu Font Licence 1.0 |
| **UnifontEx** (`UnifontExMono.ttf`) | stgiga, sobre **GNU Unifont** y sus colaboradores | SIL OFL 1.1 y GPL 2.0 o posterior, según su documentación |

### Atribución de OpenMoji

> All emojis designed by [OpenMoji](https://openmoji.org/) – the open-source emoji and icon
> project of the HfG Schwäbisch Gmünd. License: [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

Texto sugerido por el propio proyecto. Se recomienda añadirlo allí donde se publiquen PDF
con emojis de OpenMoji.

## Estado de la verificación

- **OpenMoji** y **UnifontEx**: licencias y autoría comprobadas en el README del repositorio
  de OpenMoji y en las páginas del proyecto UnifontEx.
- **Fira Sans, Abyssinica SIL y Ubuntu Mono**: textos originales de los proyectos
  o paquetes de distribución, documentados en [fonts/licenses](fonts/licenses/README.md).
  Deben corresponder a las versiones tipográficas utilizadas.
- Esto es información, no asesoramiento legal. La condición *ShareAlike* de CC BY-SA sobre los
  PDF que incrustan dibujos de OpenMoji conviene revisarla antes de publicar a gran escala.

## Texto de prueba

`tests/UTF-8-demo.md` envuelve el texto «UTF-8 encoded sample plain-text file» de
Markus Kuhn (2002-07-25, CC BY, según indica el propio fichero).

`tests/CopiaCodigo.md` incluye código de terceros como texto de prueba: la implementación de
referencia de *Improved Noise* de Ken Perlin (la cabecera del fichero indica «COPYRIGHT 2002 KEN PERLIN»)
y un fragmento de `math.js` del repositorio `kenperlin/bici` (github.com/kenperlin/bici). Las licencias de
ambos están **pendientes de contrastar** con sus fuentes; hasta entonces, la autoría es de sus autores y
el fragmento está ahí solo para probar la copia de código.
