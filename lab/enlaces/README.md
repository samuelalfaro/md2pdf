# Banco de copia de enlaces

Objetivo: que al seleccionar y copiar un enlace del PDF se pegue `[texto](url)`, y que lo seleccionable y visible sea solo el texto.
Solo enlaces `[texto](url)` externos; no los autoenlaces (URL o correo con texto igual al destino) ni los internos.
El título (`"título"`) no se copia, y el formato interno (negrita, código) se pega como texto plano.

## Mecanismo

`/ActualText` en dos palabras del enlace, cada una dentro de una caja indivisible (así un `BDC…EMC` no puede cruzar
una línea ni una página):

| Palabra | Se pega |
|---|---|
| primera | `[palabra` |
| última | `palabra](url)` |
| única | `[palabra](url)` |
| intermedias | sin cambios |

Los visores que ignoran `/ActualText` (Firefox, Ghostscript) pegan solo el título: se pierde el destino, pero no sobra nada.

Compilar y medir: `luatex enlaces.tex` (`FXLAB_TTF` / `FXLAB_BOLD` = otras fuentes TTF) y
`python3 puntua.py enl_w.pdf` (poppler, MuPDF y PDFium frente a `esperado.txt`; necesita pymupdf y pypdfium2).
`cuerpo.tex` contiene: enlace simple, enlace de una palabra, partido en varias líneas, entre paréntesis y comas,
con negrita dentro, autoenlace y correo sin envoltorio, y enlaces que cruzan de página (`enl_pagina.pdf`, con `\vsize=47mm`).

## Resultados (sandbox; no hay Firefox, Chrome, xreader ni pdf.js)

- poppler (normal y `-raw`) y PDFium: texto exacto, también con enlaces partidos entre líneas y páginas.
- MuPDF: aplica el `/ActualText` pero recorta el reemplazo cuando coincide con el texto original en los bordes
  (pierde el `[` de la primera palabra y un `)` pegado al final del enlace). Con un espacio final se arregla lo primero
  pero se duplica el espacio en los demás visores; se deja sin parche.

## Pegado medido por Samuel (`enl_w.pdf`, fuentes reales)

Chromium, xreader, `pdftotext` y `mutool` (versión reciente) pegan `[texto](url)` como se espera, incluidos los enlaces
partidos entre líneas y entre páginas. Ghostscript ignora `/ActualText` y pega solo el texto. El MuPDF del sandbox
(más antiguo) recortaba el reemplazo; el reciente no.

## Descartado

Primer intento: texto invisible (`3 Tr`) con `[` y `](url)` en cajas de ancho 0. Copiaba bien, pero:
`\overfullrule` dibujaba un recuadro negro al final de cada pieza, y la selección resaltaba texto fuera de la mancha
(las piezas invisibles se desbordan por la derecha). Variantes con `Tz` y con fuente diminuta fallaban en poppler o MuPDF.

## Efectos de fxlib y poppler (`efectos.tex`)

`EFX_WRAP=0` es la referencia (sin caja), `1` usa `linkcopy.wrap`, `2` solo la caja; `EFX_SHAPE=1` dibuja el código en línea
como formas (como con `MD_CODE_COPY=1`). Lo que hubo que resolver, por orden:

- La caja de la palabra no debe ser una caja nueva: BDC y EMC van **dentro** de la caja original, que conserva sus
  atributos (subrayado y halo continuos). Una caja nueva los cortaba.
- fxlib no miraba dentro de cajas atómicas y perdía la caja del código en línea; ahora `visit` las recorre y salta los
  segmentos con su mismo efecto (`skip`).
- poppler (xreader, `pdftotext`) descarta el `/ActualText` si el tramo contiene el **trazo del borde** del código en línea
  o termina en grafismos. Los trazos de fxlib van ahora después del EMC, y un glifo invisible (portador, atributo `FxSkip`
  para que ningún efecto lo dibuje) cierra el tramo: sin glifo de texto no hay reemplazo, y con el código como formas
  (`MD_CODE_COPY=1`) la palabra no tiene ninguno.
- El corte de línea del banco difiere entre referencia y caja: es del propio banco, no se ha investigado.
