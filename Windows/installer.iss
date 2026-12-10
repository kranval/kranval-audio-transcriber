#define MyAppName "kranval audio"
#define MyAppVersion "1.3.0"
#define MyAppPublisher "kranval"
#define MyAppURL "https://github.com/kranval/kranval-audio-transcriber"
#define MyAppExeName "kranval audio.exe"

[Setup]
AppId={{6AD37A78-92C7-4C0B-91A6-EDC7EAC1BDF2}
SetupIconFile=..\build\windows\kranval-icon.ico
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}/issues
AppUpdatesURL={#MyAppURL}/releases
DefaultDirName={localappdata}\Programs\kranval audio
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
UninstallDisplayName={#MyAppName}
UninstallDisplayIcon={app}\{#MyAppExeName}
OutputDir=..\dist\installer
OutputBaseFilename=kranval-audio-1.3.0-windows-x64-setup
SetupLogging=yes
WizardStyle=modern
Compression=lzma2/ultra64
CompressionThreads=2
SolidCompression=yes
CloseApplications=yes
RestartApplications=no
UsePreviousAppDir=yes

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Создать ярлык на рабочем столе"; GroupDescription: "Дополнительные ярлыки:"

[Files]
Source: "..\dist\kranval audio\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion; Excludes: "__pycache__\*,*.pyc"

[Icons]
Name: "{autoprograms}\kranval audio"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"; IconFilename: "{app}\Resources\kranval-icon.ico"
Name: "{autodesktop}\kranval audio"; Filename: "{app}\{#MyAppExeName}"; WorkingDir: "{app}"; IconFilename: "{app}\Resources\kranval-icon.ico"; Tasks: desktopicon

[UninstallDelete]
Type: filesandordirs; Name: "{app}\python"
Type: filesandordirs; Name: "{app}\Windows\__pycache__"

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Запустить kranval audio"; Flags: postinstall nowait skipifsilent
