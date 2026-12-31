# Cuaderno de imprenta · laboratorio de tablas

Experimento autónomo en LuaTeX, **sin entrada Markdown**. No modifica v5 ni v3.
`tablas.lua` contiene las muestras y el prototipo geométrico, y `tablas.tex` es
el lanzador de dos páginas. [Ver el PDF](tablas.pdf).

```bash
cd lab/tablas
MD_TABLE_FONT_DIR="$HOME/.local/share/md2pdf/fonts" luatex tablas.tex
```

La ruta por defecto es la de md2pdf; también acepta `MD_USER_FONTS_PATH`.
Las fuentes no se distribuyen en este directorio. Se emplean las TTF del proyecto:
Abyssinica SIL para cabeceras, Fira Sans Book/Medium/BookItalic/SemiBoldItalic para
las celdas, OpenMoji Black y UnifontEx Mono. La cascada de cobertura se comprueba
en las fuentes reales: cabecera → cuerpo → emoji → Unifont; cuerpo → cabecera →
emoji → Unifont. Las variantes de Fira se conservan cuando poseen el carácter.

## Geometría

- Ancho natural: el mayor contenido de cada columna más sus márgenes. Si
  es demasiado estrecha, se ensancha hasta un mínimo (48 % de la caja en
  esta muestra); si resulta demasiado ancha, se ajusta hasta el máximo (94 %
  por defecto), **sin reducir el tamaño tipográfico**. Se da prioridad a no
  partir palabras ni números, y el texto largo fluye en varias líneas.
- Cada fila toma la altura de su celda más alta. Se puede alinear el contenido
  de las columnas a izquierda, centro o derecha. Los importes se alinean a la
  derecha y no se dibujan divisiones entre columnas.
- Un contorno redondeado y fino (0,45 pt), un filete bajo la cabecera (0,35 pt),
  sin separadores horizontales entre las filas del cuerpo.
- Cebra de muy baja densidad, gris 0,965 por defecto en pares. Las bandas se
  recortan por el trazado común, respetando las cuatro esquinas.
- **Blanco significa ausencia de pintura**, no un rectángulo blanco. Se aceptan
  tanto números de gris 0–1 como tablas RGB de componentes 0–1. `false`,
  `1` y `{1,1,1}` desactivan el relleno; el encabezado tiene su propio color
  de fondo opcional.

Los ajustes están en `defaults` al principio de `tablas.lua`. Cada tabla puede
sobrescribirlos, por ejemplo:

```lua
style = {
  min_fraction = 0.48,
  max_fraction = 0.94,
  radius = 4,
  border_width = 0.45,
  separator_width = 0.35,
  header_fill = false,
  odd_fill = false,
  even_fill = 0.965,
}
```

El PDF contiene texto TrueType seleccionable y formas vectoriales, no imágenes
ni transparencia. **No se ha validado como PDF/A.** La medición utiliza las
métricas reales de las fuentes, pero el cargador del laboratorio no hace
shaping HarfBuzz, ligaduras ni kerning. La futura integración debe reutilizar
la composición tipográfica, el fallback y la segmentación de páginas del
pipeline real. Este prototipo mide y pinta tablas completas, todavía no
repite la cabecera en las tablas que abarquen varias páginas.
