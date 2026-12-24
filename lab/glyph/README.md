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
