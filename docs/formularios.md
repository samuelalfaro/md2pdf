# Formularios (v5)

[← md2pdf](../README.md)

`[[____]]` en el Markdown se convierte en un campo de texto que se puede rellenar en el visor de PDF:

```markdown
Nombre: [[______________________________]]

DNI: [[_________]] Turno (M o T): [[_]]
```

- **Tamaño**: el número de guiones bajos es el máximo de caracteres y marca el ancho (`n` caracteres + 1em).
  Un campo largo baja entero a la línea siguiente y nunca pasa del ancho de la línea o de la celda.
- **Aspecto**: una caja tenue con solo el borde inferior (`MD_FIELD_FILL_GRAY`, `MD_FIELD_BORDER_GRAY`,
  `MD_FIELD_BORDER_WIDTH`).
- **Fuente**: Ubuntu Mono Regular (`MD_FIELD_FONT_FILE`), incrustada completa y solo si hay campos. Admite el
  alfabeto latino occidental, no griego ni cirílico. Cada visor decide cómo escribe: los basados en PDFium (Chrome, Edge)
  la usan; MuPDF la cambia por Helvetica.
- **Dónde**: párrafos, listas, citas, tablas y notas. El código, los títulos y los enlaces se dejan como están;
  para escribir `[[_]]` literal, ponlo como código.
- **PDF/A**: el formulario vacío se genera sin acciones ni `NeedAppearances` y con apariencia en cada campo. Al rellenarlo,
  el visor reescribe el fichero y la conformidad de esa copia no se garantiza.
- **Otros formatos**: v3 y EPUB muestran `[[____]]` tal cual. GitHub también, pero con dos campos en un mismo párrafo
  interpreta los guiones como negrita.

Ejemplo: [tests/Formulario.md](../tests/Formulario.md).
