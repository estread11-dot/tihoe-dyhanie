# Запуск «Тихого дыхания» на компьютере: поднимает локальный сервер (если ещё
# не запущен) и открывает приложение в отдельном окне Edge/Chrome без адресной строки.
# Сервер сам завершится примерно через 15 секунд после закрытия окна.

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Port = 8790
$Url = "http://127.0.0.1:$Port/"

function Show-Error([string]$text) {
    Add-Type -AssemblyName PresentationFramework
    [System.Windows.MessageBox]::Show($text, 'Тихое дыхание', 'OK', 'Error') | Out-Null
}

function Test-Server {
    try {
        $r = Invoke-RestMethod -Uri "${Url}api/ping" -TimeoutSec 1
        return $r.app -eq 'tihoe-dyhanie'
    } catch {
        return $false
    }
}

if (-not (Test-Server)) {
    $node = Get-Command node -ErrorAction SilentlyContinue
    if (-not $node) {
        Show-Error "Не найден Node.js.`nУстановите его с nodejs.org (версия 18 или новее) и запустите ярлык снова."
        exit 1
    }
    Start-Process -FilePath $node.Source `
        -ArgumentList @("`"$Root\server.js`"", '--exit-when-idle') `
        -WorkingDirectory $Root -WindowStyle Hidden
    for ($i = 0; $i -lt 40 -and -not (Test-Server); $i++) { Start-Sleep -Milliseconds 250 }
    if (-not (Test-Server)) {
        Show-Error "Сервер приложения не запустился.`nЖурнал: $env:LOCALAPPDATA\TihoeDyhanie\server.log`nВозможно, порт $Port занят другой программой."
        exit 1
    }
}

$candidates = @(
    "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
    "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
    "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
    "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe"
)
$browser = $candidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1

if ($browser) {
    Start-Process -FilePath $browser -ArgumentList @("--app=$Url", '--window-size=1100,820')
} else {
    Start-Process $Url
}
