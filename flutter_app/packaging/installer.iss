#ifndef AppVersion
  #define AppVersion "1.1.0"
#endif
#ifndef AppName
  #define AppName "Abu Omar Business ERP"
#endif
#ifndef BuildDir
  #define BuildDir "..\build\windows\x64\runner\Release"
#endif
#ifndef OutputDirPath
  #define OutputDirPath "..\Output"
#endif

[Setup]
AppId={{8F3B4D20-9C1E-47A2-B7F4-5E22D1A90411}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=Business ERP
DefaultDirName={autopf}\AbuOmarERP
DefaultGroupName={#AppName}
AllowNoIcons=yes
OutputDir={#OutputDirPath}
OutputBaseFilename=AbuOmarERP_Setup_{#AppVersion}
SetupIconFile=..\assets\app_icon.ico
UninstallDisplayIcon={app}\abu_omar_erp.exe
Compression=lzma2/normal
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
CloseApplications=force
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\abu_omar_erp.exe"
Name: "{group}\Uninstall {#AppName}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\abu_omar_erp.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\abu_omar_erp.exe"; Description: "{cm:LaunchProgram,{#StringChange(AppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent
