# ANSI art: terminal de papel (experimental)

El bloque `ascii-art` combinado con `old-terminal` interpreta exclusivamente los
colores SGR. Sigue usando la rejilla y la cara regular UnifontExMono; el lexer no
interviene. La interpretación es independiente de `MD_CODE_HIGHLIGHT` y
`MD_CHROMIUM_HIGHLIGHT` porque los colores proceden del propio documento.

- Paleta de 16 colores (30–37, 40–47, 90–97, 100–107).
- 256 colores (`38;5;n`, `48;5;n`) y RGB (`38;2;r;g;b`, `48;2;r;g;b`).
- Reset completo (0), de primer plano (39), de fondo (49) e inversión (7/27).
- Se conserva el estado a través de filas; los espacios de fondo son celdas
  pintadas, no sangría descartable. El color no ocupa columnas.
- No se interpretan movimientos del cursor, OSC, parpadeos, subrayados,
  negritas ni cursivas. Los controles no soportados se representan con
  caracteres visibles (ESC como U+241B), nunca se ejecutan.
- En el texto recuperable sólo queda el dibujo visible (sin SGR). Las secuencias
  originales se conservan en el Markdown fuente.
- Los fondos de v5 son reglas vectoriales sólidas, con un pequeño solape de
  tinta de 0,3 pt a derecha y abajo para reducir juntas de antialiasing. La
  rejilla reserva el mismo ancho y alto lógico que antes. Se permite paginar
  y partir filas largas igual que en los demás bloques: diseñar el arte al
  ancho disponible evita deformarlo.

`ansi-art.md` contiene escapes ESC auténticos. Si se edita en un editor que no
permite insertarlos fácilmente, se puede regenerar con:

```bash
lab/ansi-art/make-demo.sh > lab/ansi-art/ansi-art.md
```

La cerca Markdown de Pandoc es ` ```{.ascii-art .old-terminal} `. Un ejemplo
mínimo escrito desde Bash:

```bash
printf '```{.ascii-art .old-terminal}\n\033[31;44mRojo sobre azul\033[0m\n```\n' > arte.md
```

Desde la raíz del repo:

```bash
MD_CHROMIUM_CSS_SOURCE="$PWD/md2pdf-chromium.css" ./md2pdf_v3.sh lab/ansi-art/ansi-art.md
MD_CODE_COPY=1 ./md2pdf_v5.sh lab/ansi-art/ansi-art.md
bash test_tools/ansi-art.sh
```

La vista de laboratorio sirve para probar el aspecto; la conformidad del PDF/A
completo debe verificarse por separado con veraPDF.
