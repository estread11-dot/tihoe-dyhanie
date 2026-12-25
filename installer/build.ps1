# Собирает приложение для Windows и установщик installer\Output\TihoeDyhanie-Setup-<версия>.exe
#
#   powershell -ExecutionPolicy Bypass -File installer\build.ps1
#
# Нужны: Flutter, Visual Studio (или Build Tools) с компонентом «Разработка
# классических приложений на C++», Inno Setup 6. Для плагинов Flutter в Windows
# должен быть включён «Режим разработчика».
param(
    [string]$Flutter = 'flutter'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'tihoe_dyhanie'

$match = Select-String -Path (Join-Path $project 'pubspec.yaml') -Pattern '^version:\s*([0-9]+\.[0-9]+\.[0-9]+)'
$version = $match.Matches[0].Groups[1].Value

$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (-not $vs) { throw 'Не найдены инструменты C++ из Visual Studio.' }
$crt = Get-ChildItem "$vs\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT" -Directory |
    Sort-Object FullName | Select-Object -Last 1
if (-not $crt) { throw "Не найдены распространяемые библиотеки Visual C++ в $vs" }

$iscc = @(
    (Get-Command iscc -ErrorAction SilentlyContinue).Source,
    "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe",
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe"
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $iscc) { throw 'Не найден Inno Setup 6 (ISCC.exe).' }

Push-Location $project
try {
    & $Flutter build windows --release
    if ($LASTEXITCODE -ne 0) { throw 'Сборка приложения не удалась.' }
} finally {
    Pop-Location
}

& $iscc /Qp "/DAppVersion=$version" "/DVCRedistDir=$($crt.FullName)" (Join-Path $PSScriptRoot 'tihoe-dyhanie.iss')
if ($LASTEXITCODE -ne 0) { throw 'Сборка установщика не удалась.' }

$setup = Join-Path $PSScriptRoot "Output\TihoeDyhanie-Setup-$version.exe"
Write-Host "Готово: $setup"
