# Encabezados y pies de página (v5)

[← md2pdf](../README.md)

Cada encabezado y pie tiene tres zonas de una línea, configurables por separado
para páginas impares (`ODD`) y pares (`EVEN`). El centro está en el centro
del área de texto; exterior e interior intercambian izquierda y derecha.

| | Interior (`INNER`) | Centro (`CENTER`) | Exterior (`OUTER`) |
|---|---|---|---|
| Impar | izquierda | centro | derecha |
| Par | derecha | centro | izquierda |

Las doce variables siguen el patrón
`MD_HEADER_{ODD,EVEN}_{INNER,CENTER,OUTER}` y
`MD_FOOTER_{ODD,EVEN}_{INNER,CENTER,OUTER}`.
Por defecto, las dos zonas exteriores del pie contienen `\pagemark` (número de
página); las otras diez están vacías. Asignar una cadena vacía desactiva incluso
el número de página. Los valores son fragmentos **LaTeX de una línea** (texto
breve, con los caracteres especiales escapados; cada zona ocupa un tercio).
Se pueden usar `\pagemark`, `\today`, `\leftmark` (último H1) y `\rightmark`
(último H2 de la página, o el vigente si no hay uno nuevo); un H1 reinicia H2.
Las marcas contienen el texto de los títulos, sin enlaces ni imágenes.

El color del texto y el separador horizontal de cada banda son independientes:

| Variables | Valor por defecto | Función |
|---|---|---|
| `MD_HEADER_COLOR` / `MD_FOOTER_COLOR` | `0,0,0` | Color del texto (RGB 0–255) |
| `MD_HEADER_RULE` / `MD_FOOTER_RULE` | `0pt` | Grosor de la línea; cero la desactiva |
| `MD_HEADER_RULE_COLOR` / `MD_FOOTER_RULE_COLOR` | `120,120,120` | Color de la línea (RGB 0–255) |
| `MD_HEADER_RULE_GAP` / `MD_FOOTER_RULE_GAP` | `2pt` | Separación de la caja tipográfica |

La línea de cabecera queda debajo del texto y la de pie encima. Ambas recorren
el ancho del área de texto y son reglas vectoriales, sin transparencia. No
cambian los saltos de página ni el ancho del cuerpo. Ajusta la separación
teniendo en cuenta los márgenes de página.

Las fuentes usadas deben cubrir los caracteres elegidos. El estilo `plain`
respeta la misma configuración y `empty` sigue sin encabezado ni pie.

```bash
MD_HEADER_EVEN_INNER='\leftmark' \
MD_HEADER_ODD_INNER='\rightmark' \
MD_HEADER_ODD_OUTER='\today' \
MD_HEADER_COLOR=37,64,92 MD_HEADER_RULE=0.5pt MD_HEADER_RULE_COLOR=37,64,92 \
MD_FOOTER_COLOR=80,80,80 MD_FOOTER_RULE=0.35pt \
MD_HEADER_FOOTER_COPY=0 \
./md2pdf_v5.sh tests/PageMargins.md
```

`MD_HEADER_FOOTER_COPY` sustituye **e invierte** `MD_FOOTER_SHAPE`. Con su valor
predeterminado `0`, las doce zonas se dibujan mediante contornos TrueType, sin
texto PDF seleccionable. Si una fuente no permite extraer los contornos, se
notifica un error en lugar de dejar texto copiable inadvertidamente.
Con `1` se componen como texto normal; la copia del cuerpo, los enlaces y los
bloques de código sigue siendo independiente. No se modifica la geometría del
cuerpo ni el modo de copia de v3.

La cabecera del script lista más variables (fuentes por rol, espaciados, viñetas…); algunas de
esa lista están desactualizadas respecto al código.
