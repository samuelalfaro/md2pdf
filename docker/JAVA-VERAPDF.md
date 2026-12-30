# Evaluación: Java + veraPDF en la imagen Docker

## Contexto

Se está considerando añadir un backend **v4 con iText Core 9 (Java)**. Si se añade Java a la imagen,
surge la pregunta de si también incluir **veraPDF CLI** para validación PDF/A como paso final del pipeline.

## Hallazgos

### Java en Debian trixie

- `default-jre-headless` está disponible en Debian trixie
- Paquete: `openjdk-21-jre-headless` (OpenJDK 21)
- Tamaño estimado: ~200-300 MB instalado (headless, sin GUI)
- Compatible con iText Core 9 y veraPDF CLI (ambos son aplicaciones Java)

### veraPDF CLI

- Aplicación Java ejecutable vía `java -jar`
- Se distribuye como ZIP desde GitHub releases (`veraPDF/veraPDF-cli`)
- Soporta validación PDF/A-1b, 2u, 3u, etc.
- Output en XML o texto legible
- Tamaño del ZIP: ~50-100 MB (estimado)

### Integración propuesta

```
md2pdf v4 (iText) → genera PDF
       ↓
md2pdf-validate (veraPDF) → valida PDF/A
       ↓
Reporte de conformidad
```

Posiblesentrypoints:
- `md2pdf-validate entrada.pdf` — valida un PDF existente
- `MD2PDF_BACKEND=v4 md2pdf doc.md` — genera con iText
- Pipeline automático: v4 + validación en un solo comando

### Impacto en la imagen

| Componente | Tamaño aproximado |
|------------|-------------------|
| Chromium + deps | ~500 MB |
| TeX Live | ~1 GB |
| Java JRE headless | ~250 MB |
| veraPDF CLI | ~80 MB |
| **Total estimado** | **~1.8 GB** |

### Ventajas

- Pipeline completo en una sola imagen
- Validación PDF/A integrada
- Java compartible entre v4 (iText) y veraPDF

### Desventajas

- Imagen más grande (~+330 MB)
- Complejidad adicional
- Java solo necesario si se usa v4 o veraPDF

## Recomendación

Si se implementa v4 con iText, **sí tiene sentido incluir Java + veraPDF** en la misma imagen:
- Java ya sería necesario para v4
- veraPDF aprovecha la misma runtime Java
- El pipeline generate + validate queda completo

Si v4 no se implementa, **no recommendation** añadir Java solo para veraPDF (demasiado overhead).

## Próximos pasos (si se decide implementar)

1. Añadir `openjdk-21-jre-headless` al Dockerfile
2. Descargar veraPDF CLI en el stage builder
3. Crear wrapper `md2pdf-validate`
4. Documentar el pipeline v4 + validación
