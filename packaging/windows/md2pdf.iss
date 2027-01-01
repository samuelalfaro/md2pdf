; Prototipo de distribución nativa, Inno Setup 6 (Unicode).
; Compilar desde Windows: ISCC.exe packaging\windows\md2pdf.iss
; Opcional: /DResourcesDir=C:\ruta\recursos (fonts/, openmoji-pdf-rgb/, licenses/).
[Setup]
AppId={{46DDAA31-6E9C-42B7-BFA0-C1DD1B900452}
AppName=md2pdf
AppVersion=0.1.0-prototype
AppPublisher=md2pdf contributors
AppPublisherURL=https://github.com/samuelalfaro/md2pdf
DefaultDirName={localappdata}\Programs\md2pdf
DefaultGroupName=md2pdf
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir=out
OutputBaseFilename=md2pdf-windows-setup
Compression=lzma2
SolidCompression=yes
UninstallDisplayName=md2pdf (experimental)
WizardStyle=modern
MinVersion=10.0

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "sendto"; Description: "Añadir md2pdf v3/v5 al menú Enviar a"

[Dirs]
Name: "{localappdata}\md2pdf\config"; Flags: uninsneveruninstall
Name: "{localappdata}\md2pdf\fonts"; Flags: uninsneveruninstall
Name: "{localappdata}\md2pdf\openmoji-pdf-rgb"; Flags: uninsneveruninstall

[Files]
Source: "..\..\md2pdf_v3.sh"; DestDir: "{app}\bin"; Flags: ignoreversion
Source: "..\..\md2pdf_v5.sh"; DestDir: "{app}\bin"; Flags: ignoreversion
Source: "..\..\md2pdf-chromium.css"; DestDir: "{app}\bin"; Flags: ignoreversion
Source: "..\..\md2pdf-monochrome.theme"; DestDir: "{app}\bin"; Flags: ignoreversion
Source: "..\..\lua\*.lua"; DestDir: "{app}\bin\lua"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "launch.sh"; DestDir: "{app}\bin"; Flags: ignoreversion
Source: "launcher.cmd"; DestDir: "{app}\bin"; DestName: "md2pdf_v3.cmd"; Flags: ignoreversion
Source: "launcher.cmd"; DestDir: "{app}\bin"; DestName: "md2pdf_v5.cmd"; Flags: ignoreversion
Source: "launcher.cmd"; DestDir: "{app}\bin"; DestName: "md2pdf-doctor.cmd"; Flags: ignoreversion
Source: "..\..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\NOTICE.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "README.md"; DestDir: "{app}"; DestName: "README-windows.md"; Flags: ignoreversion
#ifdef ResourcesDir
; Solo recursos preparados localmente, con sus respectivas licencias.
; No los actualiza ni instala en el registro global de fuentes.
Source: "{#ResourcesDir}\fonts\*.ttf"; DestDir: "{localappdata}\md2pdf\fonts"; Flags: ignoreversion onlyifdoesntexist uninsneveruninstall
Source: "{#ResourcesDir}\openmoji-pdf-rgb\*.pdf"; DestDir: "{localappdata}\md2pdf\openmoji-pdf-rgb"; Flags: ignoreversion onlyifdoesntexist uninsneveruninstall skipifsourcedoesntexist
Source: "{#ResourcesDir}\licenses\*"; DestDir: "{app}\licenses"; Flags: ignoreversion recursesubdirs createallsubdirs
#endif

[Icons]
Name: "{group}\Diagnóstico md2pdf"; Filename: "{code:SelectedBash}"; Parameters: "--noprofile --norc ""{app}\bin\launch.sh"" doctor --pause"; WorkingDir: "{userdocs}"
Name: "{group}\Configurar md2pdf"; Filename: "{sys}\notepad.exe"; Parameters: """{localappdata}\md2pdf\config\tools.conf"""; WorkingDir: "{localappdata}\md2pdf\config"
Name: "{group}\Desinstalar md2pdf"; Filename: "{uninstallexe}"
Name: "{usersendto}\md2pdf v3 (Chromium)"; Filename: "{code:SelectedBash}"; Parameters: "--noprofile --norc ""{app}\bin\launch.sh"" v3 --pause"; Tasks: sendto
Name: "{usersendto}\md2pdf v5 (LuaLaTeX)"; Filename: "{code:SelectedBash}"; Parameters: "--noprofile --norc ""{app}\bin\launch.sh"" v5 --pause"; Tasks: sendto

[Code]
var
  RequiredPage, OptionalPage: TInputFileWizardPage;
  ResourcesPage: TInputDirWizardPage;

function DataRoot: String;
begin
  Result := ExpandConstant('{localappdata}\md2pdf');
end;

function ProgramFilesNative: String;
begin
  Result := GetEnv('ProgramW6432');
  if Result = '' then Result := GetEnv('ProgramFiles');
end;

function FindExe(const Name, Candidate1, Candidate2: String): String;
begin
  Result := '';
  if FileExists(Candidate1) then Result := Candidate1
  else if FileExists(Candidate2) then Result := Candidate2
  else Result := FileSearch(Name, GetEnv('PATH'));
end;

function ExistingSetting(const Key, Fallback: String): String;
var
  Lines: TArrayOfString;
  I: Integer;
begin
  Result := Fallback;
  if LoadStringsFromFile(DataRoot + '\config\tools.conf', Lines) then
    for I := 0 to GetArrayLength(Lines) - 1 do
      if Pos(Key + '=', Lines[I]) = 1 then begin
        Result := Copy(Lines[I], Length(Key) + 2, Length(Lines[I]));
        Exit;
      end;
end;

function ExistingBash: String;
var
  Lines: TArrayOfString;
begin
  Result := ProgramFilesNative + '\Git\bin\bash.exe';
  if not FileExists(Result) then
    Result := ExpandConstant('{localappdata}\Programs\Git\bin\bash.exe');
  if LoadStringsFromFile(DataRoot + '\config\bash-path.txt', Lines) then
    if GetArrayLength(Lines) > 0 then Result := Lines[0];
  if not FileExists(Result) then Result := '';
end;

function CommandPath(const Key, DefaultValue: String): String;
begin
  Result := ExpandConstant('{param:' + Key + '|}');
  if Result = '' then Result := DefaultValue;
end;

procedure InitializeWizard;
var
  FontsDefault: String;
begin
  RequiredPage := CreateInputFilePage(wpSelectDir, 'Herramientas instaladas',
    'Selecciona los ejecutables existentes', 'No se descargará ni instalará ningún motor.');
  RequiredPage.Add('Git Bash (bash.exe, no WSL):', 'Ejecutable (*.exe)|*.exe', '.exe');
  RequiredPage.Add('Pandoc (pandoc.exe):', 'Ejecutable (*.exe)|*.exe', '.exe');
  RequiredPage.Add('MiKTeX / TeX Live (lualatex.exe, para v5):', 'Ejecutable (*.exe)|*.exe', '.exe');
  RequiredPage.Values[0] := CommandPath('BASH', ExistingBash);
  RequiredPage.Values[1] := CommandPath('PANDOC', ExistingSetting('PANDOC',
    FindExe('pandoc.exe', ExpandConstant('{localappdata}\Pandoc\pandoc.exe'),
    ProgramFilesNative + '\Pandoc\pandoc.exe')));
  RequiredPage.Values[2] := CommandPath('LUALATEX', ExistingSetting('LUALATEX',
    FindExe('lualatex.exe', ExpandConstant('{localappdata}\Programs\MiKTeX\miktex\bin\x64\lualatex.exe'),
    ProgramFilesNative + '\MiKTeX\miktex\bin\x64\lualatex.exe')));

  OptionalPage := CreateInputFilePage(RequiredPage.ID, 'Motor HTML y herramientas opcionales',
    'Selecciona solo las que tengas instaladas', 'Puedes dejar los campos vacíos y configurarlos más adelante.');
  OptionalPage.Add('Chromium (chrome.exe o chromium.exe, para v3):', 'Ejecutable (*.exe)|*.exe', '.exe');
  OptionalPage.Add('QPDF (opcional):', 'Ejecutable (*.exe)|*.exe', '.exe');
  OptionalPage.Add('veraPDF (opcional, cuando se integre):', 'Ejecutable o lanzador (*.exe;*.bat;*.cmd)|*.exe;*.bat;*.cmd', '');
  OptionalPage.Values[0] := CommandPath('CHROMIUM', ExistingSetting('CHROMIUM',
    FindExe('chromium.exe', ExpandConstant('{localappdata}\Chromium\Application\chrome.exe'),
    ProgramFilesNative + '\Chromium\Application\chrome.exe')));
  OptionalPage.Values[1] := ExistingSetting('QPDF', FileSearch('qpdf.exe', GetEnv('PATH')));
  OptionalPage.Values[2] := ExistingSetting('VERAPDF', '');

  ResourcesPage := CreateInputDirPage(OptionalPage.ID, 'Recursos tipográficos',
    'Elige las carpetas de fuentes y emojis', 'No se registrarán fuentes en Windows. Puedes usar carpetas externas.',
    False, '');
  ResourcesPage.Add('Fuentes TTF de md2pdf:');
  ResourcesPage.Add('PDF vectoriales OpenMoji (opcional, v5 en color):');
  FontsDefault := DataRoot + '\fonts';
#ifndef ResourcesDir
  if FileExists(ExpandConstant('{localappdata}\Microsoft\Windows\Fonts\FiraSans-Book.ttf')) then
    FontsDefault := ExpandConstant('{localappdata}\Microsoft\Windows\Fonts');
#endif
  ResourcesPage.Values[0] := CommandPath('FONTS', ExistingSetting('FONTS', FontsDefault));
  ResourcesPage.Values[1] := ExistingSetting('OPENMOJI', DataRoot + '\openmoji-pdf-rgb');
end;

function SelectedBash(Param: String): String;
begin
  Result := RequiredPage.Values[0];
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  Code: Integer;
begin
  Result := True;
  if WizardSilent then Exit;
  if CurPageID = RequiredPage.ID then begin
    if not FileExists(RequiredPage.Values[0]) or
       (Pos('\system32\bash.exe', Lowercase(RequiredPage.Values[0])) > 0) then begin
      MsgBox('Selecciona el bash.exe de Git Bash, no el lanzador de WSL.', mbError, MB_OK);
      Result := False;
      Exit;
    end;
    if not Exec(RequiredPage.Values[0],
       '--noprofile --norc -c "command -v cygpath >/dev/null && command -v perl >/dev/null"',
       '', SW_HIDE, ewWaitUntilTerminated, Code) or (Code <> 0) then begin
      MsgBox('Git Bash debe disponer de cygpath y Perl.', mbError, MB_OK);
      Result := False;
      Exit;
    end;
    if not FileExists(RequiredPage.Values[1]) then begin
      MsgBox('Selecciona pandoc.exe. No se instalará automáticamente.', mbError, MB_OK);
      Result := False;
    end;
  end;
  if CurPageID = OptionalPage.ID then begin
    if not FileExists(RequiredPage.Values[2]) and not FileExists(OptionalPage.Values[0]) then begin
      MsgBox('Selecciona al menos un motor: LuaLaTeX (v5) o Chromium (v3).', mbError, MB_OK);
      Result := False;
    end;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  Lines: TArrayOfString;
begin
  if CurStep = ssPostInstall then begin
    ForceDirectories(DataRoot + '\config');
    SetArrayLength(Lines, 1);
    Lines[0] := RequiredPage.Values[0];
    if not SaveStringsToUTF8FileWithoutBOM(DataRoot + '\config\bash-path.txt', Lines, False) then
      RaiseException('No se pudo guardar la ruta de Git Bash.');
    SetArrayLength(Lines, 8);
    Lines[0] := '# md2pdf: rutas literales, no código de shell';
    Lines[1] := 'PANDOC=' + RequiredPage.Values[1];
    Lines[2] := 'LUALATEX=' + RequiredPage.Values[2];
    Lines[3] := 'CHROMIUM=' + OptionalPage.Values[0];
    Lines[4] := 'QPDF=' + OptionalPage.Values[1];
    Lines[5] := 'VERAPDF=' + OptionalPage.Values[2];
    Lines[6] := 'FONTS=' + ResourcesPage.Values[0];
    Lines[7] := 'OPENMOJI=' + ResourcesPage.Values[1];
    if not SaveStringsToUTF8FileWithoutBOM(DataRoot + '\config\tools.conf', Lines, False) then
      RaiseException('No se pudo guardar la configuración.');
  end;
end;
