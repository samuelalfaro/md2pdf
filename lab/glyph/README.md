# Sonda de contornos de glifos con MetaPost

Prueba si el operador `glyph ... of ...` de MetaPost (mplib) puede dar el contorno de un glifo
de las fuentes del proyecto, para usarlo en efectos fx (halo y recortes con trazados, sin texto
que copiar).

    texlua probe.lua RUTA_A_LA_FUENTE [glifo]

Resultado esperado: `estado 0` y el número de puntos de la trayectoria.

Notas (24-12-2026): en el entorno de pruebas (MetaPost 2.02) la sonda falló con
«TFM file is bad» al pasar un `.ttf` o `.pfb`: `glyph` parece exigir una fuente con TFM y entrada
en `psfonts.map`. No se completó una prueba positiva allí; falta probar con las fuentes reales.
Alternativa si no funciona: leer la tabla `glyf` de los TTF directamente en Lua.

## Contornos directos de TTF (ttfglyph.lua)

`lua/ttfglyph.lua` (en la raíz del repositorio) lee la tabla `glyf` de un TTF en Lua puro (sin dependencias) y devuelve el contorno
de un glifo como operadores de trazado PDF (`m l c h`). No necesita MetaPost ni TFM.

    texlua test-ttf.lua RUTA/FiraSans-Medium.ttf salida.pdf ["texto"]

`salida.pdf` tiene tres filas: relleno con los contornos, trazo de 4 pt (el halo) y un calado con
clip par-impar (rectángulo más contornos: el texto queda como hueco). Sin texto PDF, así que no hay
nada que copiar. Comprobado con DejaVu Sans: coincide con FreeType, incluidos los glifos
compuestos (é, Á, ñ), y las tres filas se ven igual en pdftoppm, pdftocairo y PDFium.

Límites: solo TTF con contornos cuadráticos (no OTF/CFF ni TTC); los glifos compuestos que alinean
por puntos se colocan en (0, 0); si un glifo tiene contornos que se solapan (fuentes variables), el
clip par-impar deja un hueco incorrecto en el solape. Falta probarlo con Fira, Abyssinica y
Ubuntu Mono reales.
