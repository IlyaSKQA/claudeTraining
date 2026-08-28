# ПРОВЕРКА ПЕРЕД ЗАЛИВКОЙ В GIT (Windows PowerShell).
# Запускать из корневой папки ПОСЛЕ "git add ." и ДО "git commit":
#   ./tool/check-secrets.ps1
$problems = 0

if (-not (Test-Path .git)) {
  Write-Host "Здесь ещё нет репозитория Git. Сначала выполните: git init"
  exit 2
}

$staged = git diff --cached --name-only
if (-not $staged) {
  Write-Host "Нет файлов, подготовленных к отправке. Сначала выполните: git add ."
  exit 2
}

Write-Host ""
Write-Host "1. Файлы, которые НИКОГДА нельзя отправлять"
$forbidden = $staged | Where-Object {
  $_ -eq "config/stack.json" -or $_ -like "*.env" -or
  ($_ -like "generated/*" -and $_ -ne "generated/README.txt")
}
if ($forbidden) {
  foreach ($f in $forbidden) { Write-Host "  [ОПАСНО] в отправку попал файл: $f"; $problems = 1 }
  Write-Host "  Как исправить: git rm --cached config/stack.json"
  Write-Host "                 git rm -r --cached generated"
} else {
  Write-Host "  [OK]     личные настройки и пароли в отправку не попали"
}

Write-Host ""
Write-Host "2. Поиск похожего на пароли и токены в тексте"
$tokenPattern = 'xox[baprs]-[A-Za-z0-9-]{10,}|gh[pousr]_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,}'
$urlPattern   = 'postgres(ql)?://[A-Za-z0-9_.-]+:[^@:/\s]{4,}@'
$hits = 0
foreach ($f in $staged) {
  if (-not (Test-Path $f -PathType Leaf)) { continue }
  if ($f -match '\.(png|zip|jpg|ico)$') { continue }
  $text = Get-Content $f -Raw -ErrorAction SilentlyContinue
  if ($null -eq $text) { continue }
  if ($text -match $tokenPattern) { Write-Host "  [ОПАСНО] $f — похоже на настоящий токен"; $problems = 1; $hits = 1 }
  if ($f -notmatch '\.(md|txt)$') {
    # Проверяем построчно: пропускаем комментарии и типовые заглушки-примеры.
    foreach ($line in ($text -split "`n")) {
      if ($line -notmatch $urlPattern) { continue }
      if ($line -match '^\s*(//|#|\*|--)') { continue }
      if ($line -match '(?i):(pass|passwd|password|secret|token|your[-_a-z0-9]*|my[-_a-z0-9]*|xxx+|changeme|placeholder|example|<[^>]*>)@') { continue }
      Write-Host "  [ОПАСНО] $f — строка подключения к базе вместе с паролем"; $problems = 1; $hits = 1
      break
    }
  }
}
if ($hits -eq 0) { Write-Host "  [OK]     подозрительных токенов и паролей не найдено" }

Write-Host ""
if ($problems -eq 0) {
  Write-Host "  ЧИСТО. Можно продолжать: git commit -m ""Первая загрузка проекта"""
  exit 0
}
Write-Host "  НАЙДЕНЫ РИСКИ — НЕ ОТПРАВЛЯЙТЕ, пока не исправите."
Write-Host "  Подробности: docs/GIT_UPLOAD.md, раздел «Что нельзя заливать»."
exit 1
