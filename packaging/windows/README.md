# Instalador experimental de md2pdf para Windows 10/11

**No utiliza WSL ni Docker.** Pensado para quien ya dispone de Git Bash
(completo, con Perl y cygpath), Pandoc y MiKTeX con LuaLaTeX o Chromium.
Instala por usuario los scripts v3/v5 actuales y sus módulos/estilos, sin
alterar los motores, sin cambiar PATH de Windows y sin descargar programas.
Todavía no es una distribución de los futuros scripts autocontenidos.

## Construcción

Desde una copia del repositorio en Windows, con Inno Setup 6 (Unicode):

```powershell
ISCC.exe packaging\windows\md2pdf.iss
```

Resultado: `packaging/windows/out/md2pdf-windows-setup.exe`.
Si ISCC no está en PATH, usa su ruta completa. La versión de prueba sin
recursos empaquetados permite seleccionar una carpeta de fuentes existente
o copiar las fuentes del proyecto a `%LOCALAPPDATA%\md2pdf\fonts`.

Para una distribución con recursos, preparar previamente un directorio con
`fonts/*.ttf`, opcionalmente `openmoji-pdf-rgb/*.pdf`, y
`licenses/` con las licencias y atribuciones de los **archivos exactos**,
de la misma versión de OpenMoji. No se buscan ni descargan fuentes al compilar:

```powershell
ISCC.exe /DResourcesDir=C:\md2pdf-resources packaging\windows\md2pdf.iss
```

El instalador coloca esos recursos en la carpeta privada de md2pdf, sin
registrar fuentes globales y sin sobreescribir ficheros del usuario.
Las licencias de terceros no se sustituyen por la WTFPL.

## Instalación y uso

1. Ejecuta el instalador. Selecciona la instalación existente de Git Bash
   (no el `bash.exe` de WSL), Pandoc, LuaLaTeX y/o Chromium.
2. Elige la carpeta de TTF y, si ya la tienes, de PDF OpenMoji. Si no hay
   assets para color en v5 se utiliza negro de forma explícita. Si QPDF no
   está disponible, v3 ejecuta sin postprocesado e indica que está desactivado.
3. En el menú Inicio, selecciona **Diagnóstico md2pdf**: informa de herramientas,
   fuentes y modos disponibles. El hecho de localizar LuaLaTeX no asegura que
   MiKTeX tenga instalados todos los paquetes requeridos por el documento:
   hay que comprobar una compilación completa.
4. Si marcaste los accesos de **Enviar a**, pulsa con el botón derecho sobre
   un fichero Markdown y elige md2pdf v3 o v5. El PDF se escribe junto al
   Markdown; la ventana conserva el resultado hasta pulsar Intro.
   Usa solo un documento por invocación.
5. También puedes abrir CMD o PowerShell y ejecutar el lanzador por ruta
   (ejemplo de PowerShell, con el directorio por defecto):

```powershell
& "$env:LOCALAPPDATA\Programs\md2pdf\bin\md2pdf_v5.cmd" "C:\documentos\Apuntes.md" "C:\documentos\Apuntes.pdf"
& "$env:LOCALAPPDATA\Programs\md2pdf\bin\md2pdf_v3.cmd" "C:\documentos\Apuntes.md"
& "$env:LOCALAPPDATA\Programs\md2pdf\bin\md2pdf-doctor.cmd"
```

Desde Git Bash también se puede invocar `bin/launch.sh v5 entrada.md`.
Los lanzadores usan un PATH privado y `cygpath` para enviar rutas mixtas
`C:/...` a las herramientas nativas; no se añade nada al PATH global. Las
variables de entorno existentes de los motores (por ejemplo `MD_COLOR_EMOJI`,
`MD_QPDF`, `MD_USER_FONTS_PATH`, `MD_TMP_ROOT`) conservan sus overrides.

## Datos del usuario

- Programa: `%LOCALAPPDATA%\Programs\md2pdf` (o la ruta elegida).
- Configuración: `%LOCALAPPDATA%\md2pdf\config\tools.conf`, líneas literales
  `CLAVE=ruta` (sin comillas ni sintaxis de shell), y `bash-path.txt`.
  La opción Configurar md2pdf del menú Inicio abre tools.conf en el Bloc de notas.
- Fuentes y emojis: carpetas privadas por defecto o las carpetas seleccionadas.
- Temporales: `%TEMP%\md2pdf` por defecto. Se conserva DEBUG=1 del proyecto.

Al reinstalar se proponen las rutas previamente seleccionadas. Al desinstalar,
se elimina el programa y sus accesos, pero no la configuración, fuentes,
emojis, documentos ni herramientas preexistentes. Si deseas limpiar los
datos privados de md2pdf, puedes eliminarlos tú después.

No hace falta Java para v3/v5 hasta que se active veraPDF o se incorpore v4.
QPDF es necesario en v5 para PDF/A-1 con OpenMoji en color, como describe el
README principal. Java por sí solo no sustituye al ejecutable veraPDF.

## Alcance del prototipo

El instalador empaqueta los motores actuales tal cual, aislando el código de
distribución en esta carpeta. No instala MiKTeX ni modifica la política de
instalación bajo demanda de paquetes; no usa WSL ni configura Docker.
Los PDF/A deben seguir verificándose con veraPDF. No se considera probada
la generación completa bajo Windows solo por verificar instalación y lanzador.
