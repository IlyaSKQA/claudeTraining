# САМОПРОВЕРКА ПРОЕКТА для Windows PowerShell.
# Запускать из корневой папки:  ./tool/verify.ps1
$failed = $false

function Section($t) { Write-Host ""; Write-Host "=============================================="; Write-Host $t; Write-Host "==============================================" }
function Ok($t)      { Write-Host "  [OK]    $t" }
function Bad($t)     { Write-Host "  [СБОЙ]  $t"; $script:failed = $true }

Section "0. Проверка наличия инструментов"
if (Get-Command dart -ErrorAction SilentlyContinue) { Ok "dart найден" } else { Bad "dart не найден — установите Flutter SDK" }
if (Get-Command flutter -ErrorAction SilentlyContinue) { Ok "flutter найден" } else { Bad "flutter не найден — установите Flutter SDK" }
if ($failed) { Write-Host ""; Write-Host "Установите Flutter SDK и запустите проверку снова."; exit 1 }

Section "1. Проверка файла настроек config/stack.json"
dart tool/bin/configure.dart
if ($LASTEXITCODE -eq 0) { Ok "настройки корректны" } else { Bad "настройки содержат ошибку" }

foreach ($p in @("api", "bot", "sync")) {
  Section "Пакет $p"
  Push-Location $p
  dart pub get | Out-Null
  dart analyze; if ($LASTEXITCODE -ne 0) { Bad "$p: анализ выявил ошибки" } else { Ok "$p: анализ пройден" }
  dart test;    if ($LASTEXITCODE -ne 0) { Bad "$p: тесты не пройдены" }   else { Ok "$p: тесты пройдены" }
  Pop-Location
}

Section "Приложение app/"
Push-Location app
flutter pub get | Out-Null
flutter analyze; if ($LASTEXITCODE -ne 0) { Bad "app: анализ выявил ошибки" } else { Ok "app: анализ пройден" }
flutter test;    if ($LASTEXITCODE -ne 0) { Bad "app: тесты не пройдены" }   else { Ok "app: тесты пройдены" }
Pop-Location

Section "ИТОГ"
if ($failed) { Write-Host "  НАЙДЕНЫ ОШИБКИ — см. сообщения выше."; exit 1 }
else { Write-Host "  ВСЁ ЧИСТО. Дальше: ./generated/run-app.ps1"; exit 0 }
