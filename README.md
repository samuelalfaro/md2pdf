# md2pdf

Convierte Markdown en documentos para guardar y compartir: PDF de archivo, PDF ligero o EPUB.

Nació para conservar conversaciones con IA como «píldoras de conocimiento»: preguntas como citas,
respuestas debajo, estructura intacta y texto, código, fórmulas y emojis que sobrevivan al paso del tiempo.

```bash
./md2pdf_v5.sh apuntes.md     # PDF/A, con LuaLaTeX
./md2pdf_v3.sh apuntes.md     # PDF, con Chromium
./md2epub.sh   apuntes.md     # EPUB 3
```

El resultado se escribe junto al `.md`. Hacen falta Pandoc, el motor de cada script y las fuentes, que se
descargan con `./fonts/get-fonts.sh`: ver [Instalación](docs/instalacion.md).

**Sin clonar el repositorio.** Cada script existe también en un solo fichero, siempre en su última versión:
[`md2pdf_v5.sh`](https://github.com/samuelalfaro/md2pdf/releases/download/scripts/md2pdf_v5.sh),
[`md2pdf_v3.sh`](https://github.com/samuelalfaro/md2pdf/releases/download/scripts/md2pdf_v3.sh) y
[`md2epub.sh`](https://github.com/samuelalfaro/md2pdf/releases/download/scripts/md2epub.sh). Las instrucciones están en
[su página de descarga](https://github.com/samuelalfaro/md2pdf/releases/tag/scripts).

## ¿Cuál uso?

| | `md2pdf_v5.sh` | `md2pdf_v3.sh` | `md2epub.sh` |
|---|---|---|---|
| **Para** | archivar y publicar | un PDF rápido, sin instalar LaTeX | leer en el móvil o en un lector |
| **Motor** | LuaLaTeX | Chromium | Pandoc |
| **Resultado** | PDF/A-2u, 1b o 3u | PDF | EPUB 3 |
| **Solo aquí** | formularios, copia de código y enlaces, cabeceras y pies | estilo por CSS | texto reajustable |

## Cómo funciona

![Un Markdown pasa por Pandoc y se convierte en HTML o TeX; después, con las tipografías, Pandoc crea el EPUB, Chromium el PDF y LuaLaTeX el PDF/A](docs/pipelines.svg)

Las tipografías entran en el último cambio de formato (**Aa**). Si algo falla, el script explica el motivo y no
publica nada. Todos los pasos están en [Arquitectura](docs/arquitectura.md).

## Documentación

**Empezar**

- [Instalación](docs/instalacion.md): programas, fuentes y dónde se buscan.
- [Paquetes `.deb`](packaging/debian/README.md) e [imagen Docker](docker/README.md), ambos experimentales.

**Escribir**

- [Código y enlaces](docs/codigo-y-enlaces.md): bloques, números de línea y cómo copiarlos desde el PDF.
- [Fórmulas](docs/formulas.md)
- [Formularios](docs/formularios.md): campos que se rellenan en el visor.
- [Tablas](docs/tablas.md)
- [Encabezados y pies de página](docs/encabezados-y-pies.md)

**Formatos**

- [PDF/A y validación](docs/pdf-a.md)
- [EPUB 3](docs/epub.md)

**Por dentro**

- [Variables de entorno](docs/variables.md)
- [Arquitectura](docs/arquitectura.md): pipelines, módulos y scripts de un solo fichero.
- [Pruebas](tests/README.md)

## The Breakfast Club

Cinco arquetipos claros:

- **El deportista**  
  Fuerte, competitivo, acostumbrado a ganar.  
  Lleva el peso de las expectativas ajenas y apenas
  se permite mostrar debilidad.

- **La princesa**  
  Popular, cuidadosa de su imagen, siempre en el centro.  
  Sabe moverse entre las apariencias, aunque por dentro
  también carga con sus propias dudas.

- **El cerebrito**  
  Inteligente, responsable, el que siempre tiene la respuesta.  
  Se esconde detrás del conocimiento porque le resulta
  más seguro que arriesgarse a fallar.

- **La rara**  
  Silenciosa, impredecible, difícil de catalogar.  
  Observa más de lo que habla y guarda un mundo
  propio al que casi nadie tiene acceso.

- **El rebelde**  
  Provocador, desafiante, el que se niega a encajar.  
  Usa la confrontación como escudo y esconde,
  detrás de la actitud, una vulnerabilidad real.

La combinación de tipografías es deliberadamente ecléctica, al estilo
más ochentero de Cyndi Lauper: tutú de bailarina, mallas de colores
y botas de seguridad, todo a la vez. Ninguna pertenece a un grupo
homogéneo ni pretende completar a las demás; cada una aporta lo suyo
y carga con sus propias carencias.

- **Abyssinica SIL**  
  Diseñada originalmente para traducir la Biblia al etíope (geʽez).  
  Sin negrita ni cursiva. Curiosamente, una de las serif latinas más
  hermosas y equilibradas que existen.

- **Fira Sans**  
  Grotesca humanista creada para el desaparecido Firefox OS.  
  Amplia gama de pesos. Soporta sin destacar, sin caer nunca en lo
  corporativo soso.

- **OpenMoji**  
  Diseño plano extremadamente cuidado, con una paleta de colores
  especialmente bien elegida. Aporta el color y el gesto donde las
  tipografías de texto no llegan.

- **Ubuntu Mono**  
  Una de las monoespaciadas más características y con personalidad.  
  Casi nunca se usa para programar (otras están más de moda), pero
  en un documento de texto destaca e identifica de inmediato.

- **UnifontEx**  
  La pixelada. Cubre prácticamente todo Unicode y aparece justo
  donde las demás no alcanzan.

Asignar cada arquetipo a una tipografía (o al revés) sería hacer lo mismo
que el subdirector Richard Vernon. Mejor describirlos y dejar que cada 
uno los asocie como quiera.

[Simple Minds: Don't You (Forget About Me)](https://www.youtube.com/watch?v=4gLVqjIvokc)

## Licencia

La licencia [WTFPL v2](LICENSE) se aplica **únicamente al código original de md2pdf
publicado en este repositorio**, salvo indicación expresa de otra licencia en un componente.
No se extiende a las obras, recursos ni dependencias de terceros.

Los avisos de terceros están en [NOTICE.md](NOTICE.md).

### Tipografías

| Fuente            | Archivo                     | Licencia                                                      | Autor                     |
|-------------------|-----------------------------|---------------------------------------------------------------|---------------------------|
| Abyssinica SIL    | `AbyssinicaSIL-Regular.ttf` | [SIL OFL 1.1](fonts/licenses/AbyssinicaSIL-OFL.txt)                          | SIL International         |
| Fira Sans         | `FiraSans-*.ttf`            | [SIL OFL 1.1](fonts/licenses/FiraSans-OFL.txt)                               | bBoxType / Carrousel      |
| Fira Math         | `FiraMath-Regular.otf`      | [SIL OFL 1.1](fonts/licenses/FiraMath-OFL.txt) | Xiangdong Zeng            |
| OpenMoji          | `OpenMoji-*.ttf` y PDFs     | [CC BY-SA 4.0](fonts/licenses/OpenMoji-CC-BY-SA.txt)                         | HfG Schwäbisch Gmünd      |
| Ubuntu Mono       | `UbuntuMono-*.ttf`          | [Ubuntu Font License 1.0](fonts/licenses/UbuntuMono-License.txt)             | Dalton Maag / Canonical   |
| UnifontExMono     | `UnifontExMono.ttf`         | [GPL-2.0+ con excepción de fuente](fonts/licenses/UnifontExMono-License.txt) | Proyecto Unifont / stgiga |

### Materiales de ejemplo

Los Markdown de ejemplo y sus PDF incluyen obras ajenas elegidas
conscientemente, tanto por su valor técnico como por la calidad de
su escritura. Se mantiene la atribución y la licencia de cada una:

- [UTF-8-demo](https://www.cl.cam.ac.uk/~mgk25/ucs/examples/UTF-8-demo.txt) de
  Markus Kuhn (CC BY, versión exacta no indicada en el original).

- [math.js del proyecto bici](https://github.com/kenperlin/bici/blob/main/core/js/math.js)
  de Ken Perlin (MIT según el
  [package.json del proyecto](https://github.com/kenperlin/bici/blob/main/package.json)).

- [Improved Noise](https://mrl.cs.nyu.edu/~perlin/noise/) de Ken Perlin 
  (copyright 2002). Se incluye la implementación de referencia original 
  tal como la publicó el autor (incluidos los tabuladores de 3 espacios 
  y el formato original), como homenaje a uno de los algoritmos más 
  influyentes y elegantemente escritos de la historia de los gráficos 
  por ordenador. 

  **No se ha localizado ninguna licencia explícita de redistribución** 
  para ese código concreto. Por tanto, ese archivo **no está cubierto 
  por la WTFPL** ni por ninguna otra licencia de este repositorio. 
  Se proporciona únicamente como material de prueba y referencia 
  histórica. Quien desee redistribuirlo debe verificar por sí mismo 
  la situación de derechos o sustituirlo por una reimplementación 
  propia o de terceros ya licenciada.

La atribución no sustituye al permiso. Todos los materiales de terceros
se incluyen solo como prueba y homenaje; en ningún caso se pretende
relicenciarlos ni modificar sus términos originales.
