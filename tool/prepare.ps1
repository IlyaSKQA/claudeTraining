# ПОДГОТОВКА ПРОЕКТА для Windows PowerShell. Запускать: ./tool/prepare.ps1
$ErrorActionPreference = "Stop"

if (-not (Test-Path config/stack.json)) {
  Write-Host "ОШИБКА: не найден файл config/stack.json"
  Write-Host "Запускайте команду из корневой папки проекта (там, где лежит README.md)."
  exit 2
}

$platform = (Get-Content config/stack.json | Select-String '"platform"' | Select-Object -First 1) -replace '.*"platform"\s*:\s*"([^"]+)".*', '$1'

# Вариант docker собирает всё внутри контейнеров: Flutter и Dart не нужны.
if ($platform -eq "docker") {
  Write-Host 'platform = "docker": подготовка не требуется.'
  Write-Host "Flutter и Dart устанавливать не нужно — всё собирается в контейнерах."
  Write-Host ""
  Write-Host "Запустите одной командой из корневой папки:"
  Write-Host "  docker compose -f docker/docker-compose.yml up --build"
  Write-Host ""
  Write-Host "Затем откройте http://localhost:8088"
  exit 0
}

Write-Host "1/4 Проверка настроек и создание скриптов запуска ..."
dart tool/bin/configure.dart
if ($LASTEXITCODE -ne 0) { Write-Host "Исправьте config/stack.json и запустите снова."; exit 1 }

Write-Host ""
Write-Host "2/4 Подготовка платформы: $platform ..."
Push-Location app
switch ($platform) {
  "android" { flutter create --platforms=android . }
  "ios"     { Write-Host "   Сборка для iOS возможна только на macOS." }
  default   { flutter create --platforms=web . }
}

Write-Host ""
Write-Host "3/4 Загрузка зависимостей приложения ..."
flutter pub get
Pop-Location

Write-Host ""
Write-Host "4/4 Загрузка зависимостей остальных частей ..."
foreach ($p in @("api", "bot", "sync")) { Push-Location $p; dart pub get | Out-Null; Write-Host "   $p — готово"; Pop-Location }

Write-Host ""
Write-Host "ГОТОВО. Проверьте проект командой:  ./tool/verify.ps1"
