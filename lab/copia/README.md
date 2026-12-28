# Banco de copia de bloques de código

Objetivo: que `Ctrl+A`, `Ctrl+C`, `Ctrl+V` recupere el texto íntegro de un bloque de código (sangrías, tabuladores,
líneas en blanco) cuando lo visible es solo forma (`fx` shape) y el texto va en una capa invisible (`3 Tr`).

`matriz.pdf` contiene tres variantes del mismo bloque (`Copia-esperado.txt`):

| Variante | Capa invisible |
|---|---|
| V1 | un glifo real por carácter (espacio y tabulador incluidos; el tabulador usa el glifo NBSP con ToUnicode U+0009) |
| V2 | V1 + `/ActualText` por línea (la línea previa a una en blanco lleva un `\n` final) |
| V3 | V1 + `/ActualText` del bloque entero |

Compilar: `OCR_TAB=1 OCR_SRC=Copia-esperado.txt luatex matriz.tex` (con `FXLAB_TTF=` otra fuente TTF monoespaciada).
`puntua.py matriz.pdf Copia-esperado.txt` extrae con poppler, MuPDF y PDFium y compara (necesita pymupdf y pypdfium2).

## Resultados medidos en el sandbox (no hay pdf.js)

- Sin ActualText (V1): PDFium conserva tabuladores pero colapsa espacios repetidos; MuPDF conserva espacios pero
  cada tabulador pasa a un espacio; poppler colapsa todo. Ninguno conserva las líneas en blanco.
- ActualText por línea (V2): poppler (`-raw`) exacto, con la línea en blanco; MuPDF exacto salvo la línea en blanco;
  PDFium colapsa espacios y convierte el tabulador en espacio.
- ActualText del bloque (V3): poppler exacto; MuPDF lo trocea; PDFium junta todas las líneas en una.
- Un glifo no basta para dos caracteres: dos entradas con el mismo índice de glifo y distinto ToUnicode se pisan.
- Una línea en blanco sin glifos no deja rastro; con un espacio, los visores la descartan igualmente.

## Ancla visible (V3-V8)

El ancla es un glifo real y discreto (gris, `OCR_ANCHOR`, por defecto `|`) dentro de la caja de cada linea,
con `/ActualText` de la linea; el codigo y los numeros de linea son forma. Todas las lineas tienen ancla, tambien las vacias.

| Blanco | poppler | MuPDF | PDFium |
|---|---|---|---|
| V3 ActualText vacio | pierde la linea | pierde la linea | pierde la linea |
| V4 `\n` solo en el blanco | pierde la linea | exacto | pierde la linea |
| V7 `\n` solo en la linea previa | exacto | pierde la linea | pierde la linea |
| V8 `\n` en la previa y en el blanco | exacto | exacto | conserva lineas, colapsa espacios, pierde el blanco |
| V6 = V8 con numeros como forma | exacto | exacto | igual que V8 |
