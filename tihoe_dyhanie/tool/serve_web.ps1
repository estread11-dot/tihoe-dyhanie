# Запуск веб-версии «Тихого дыхания» на этом компьютере.
#
#   powershell -ExecutionPolicy Bypass -File serve_web.ps1 [-Dir <папка со сборкой>] [-Port 8080]
#
# По умолчанию ищет сборку в папке web рядом со скриптом, затем в build\web проекта.
# Нужен установленный Python 3 (python.org или Microsoft Store) либо Node.js.
# Адрес http://localhost считается защищённым, поэтому работают service worker
# (офлайн-режим) и удержание экрана.
param(
    [string]$Dir = "",
    [int]$Port = 8080
)

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $Dir) {
    foreach ($candidate in @("$here\web", "$here\..\build\web")) {
        if (Test-Path "$candidate\index.html") { $Dir = (Resolve-Path $candidate).Path; break }
    }
}
if (-not $Dir -or -not (Test-Path "$Dir\index.html")) {
    Write-Host "Не найдена веб-сборка (index.html). Укажите папку: -Dir <путь>" -ForegroundColor Red
    exit 1
}

$url = "http://localhost:$Port/"
Write-Host "Папка: $Dir"
Write-Host "Откройте в браузере: $url  (остановить сервер: Ctrl+C)"

$python = Get-Command python -ErrorAction SilentlyContinue
if ($python) {
    Start-Process $url
    & $python.Source -m http.server $Port --bind 127.0.0.1 --directory $Dir
    exit $LASTEXITCODE
}
$npx = Get-Command npx -ErrorAction SilentlyContinue
if ($npx) {
    Start-Process $url
    & $npx.Source --yes http-server $Dir -p $Port -a 127.0.0.1 -c-1
    exit $LASTEXITCODE
}
Write-Host "Не найден ни Python, ни Node.js. Установите Python 3 с python.org." -ForegroundColor Red
exit 1
