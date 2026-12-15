[Setup]
AppId={{6F5F7B4E-9A1D-4D28-A4E9-8C2F571B301E}
AppName=Softsasi Library Management System
AppVersion=1.0.0
AppPublisher=Softsasi
AppPublisherURL=https://library.softsasi.com
AppSupportURL=https://library.softsasi.com
DefaultDirName={localappdata}\Softsasi Library
DefaultGroupName=Softsasi Library
PrivilegesRequired=lowest
DisableProgramGroupPage=yes
SetupIconFile=assets\windows_icon\app_icon.ico
UninstallDisplayIcon={app}\Softsasi Library.exe
OutputDir=dist
OutputBaseFilename=Softsasi-Library-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Softsasi Library Management System"; Filename: "{app}\Softsasi Library.exe"
Name: "{autodesktop}\Softsasi Library"; Filename: "{app}\Softsasi Library.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\Softsasi Library.exe"; Description: "{cm:LaunchProgram,Softsasi Library Management System}"; Flags: nowait postinstall skipifsilent
