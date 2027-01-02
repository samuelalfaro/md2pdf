# Tablas

[← md2pdf](../README.md)

## En v5 (LuaLaTeX)

Las tablas rectangulares de celdas de texto se miden con las fuentes activas, se
centran y ocupan entre el 48 % y el 94 % del ancho disponible por defecto. El
texto largo se envuelve sin reducir su tamaño. Se mantiene la composición TeX,
los enlaces y `ActualText` (incluido `MD_LINK_COPY=1`). Las cabeceras usan el
rol H1 y sus fallbacks; las celdas, el cuerpo. Las tablas largas conservan
`longtable`, repiten la cabecera y conservan la alternancia de las filas en
cada fragmento de página.

| Variable | Predeterminado |
|---|---|
| `MD_TABLE_EDITORIAL` | `1` (0 recupera el estilo anterior) |
| `MD_TABLE_MIN_FRACTION` / `MD_TABLE_MAX_FRACTION` | `0.48` / `0.94` |
| `MD_TABLE_MIN_COLUMN` / `MD_TABLE_PADDING_X` | `35pt` / `8pt` |
| `MD_TABLE_BODY_SIZE` / `MD_TABLE_HEADER_SIZE` / `MD_TABLE_LINE_HEIGHT` | `9.5pt` / `10.5pt` / `12.8pt` |
| `MD_TABLE_ROW_STRETCH` | `1.35` |
| `MD_TABLE_RADIUS` / `MD_TABLE_BORDER_WIDTH` / `MD_TABLE_RULE_WIDTH` | `4pt` / `0.45pt` / `0.35pt` |
| `MD_TABLE_BORDER_COLOR` / `MD_TABLE_RULE_COLOR` | `0.27` / `0.27` |
| `MD_TABLE_HEADER_FILL` / `MD_TABLE_ODD_FILL` / `MD_TABLE_EVEN_FILL` | `none` / `none` / `0.965` |

Los colores son gris o `r g b` en 0–1. Para los rellenos, `none`, `1` y
`1 1 1` significan ausencia de pintura. El contorno de cada fragmento se
dibuja vectorialmente; no hay cuadrícula entre filas ni transparencia.

Las tablas complejas con celdas fusionadas, bloques de varias partes o pies de
tabla conservan el escritor anterior de Pandoc para no perder sus estructuras.
Una leyenda simple sí se admite en la composición editorial.

```bash
./md2pdf_v5.sh tests/Tablas.md
MD_LINK_COPY=1 MD_TABLE_MAX_FRACTION=0.65 ./md2pdf_v5.sh tests/enlaces_stress.md
bash test_tools/table-editorial.sh
```

## En v3 (Chromium)

El CSS aplica el estilo de libro de cuentas: anchos naturales entre 48 % y 94 %,
cabecera Abyssinica SIL, cuerpo Fira Sans, esquinas redondeadas, un filete bajo
la cabecera y una cebra discreta. Chromium conserva su propia composición y
fragmentación de tablas; no se fuerza una réplica de v5. Las alineaciones de
Pandoc y los enlaces HTML siguen siendo nativos.

Se pueden ajustar las variables `--table-*` de `md2pdf-chromium.css`, o
sobrescribir los parámetros compartidos `MD_TABLE_{MIN,MAX}_FRACTION`,
`MD_TABLE_{BODY,HEADER}_SIZE`, `MD_TABLE_LINE_HEIGHT`, `MD_TABLE_PADDING_X`,
`MD_TABLE_RADIUS`, `MD_TABLE_{BORDER,RULE}_{WIDTH,COLOR}` y
`MD_TABLE_{HEADER,ODD,EVEN}_FILL`. Los colores son gris o RGB en 0–1;
`none` y blanco en un relleno significan transparente.

```bash
MD_CHROMIUM_CSS_SOURCE="$PWD/md2pdf-chromium.css" ./md2pdf_v3.sh tests/Tablas.md
bash test_tools/table-chromium.sh
```
