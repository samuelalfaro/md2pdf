# PDF/A y validación

[← md2pdf](../README.md)

```bash
PDF_A_STANDARD=a-1b ./md2pdf_v5.sh fichero.md
```

| `PDF_A_STANDARD` | PDF | Notas |
|---|---|---|
| `a-2u` (por defecto) | 1.7 | se omite el `/CIDSet` que escribe LuaTeX, que veraPDF rechaza |
| `a-1b` | 1.4 | conserva el `/CIDSet` (en PDF/A-1 es obligatorio); ver abajo los emoji |
| `a-3u` | 1.7 | el único que admite adjuntos; solo se usa con `MD_ATTACH_SOURCE` (experimental) |

Validados con veraPDF 1.30.4 (perfiles 1b y 2u): sin fallos en `tests/UTF-8-demo.md` (con y sin código como formas)
y en `tests/enlaces_stress.md` (1b).

**Validación final opcional.** Si ya tienes el ejecutable de veraPDF (CLI)
instalado, puedes incorporarlo al último paso de v5:

```bash
MD_VERAPDF=1 ./md2pdf_v5.sh tests/Herramientas.md
MD_VERAPDF=1 PDF_A_STANDARD=a-1b ./md2pdf_v5.sh fichero.md
MD_VERAPDF=1 VERAPDF=/ruta/a/verapdf ./md2pdf_v5.sh fichero.md
```

Se valida con el perfil explícito derivado de `PDF_A_STANDARD` (nunca autodetectado).
El informe XML completo se incorpora a `pipeline.log` y a `verapdf.xml`
en el directorio temporal; `DEBUG=1` (por defecto) los conserva.
La validación se hace sobre el PDF de los temporales, antes de publicarlo.
Si no es conforme, el paso falla, muestra las reglas incumplidas (cláusula y
número de comprobaciones fallidas), no publica nada y deja el PDF y el informe
en el directorio temporal, que en ese caso se conserva aunque `DEBUG=0`.
Los errores de ejecución del validador también se propagan. Con `MD_VERAPDF=0` o `PDF_A_MODE=0`
no se ejecuta veraPDF. No se instala Java ni se cambia Docker en esta fase.
Si ya se dispone de la imagen local `verapdf/cli:latest`, en Linux puede
probarse sin instalar la CLI nativa usando el lanzador de prueba:

```bash
MD_VERAPDF=1 VERAPDF="$PWD/test_tools/verapdf-docker.sh" ./md2pdf_v5.sh fichero.md
```

El lanzador no descarga imágenes, no usa red y monta solo el PDF en modo
lectura. Referencia: [CLI de veraPDF](https://docs.verapdf.org/cli/validation/).

**Emoji en color y PDF/A-1.** Los PDF de OpenMoji traen un grupo de transparencia en la página, y PDF/A-1 lo
prohíbe. Con `a-1*`, el script lo neutraliza al copiar cada asset, lo que exige `qpdf`. Es un parche (deuda
técnica): la solución buena es regenerar la carpeta de emojis sin el grupo
(script `openmoji-sin-grupo.sh`, en la rama `tools_emojis`) y quitar el parche.
