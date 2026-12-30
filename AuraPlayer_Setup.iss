[Setup]
AppName=AuraPlayer
AppVersion=14.0
AppPublisher=Ali Ammar
DefaultDirName={autopf}\AuraPlayer
DefaultGroupName=AuraPlayer
UninstallDisplayIcon={app}\AuraPlayer.exe
Compression=lzma2
SolidCompression=yes
OutputDir=D:\Download Managers And Extentions\New folder\Aura Player GitHub Repo\Output
OutputBaseFilename=AuraPlayer_Setup_v14
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop shortcut"; GroupDescription: "Additional icons:"; Flags: unchecked

[Files]
Source: "D:\Download Managers And Extentions\New folder\Aura Player GitHub Repo\AuraPlayer.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "D:\Download Managers And Extentions\New folder\Aura Player GitHub Repo\libmpv-2.dll"; DestDir: "{app}"; Flags: ignoreversion skipifsourcedoesntexist

[Icons]
Name: "{group}\AuraPlayer"; Filename: "{app}\AuraPlayer.exe"
Name: "{autodesktop}\AuraPlayer"; Filename: "{app}\AuraPlayer.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\AuraPlayer.exe"; Description: "Launch AuraPlayer"; Flags: nowait postinstall skipifsilent