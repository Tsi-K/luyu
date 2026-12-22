#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#define AppName "旅语 Lvyu"
#define AppPublisher "Lvyu"
#define AppExeName "lvyu.exe"

[Setup]
AppId={{C8F1C52A-9C9A-4B7B-9D75-BE4E4E88F001}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={autopf}\Lvyu
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
; 应用内更新以 /SILENT /CURRENTUSER /CLOSEAPPLICATIONS /RESTARTAPPLICATIONS /NORESTART 启动。
; 下面两项必须与 lib/core/windows_update_bridge.dart 的 WindowsInstallerPolicy 保持一致：
; Restart Manager 静默关闭占用安装目录的旧进程；应用通过 RegisterApplicationRestart
; 登记后，Inno 会在覆盖安装完成时自动重启它。
CloseApplications=yes
RestartApplications=yes
OutputDir=..\..\dist
OutputBaseFilename=lvyu-windows-setup-{#AppVersion}
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExeName}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0

[Files]
Source: "..\..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; Flags: unchecked

[Run]
Filename: "{app}\{#AppExeName}"; Description: "Launch {#AppName}"; Flags: nowait postinstall skipifsilent
