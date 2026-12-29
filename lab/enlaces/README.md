# Banco de copia de enlaces

Objetivo: que al copiar un enlace del PDF se pegue `[texto](url)` y no solo `texto`, sin cambiar lo que se ve.
Solo enlaces `[texto](url)` externos; no los autoenlaces (URL o correo con texto igual al destino) ni los internos.
El título (`"título"`) no se copia, y el formato interno del texto (negrita, código) se pega como texto plano.

Mecanismo: dos piezas de texto invisible (`3 Tr`) con glifos reales y ToUnicode, cada una en una caja de ancho 0:
`[` justo antes del texto del enlace y `](url)` justo después. No usa `/ActualText`.

Compilar y medir: `LNK_VAR=a luatex enlaces.tex` (FXLAB_TTF / FXLAB_BOLD = otras fuentes TTF) y
`python3 puntua.py enl_a.pdf` (poppler, MuPDF y PDFium frente a `esperado.txt`; necesita pymupdf y pypdfium2).
`cuerpo.tex` tiene el texto de prueba: enlace simple, partido en varias líneas, entre paréntesis y comas,
con fuente en negrita dentro, autoenlace y correo sin envoltorio, y un enlace que cruza de página (`enl_pagina.pdf`,
con `\vsize=47mm`).

## Resultados (sandbox; no hay Firefox, Chrome, xreader ni pdf.js)

| Variante (`LNK_VAR`) | Resultado |
|---|---|
| `a` caja de ancho 0, glifos a tamaño normal | Elegida. El contenido llega íntegro en los tres motores, también con el enlace partido en líneas y en páginas. Solo cambia el espaciado: un espacio entre `)` de `](url)` y la puntuación siguiente (`) ,` `) .`), y en `pdftotext -raw` otro tras `[` |
| `b` `Tz 1` (texto comprimido) | Descartada: poppler y MuPDF pierden letras de la URL (LuaTeX no sabe que el avance cambió) |
| `c` fuente diminuta (0,3 / 1 / 3 pt) | Descartada: poppler (modo por defecto) pierde o reordena las piezas |

Los espacios sobrantes junto a la puntuación vienen de que la pieza invisible se solapa con el texto que le sigue;
no se han podido evitar sin romper otra cosa. Queda por comprobar a mano en los visores y con veraPDF.
