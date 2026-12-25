; Установщик «Тихого дыхания» для Windows (Inno Setup 6).
; Удобнее всего собирать скриптом installer\build.ps1: он соберёт приложение,
; найдёт библиотеки Visual C++ и вызовет этот файл.

#ifndef AppVersion
  #define AppVersion "1.1.0"
#endif
#ifndef VCRedistDir
  #error Укажите папку с библиотеками Visual C++: /DVCRedistDir=... (см. build.ps1)
#endif
; AppName и AppGuid можно переопределить, чтобы пробная установка
; не затронула настоящую.
#ifndef AppName
  #define AppName "Тихое дыхание"
#endif
#ifndef AppGuid
  #define AppGuid "97366A99-2AE2-4E9D-9DC1-86D1CF547356"
#endif

#define AppExe "tihoe_dyhanie.exe"
#define AppUrl "https://github.com/estread11-dot/tihoe-dyhanie"
#define BuildDir "..\tihoe_dyhanie\build\windows\x64\runner\Release"

[Setup]
AppId={{{#AppGuid}}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=estread11-dot
AppPublisherURL={#AppUrl}
AppSupportURL={#AppUrl}/issues
AppUpdatesURL={#AppUrl}/releases
VersionInfoVersion={#AppVersion}

; Установка только для текущего пользователя: права администратора не нужны.
PrivilegesRequired=lowest
DefaultDirName={autopf}\TihoeDyhanie
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
; Тот же мьютекс создаёт приложение (windows\runner\main.cpp).
AppMutex=TihoeDyhanie.SingleInstance

UninstallDisplayName={#AppName}
UninstallDisplayIcon={app}\{#AppExe}
SetupIconFile=..\tihoe_dyhanie\windows\runner\resources\app_icon.ico
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
OutputDir=Output
OutputBaseFilename=TihoeDyhanie-Setup-{#AppVersion}

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
; Библиотеки Visual C++ кладём рядом с программой, чтобы она запускалась
; на чистой Windows без отдельной установки распространяемого пакета.
Source: "{#VCRedistDir}\msvcp140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#VCRedistDir}\vcruntime140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#VCRedistDir}\vcruntime140_1.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
