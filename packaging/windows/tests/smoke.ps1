# Ejecutar solo en una máquina Windows de pruebas (instala/desinstala).
# No se compila un PDF: se verifica el instalador, la capa de Windows y
# los argumentos del motor con sustitutos, no los motores reales.
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$root = Join-Path $env:RUNNER_TEMP 'md2pdf prueba á'
$install = Join-Path $root 'Programa con espacios'
$fonts = Join-Path $root 'Fuentes con espacios'
$tools = Join-Path $root 'Herramientas con espacios'
$bash = 'C:\Program Files\Git\bin\bash.exe'
$installer = Join-Path $PSScriptRoot '..\out\md2pdf-windows-setup.exe'
$data = Join-Path $env:LOCALAPPDATA 'md2pdf'
if (!(Test-Path $bash)) { throw "Git Bash ausente: $bash" }
if (Test-Path $data) { throw 'Usar una máquina sin datos previos md2pdf' }
New-Item -ItemType Directory -Force $root,$fonts,$tools | Out-Null
# Probar el diagnóstico con fuentes y herramientas de prueba, sin descargar
# ninguna dependencia de los motores.
$css = Get-Content -Raw (Join-Path $PSScriptRoot '..\..\..\md2pdf-chromium.css')
[regex]::Matches($css,'url\("fonts/([^"]+)"\)') | ForEach-Object {
  $f = $_.Groups[1].Value
  if ($f -ne 'OpenMoji-color-glyf_colr_0.ttf') {
    New-Item -ItemType File -Force (Join-Path $fonts $f) | Out-Null
  }
}
foreach ($name in @('pandoc.exe','lualatex.exe','chrome.exe')) {
  Copy-Item "$env:SystemRoot\System32\where.exe" (Join-Path $tools $name)
}
$userPath = [Environment]::GetEnvironmentVariable('PATH','User')
$machinePath = [Environment]::GetEnvironmentVariable('PATH','Machine')
$args = @('/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART','/SP-', '/TASKS=sendto',
  "/DIR=`"$install`"","/BASH=`"$bash`"","/PANDOC=`"$tools\pandoc.exe`"",
  "/LUALATEX=`"$tools\lualatex.exe`"","/CHROMIUM=`"$tools\chrome.exe`"","/FONTS=`"$fonts`"",
  "/LOG=`"$root\setup.log`"")
$p = Start-Process -FilePath $installer -ArgumentList $args -Wait -PassThru
if ($p.ExitCode -ne 0) { Get-Content "$root\setup.log"; throw "Setup: $($p.ExitCode)" }
$bin = Join-Path $install 'bin'
foreach ($name in @('md2pdf_v3.sh','md2pdf_v5.sh','md2pdf_v3.cmd','md2pdf_v5.cmd','md2pdf-doctor.cmd','md2pdf-chromium.css','lua\filter.lua')) {
  if (!(Test-Path (Join-Path $bin $name))) { throw "Falta $name" }
}
$cfg = Join-Path $data 'config\tools.conf'
$sendto = [Environment]::GetFolderPath('SendTo')
foreach ($name in @('md2pdf v3 (Chromium).lnk','md2pdf v5 (LuaLaTeX).lnk')) {
  if (!(Test-Path (Join-Path $sendto $name))) { throw "Falta acceso de Enviar a: $name" }
}
if (!(Test-Path $cfg)) { throw 'Falta tools.conf' }
$conf = Get-Content $cfg -Encoding utf8
if ($conf -notcontains "FONTS=$fonts") { throw "Ruta de fuentes no conservada: $conf" }
$doctor = & "$bin\md2pdf-doctor.cmd"
$doctor | Write-Host
if ($LASTEXITCODE -ne 0 -or !($doctor -match 'v3: recursos localizados') -or !($doctor -match 'v5: recursos localizados')) { throw 'Diagnóstico fallido' }

# En la instalación de prueba solamente, sustituir el punto de entrada para
# comprobar transporte de argumentos, rutas nativas y código de salida.
foreach ($engine in @('v3','v5')) {
  $stub = @'
#!/usr/bin/env bash
printf '%s\n' "$1" "$2" "$MD_USER_FONTS_PATH" "$MD2PDF_LUA_DIR" "$MD_TMP_ROOT" "$MD_COLOR_EMOJI"
for tool in pandoc lualatex; do
  p="$(command -v "$tool")"
  [[ "$p" == *.exe ]] || p="$p.exe"
  cygpath -m "$p"
done
exit 17
'@
  [IO.File]::WriteAllText("$bin\md2pdf_$engine.sh",($stub -replace "`r`n","`n") + "`n",[Text.UTF8Encoding]::new($false))
  $inputFile = Join-Path $root 'Apuntes de Álgebra.md'
  $outputFile = Join-Path $root 'Salida ñ.pdf'
  $output = & "$bin\md2pdf_$engine.cmd" $inputFile $outputFile
  $output | Write-Host
  if ($LASTEXITCODE -ne 17) { throw "Estado incorrecto $engine" }
  foreach ($value in @($inputFile,$outputFile,$fonts,"$bin\lua","$tools\pandoc.exe","$tools\lualatex.exe")) {
    if ($output -notcontains ($value.Replace('\','/'))) { throw "Argumento perdido: $value" }
  }
}
$p = Start-Process -FilePath "$install\unins000.exe" -ArgumentList '/VERYSILENT','/SUPPRESSMSGBOXES','/NORESTART' -Wait -PassThru
if ($p.ExitCode -ne 0) { throw 'Falló desinstalación' }
if (Test-Path "$bin\launch.sh") { throw 'No se ha retirado el programa' }
if (!(Test-Path $cfg) -or !(Test-Path $fonts)) { throw 'Datos del usuario eliminados' }
if ($userPath -ne [Environment]::GetEnvironmentVariable('PATH','User') -or
    $machinePath -ne [Environment]::GetEnvironmentVariable('PATH','Machine')) { throw 'PATH global modificado' }
Write-Host 'OK: instalación, diagnóstico, argumentos Unicode y espacios, código de salida y desinstalación.'

# La prueba del lanzador devuelve intencionadamente 17. No heredar ese estado
# al wrapper de PowerShell de GitHub Actions si todas las aserciones pasaron.
exit 0
