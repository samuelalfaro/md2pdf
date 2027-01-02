# Pruebas

| Fichero | Qué comprueba |
|---|---|
| `UTF-8-demo.md` | El UTF-8-demo de Markus Kuhn dentro de un bloque de código: matemáticas, IPA, APL, cajas, griego politónico, georgiano, ruso, tailandés, amárico, runas, braille y tablas de trazos. Origen del modo rejilla; sirve también para revisar los cortes de página (deben caer en línea en blanco). |
| `CopiaCodigo.md` | Código de varios lenguajes (Python con tabuladores, YAML, Java, JavaScript) con líneas largas y líneas en blanco: ajuste de línea, margen, números y copia con Ctrl+A / Ctrl+C. |
| `enlaces_stress.md` | Enlaces largos, en negrita, en listas y en celdas: subrayado, halo, corona y copia. |
| `Tablas.md` | Tabla compacta, tabla larga multipágina, cabecera repetida y leyenda. |
| `Encabezados.md` | Encabezados con comillas, signos y emoji. |
| `PageMargins.md` | Tres páginas para comprobar las zonas par/impar, las marcas H1/H2 y la copia del cuerpo. |
| `Herramientas.md` | Emoji y escrituras mezcladas en encabezados. |
| `Listas.md` | Listas con código en línea, énfasis y párrafos largos. |
| `Formulas.md` | Fórmulas en línea y en bloque: alturas, cortes de línea, matrices, casos, desbordes, símbolos y contextos (listas, citas, tablas, títulos, enlaces). |
| `FormulasErrores.md` | Fórmulas que LaTeX no entiende (paquete ausente, comando inexistente, llaves sin cerrar): el fallo debe señalar la fórmula. |
| `Notas.md` | Notas al pie: muchas a la vez, largas, con código y fórmulas, en títulos, listas, citas, tablas y enlaces, y cruzando de página. |
| `Formulario.md` | Campos de formulario de v5 (`[[____]]`) en párrafos, listas, citas y tablas, de 1 a 120 caracteres; el código no se convierte. |

## Nombre de los PDF

Cada `.md` tiene sus PDF junto a él:

- `<nombre>_v3.pdf`: generado con `md2pdf_v3.sh` (Chromium).
- `<nombre>_v5.pdf`: generado con `md2pdf_v5.sh` (LuaLaTeX).
- `<nombre>_v5_A1b.pdf`: lo mismo con `PDF_A_STANDARD=a-1b`.
- `CopiaCodigo_v5_<A1b|A2u>_<Default|ON>.pdf`: el estándar PDF/A y, con `ON`, la copia de código activada
  (`MD_CODE_COPY=1`); `Default` es el valor por defecto. Todos con números de línea.

## Validación

veraPDF 1.30.4: `UTF-8-demo` (normal y con código como formas) pasa PDF/A-2u y PDF/A-1b;
`enlaces_stress` pasa PDF/A-1b. Los demás documentos no se han validado todavía.
La copia de código se ha probado a mano en varios visores (ver [Copiar código desde el PDF](../docs/codigo-y-enlaces.md#copiar-código-desde-el-pdf)).


`bash test_tools/notas.sh` comprueba que toda nota al pie llega al PDF de v5, también las de títulos y tablas.

`VERAPDF=/ruta/a/verapdf bash test_tools/verapdf.sh` verifica el último paso de v5
con veraPDF real y los PDF de referencia, aislando la compilación (Pandoc y
LuaLaTeX se sustituyen solo en la prueba). Comprueba perfiles 2u y 1b,
no conformidad, opciones desactivadas, falta del ejecutable e informes fallidos.
