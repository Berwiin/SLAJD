[Setup]
AppId=cz.m.slajd
AppName=SLAJD
AppVersion={#SlajdVersion}
AppPublisher=Berwiin
DefaultDirName={autopf}\SLAJD
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\dist
OutputBaseFilename=SLAJD-Setup
SetupIconFile=..\assets\icon\app_icon.ico
UninstallDisplayIcon={app}\SLAJD.exe
WizardStyle=modern
Compression=lzma2

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "cs"; MessagesFile: "compiler:Languages\Czech.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{autoprograms}\SLAJD"; Filename: "{app}\SLAJD.exe"
Name: "{autodesktop}\SLAJD"; Filename: "{app}\SLAJD.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\SLAJD.exe"; Description: "{cm:LaunchProgram,SLAJD}"; Flags: nowait postinstall skipifsilent
