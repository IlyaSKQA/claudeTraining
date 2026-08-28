#!/usr/bin/env bash
# САМОПРОВЕРКА ПРОЕКТА. Запускать из корневой папки:  bash tool/verify.sh
# Проверяет синтаксис и запускает все автотесты. Ничего не меняет и не публикует.
set -u
FAILED=0

section() { echo ""; echo "=============================================="; echo "$1"; echo "=============================================="; }
ok()      { echo "  [OK]    $1"; }
bad()     { echo "  [СБОЙ]  $1"; FAILED=1; }

section "0. Проверка наличия инструментов"
if command -v dart >/dev/null 2>&1; then ok "dart найден: $(dart --version 2>&1)"; else bad "dart не найден — установите Flutter SDK"; fi
if command -v flutter >/dev/null 2>&1; then ok "flutter найден"; else bad "flutter не найден — установите Flutter SDK"; fi
if [ "$FAILED" -ne 0 ]; then echo ""; echo "Установите Flutter SDK и запустите проверку снова."; exit 1; fi

section "1. Проверка файла настроек config/stack.json"
if dart tool/bin/configure.dart; then ok "настройки корректны, скрипты запуска созданы"; else bad "настройки содержат ошибку (см. сообщения выше)"; fi

section "2. Сервис данных api/"
( cd api && dart pub get >/dev/null 2>&1 && dart analyze && dart test ) && ok "api: анализ и тесты пройдены" || bad "api: есть ошибки"

section "3. Чат-бот bot/"
( cd bot && dart pub get >/dev/null 2>&1 && dart analyze && dart test ) && ok "bot: анализ и тесты пройдены" || bad "bot: есть ошибки"

section "4. Синхронизация sync/"
( cd sync && dart pub get >/dev/null 2>&1 && dart analyze && dart test ) && ok "sync: анализ и тесты пройдены" || bad "sync: есть ошибки"

section "5. Приложение app/"
( cd app && flutter pub get >/dev/null 2>&1 && flutter analyze && flutter test ) && ok "app: анализ и тесты пройдены" || bad "app: есть ошибки"

section "ИТОГ"
if [ "$FAILED" -eq 0 ]; then
  echo "  ВСЁ ЧИСТО. Проект готов к запуску."
  echo "  Дальше: bash generated/run-app.sh"
  exit 0
else
  echo "  НАЙДЕНЫ ОШИБКИ. Скопируйте текст выше — он точно указывает на причину."
  echo "  Раздел README «Если что-то не работает» содержит разбор частых случаев."
  exit 1
fi
