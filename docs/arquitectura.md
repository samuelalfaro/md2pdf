# Arquitectura

[← md2pdf](../README.md)

## Los pasos de cada pipeline

Los tres scripts ejecutan sus pasos en orden y se detienen en el primero que falla. Publicar es siempre
posterior a las comprobaciones: si algo falla, el resultado se queda en el directorio temporal, junto al log.

| | `md2pdf_v5.sh` | `md2pdf_v3.sh` | `md2epub.sh` |
|---|---|---|---|
| 1 | Metadatos PDF/A | Diagnóstico de fuentes | CSS y fuentes |
| 2 | Diagnóstico de fuentes | Markdown → HTML5 (Pandoc) | Markdown → HTML5 (Pandoc) |
| 3 | Markdown → TeX (plantillas, Pandoc y filtro Lua) | HTML5 → PDF (Chromium) | Fórmulas a SVG (Chromium, `pdftocairo`) |
| 4 | Emojis OpenMoji usados | Comprobar símbolos y fuentes | HTML5 → EPUB 3 (Pandoc) |
| 5 | TeX → PDF (LuaLaTeX, dos pasadas) | Comprobar fórmulas | Comprobar fórmulas |
| 6 | Comprobar símbolos | Compactar (`qpdf`) | Reducir fuentes (opcional) |
| 7 | Listar fuentes incrustadas | **Publicar** | Licencias e inspección |
| 8 | Validar con veraPDF (opcional) | Listar fuentes incrustadas | **Publicar** |
| 9 | **Publicar** | | |

**Símbolos sin dibujo.** Si ninguna fuente tiene un carácter del documento, v5 y v3 no publican: muestran cuál es
y en qué línea del Markdown está. v5 lo lee del log de LuaLaTeX; v3 compara el texto del HTML con lo que cubren las
fuentes (necesita `fc-scan`). Los caracteres invisibles no cuentan. El EPUB no se comprueba, porque el lector
puede usar sus propias fuentes.

**Fuentes en v3.** Tras generar el PDF se comprueba con `pdffonts` que todas las fuentes son las del proyecto y
están incrustadas. Si Chromium resuelve algún símbolo con una fuente del sistema, se muestra cuál, el PDF no se
publica y queda en el directorio temporal. Sin `pdffonts` o `fc-scan` la comprobación se omite.

## Qué hace v5

- Fuentes por nivel de encabezado (H1–H6) y cascada de respaldo por contexto
  (cuerpo, cita, código, rejilla) hasta llegar a UnifontEx como última red.
- Emojis en color como PDF vectoriales de OpenMoji, con `ActualText` para que el texto siga siendo texto.
- Bloques de código en rejilla, celda a celda, con las columnas alineadas aunque cada glifo venga de una
  fuente distinta; con margen (ancla de copia y números de línea opcionales) y líneas largas partidas.
- Cortes de página en el código por líneas en blanco, con párrafos sin huérfanas ni viudas
  y rótulos pegados a su contenido.
- Copiar el código desde el PDF con Ctrl+A, Ctrl+C: el texto de cada línea se recupera aunque el código
  esté dibujado como formas (ver [Copiar código](codigo-y-enlaces.md#copiar-código-desde-el-pdf)).
- Enlaces subrayados con salto de tinta y halo, y código en línea con contorno, dibujados con la librería
  de efectos `fxlib` (solo colores planos y recortes: sin transparencias, válido hasta PDF/A-1).
- Comprobación estricta de recursos: si falta una fuente, falla con la lista de lo que falta
  (no cae en silencio a otra fuente).

## Scripts modulares y distribución autocontenida

Los tres motores tienen una única implementación. `bash/pipeline.sh` contiene
el ejecutor de pasos, cronómetro, progreso y gestión de estados opcionales.
LaTeX v5 vive en `latex/*.tex.in`: son plantillas de texto, con marcadores
`@@VARIABLE@@` sustituidos literalmente (sin `eval` ni un motor de plantillas).

Para desarrollar, ejecutar `./md2pdf_v3.sh`, `./md2pdf_v5.sh` o
`./md2epub.sh` dentro del checkout. Para distribuirlos:

```bash
./build_scripts.sh             # genera dist/{md2epub,md2pdf_v3,md2pdf_v5}.sh
./build_scripts.sh /ruta/salida
```

Cada fichero de distribución se puede copiar y ejecutar **por separado**.
Contiene su código, el ejecutor común y los recursos de texto necesarios
(CSS, tema, LaTeX, Lua y, para EPUB, licencias y el subconjuntador opcional).
No descarga nada ni instala dependencias. El constructor ensambla el motor y
los módulos Bash como código ejecutable directamente (sin extraer scripts ni
lanzar otro intérprete). Los heredocs literales contienen exclusivamente
recursos que requieren fichero: se materializan en el subdirectorio
`resources/` del único directorio temporal de cada conversión. No se crea
un directorio externo `md2pdf-standalone-*`. Cada motor incluye sólo los
recursos propios: v3 usa CSS, tema y filtros HTML; EPUB añade su CSS, filtro,
JavaScript de fórmulas, subconjuntador y licencias; v5 usa las plantillas LaTeX
y sus módulos Lua.
El motor `run_engine` aparece primero, los recursos de texto se agrupan en
`unpack_resources` y la secuencia completa de pasos (`run_pipeline`) queda
al final. El propio fichero se puede leer, editar y adaptar sin
el repositorio ni los módulos originales; el Bash se comprueba con `bash -n`.
`DEBUG=1` conserva también esos recursos para poder reproducir el diagnóstico;
`DEBUG=0` limpia los temporales al completar correctamente el trabajo;
si falla una conversión, conserva su directorio y log.

Los programas externos (Pandoc, Chromium, LuaLaTeX, QPDF, etc.), las TTF y
los PDF de OpenMoji se descargan de la release. Python y fontTools
siguen siendo opcionales en EPUB. El CSS integrado se utiliza por defecto en
la versión autónoma, y las variables de configuración y las rutas explícitas
siguen disponibles. Docker o los instaladores pueden distribuir los mismos
artefactos sin mantener otras variantes del código.

`test_tools/standalone.sh` prueba la distribución y la versión modular en una
infraestructura preparada, comparando texto y primera página de los PDF.

Con cada cambio en `main` que pasa las pruebas, el CI los construye y actualiza la release
[`scripts`](https://github.com/samuelalfaro/md2pdf/releases/tag/scripts), junto con `get-fonts.sh` y sus listas.

## Estructura del repositorio

- `md2pdf_v5.sh`: el script (LuaLaTeX). `md2pdf_v3.sh` y `md2pdf-chromium.css`: la variante con HTML y Chromium.
- `lua/`: `filter.lua` (filtro v5), `chromium-code.lua` (filas de código v3), `fxlib.lua` (efectos de enlaces y código en línea),
  `ttfglyph.lua` (contornos de glifo TrueType), `codecopy.lua` (margen y ancla), `gridwrap.lua` (líneas largas),
  `linkcopy.lua` (copia de enlaces), `tablefx.lua` (ancho y pintura de las tablas editoriales),
  `formfield.lua` (campos de formulario).
- `tests/`: documentos de prueba y sus PDF. `test_tools/`: scripts de comprobación. `tools/`: generación de los PDF de OpenMoji. `docker/` y `Dockerfile`: la imagen. `packaging/debian/`: los paquetes `.deb`.
- `bash/` y `latex/`: módulos Bash y plantillas LaTeX; `build_scripts.sh` los une en `dist/`. `docs/`: esta documentación.
- `lab/`: bancos de pruebas de los experimentos (copia de código, efectos, contornos de glifo).

## Pruebas

Los `.md` de [tests/](../tests/) cubren casos difíciles; el detalle está en [tests/README.md](../tests/README.md).

## Publicar una versión

En GitHub, **Actions → Preparar versión → Run workflow**, con el número de versión. Descarga las fuentes reales, genera
las muestras de `tests/` ([tools/muestras.sh](../tools/muestras.sh)), valida con veraPDF las de v5 y deja todo, con los
scripts autocontenidos, en una release en borrador. Si algo falla no hay borrador, y lo generado queda siete días en la ejecución.

El borrador solo lo ven los colaboradores del repositorio: hay que revisarlo y publicarlo a mano.
