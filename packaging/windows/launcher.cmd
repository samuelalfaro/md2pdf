@echo off
setlocal DisableDelayedExpansion
set "ENGINE=doctor"
if /i "%~n0"=="md2pdf_v3" set "ENGINE=v3"
if /i "%~n0"=="md2pdf_v5" set "ENGINE=v5"
set "DATA=%LOCALAPPDATA%\md2pdf"
if defined MD2PDF_DATA_DIR set "DATA=%MD2PDF_DATA_DIR%"
rem Leer literalmente la ruta seleccionada en el instalador (UTF-8).
for /f "tokens=2 delims=:" %%C in ('chcp') do set "OLDCP=%%C"
chcp 65001 >nul
set "BASH_EXE="
if defined MD2PDF_BASH set "BASH_EXE=%MD2PDF_BASH%"
if not defined BASH_EXE if exist "%DATA%\config\bash-path.txt" set /p "BASH_EXE="<"%DATA%\config\bash-path.txt"
if not defined BASH_EXE set "BASH_EXE=%ProgramFiles%\Git\bin\bash.exe"
if not exist "%BASH_EXE%" (
  echo No encuentro Git Bash. Revisa bash-path.txt en la carpeta config.
  if defined OLDCP chcp %OLDCP% >nul
  exit /b 2
)
"%BASH_EXE%" --noprofile --norc "%~dp0launch.sh" "%ENGINE%" %*
set "RC=%ERRORLEVEL%"
if defined OLDCP chcp %OLDCP% >nul
exit /b %RC%
