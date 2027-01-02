# Código y enlaces

[← md2pdf](../README.md)

## Bloques de código

Todos los bloques, con o sin lenguaje, usan la misma presentación: rejilla en v5 y filas HTML alineadas
por Chromium en v3. `txt` (o `default`) es un lexer neutro; los nombres de lenguajes reconocidos conservan
su resaltado. No hace falta ninguna clase para activar la rejilla.

La única clase editorial reservada es `old-terminal`. Combina el lenguaje con esta clase mediante atributos
de cerca estándar de Pandoc:

````markdown
```{.java .old-terminal}
public class Demo {}
```
````

Usa exclusivamente la cara regular de `UnifontExMono.ttf` (sin cascada de fuentes en v5; en v3 se declara
sólo esa cara y Chromium conserva su mecanismo de último recurso para caracteres ausentes). El resto de la
rejilla —numeración, cortes, copia— es el mismo. Al habilitar el lexer, los tokens usan una paleta de color
común sin negrita ni cursiva: en v5 con `MD_CODE_HIGHLIGHT=mono`, en v3 salvo `MD_CHROMIUM_HIGHLIGHT=none`.
Sin lexer, sigue siendo texto negro. En v5 un glifo ausente en esa fuente es un error explícito, no una
sustitución silenciosa que pueda incumplir PDF/A.

Experimentalmente, ` {.ascii-art .old-terminal} ` interpreta los colores ANSI SGR (primer plano y fondo),
sin lexer ni emulación del cursor. Véase [el laboratorio ANSI art](../lab/ansi-art/README.md).

- **Margen.** Cada línea lógica lleva un *ancla* (por defecto `│`, en gris) y, si se pide, su número de línea
  (algo más pequeño que el código, del mismo gris). El margen es igual con el código como texto o como forma.
- **Líneas largas.** Se parten por celdas al ancho disponible. La primera fila lleva el margen; las siguientes
  llevan en el margen una marca de continuación (`↳`) y el texto sangrado: la sangría de la línea más
  `MD_CODE_WRAP_INDENT` celdas. La marca y los números son formas: no se seleccionan ni se copian.
- **Líneas en blanco.** Con margen son filas numeradas. El corte de página natural cae después del blanco,
  nunca antes, para que no quede un blanco arriba de la página.

## Copiar código desde el PDF

```bash
MD_CODE_COPY=1 MD_CODE_LINENUMBERS=1 ./md2pdf_v5.sh fichero.md   # código como formas, copiable por ancla, con números
```

`MD_CODE_COPY` decide cómo se copia el código y qué función tiene el ancla:

| `MD_CODE_COPY` | Código | Ancla | `ActualText` |
|---|---|---|---|
| `0` (por defecto) | texto del PDF | forma, no seleccionable | no |
| `1` | formas (contornos de glifo, sin texto) | texto real, seleccionable | sí: el texto de la línea |

Con `1`, al seleccionar y copiar, el visor sustituye cada ancla por el texto de su línea. El ancla se apaga solo
si se indica explícitamente (`MD_CODE_ANCHOR=` vacío o `0`); con `MD_CODE_COPY=1` y sin ancla el código no se
podría copiar, y el script lo avisa.

Cada visor interpreta el texto a su manera; no es un defecto del PDF. Lo observado hasta ahora:

- xreader respeta el texto de cada línea, pero aplica normalización de compatibilidad Unicode al copiar.
- Chromium conserva las líneas, pero colapsa espacios y tabuladores y pierde las líneas en blanco finales de página.
- Firefox, Ghostscript y versiones antiguas de `mutool` pegan el ancla en lugar del texto.
- Las líneas en blanco al final de página varían según el visor.
- Los tabuladores se expanden a espacios en el texto de copia. Para el texto exacto,
  `MD_ATTACH_SOURCE=1` adjunta el Markdown original (experimental, ver la tabla de variables).

## Copiar enlaces

Con `MD_LINK_COPY=1`, al copiar un enlace se pega `[texto](url)`; lo visible y seleccionable sigue siendo solo el texto.
Se pone `/ActualText` en la primera palabra (`[palabra`) y en la última (`palabra](url)`), cada una en una caja
indivisible (una sola palabra: `[palabra](url)`); las intermedias no cambian. Esas dos palabras no se parten con guion
al final de línea. No se envuelven los autoenlaces (`<https://…>`, URL o correo con texto igual al destino) ni los
enlaces internos (`#ancla`). Se copia el texto plano, sin el formato del interior (negrita, código) y sin el título del
enlace. Los visores que ignoran `/ActualText` (Firefox, Ghostscript) pegan solo el texto. Banco de pruebas: [lab/enlaces](../lab/enlaces).
