# B&W grabado / aguafuerte

Efecto de laboratorio: el glifo deja de ser texto y pasa a ser **forma**.
La trama la pones tú. El contorno cierra. Solo negro y blanco.

## Idea

Misma lógica que un grabado (guardando las distancias):

1. **Trama** dentro de la forma del glifo (líneas, cruzado, puntos…)
2. **Clip** a la silueta del glifo (`W n`)
3. **Stroke** del contorno encima

Sin RGB. Operadores `0 g` / `1 g`. Sin texto PDF: no hay nada que copiar ni seleccionar.

## Filas del demo

| nombre     | qué hace                                      |
|------------|-----------------------------------------------|
| solido     | relleno negro (referencia)                    |
| hatch-45   | líneas a 45° (aguafuerte clásica)             |
| hatch-135  | líneas a 135°                                 |
| cruzado    | ambas direcciones (mezzotinta pobre)          |
| horizontal | líneas horizontales (cobre / plotter)         |
| puntos     | estipple                                      |
| contorno   | solo stroke                                   |
| grabado    | trama 45° + stroke exterior (efecto completo) |

## Uso

```bash
# desde lab/fx/bw-grabado/
texlua grabado.lua [fuente.ttf] [salida.pdf] ["texto"]

texlua grabado.lua ../../fonts/.../FiraSans-Medium.ttf demo.pdf "md2pdf"
texlua grabado.lua /usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf bw-grabado.pdf "Grabado"
```

Necesita `ttfglyph.lua` (en este directorio o en `lua/` del repo).

## Por qué está en el lab

Encaja con el camino B&W / GrayScale del proyecto: control de trama en lugar de dejar que el RIP o la impresora inventen los medios tonos. El mismo andamiaje (`ttfglyph` + clip + stroke) sirve después para un modo de salida serio, sin pasar por RGB.

## Límites

- Solo TTF con contornos cuadráticos (igual que `ttfglyph`).
- La trama se genera en el bbox del glifo y se recorta: no es un patrón PDF reutilizable.
- Densidad fija por fila; un siguiente paso sería densidad según un “gris virtual” por glifo o por zona.
