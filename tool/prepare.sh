#!/usr/bin/env bash
# ПОДГОТОВКА ПРОЕКТА. Запускать один раз из корневой папки: bash tool/prepare.sh
# Досоздаёт платформенные файлы Flutter и скачивает зависимости.
set -e

if [ ! -f config/stack.json ]; then
  echo "ОШИБКА: не найден файл config/stack.json"
  echo "Запускайте команду из корневой папки проекта (там, где лежит README.md)."
  exit 2
fi

PLATFORM=$(grep -o '"platform"[^,]*' config/stack.json | head -1 | cut -d'"' -f4)

# Вариант docker собирает всё внутри контейнеров, поэтому ни Flutter, ни Dart
# на компьютере не нужны — подготавливать нечего.
if [ "$PLATFORM" = "docker" ]; then
  echo "platform = \"docker\": подготовка не требуется."
  echo "Flutter и Dart устанавливать не нужно — всё собирается в контейнерах."
  echo ""
  echo "Запустите одной командой из корневой папки:"
  echo "  docker compose -f docker/docker-compose.yml up --build"
  echo ""
  echo "Затем откройте http://localhost:8088"
  exit 0
fi

echo "1/4 Проверка настроек и создание скриптов запуска ..."
dart tool/bin/configure.dart

echo ""
echo "2/4 Подготовка платформы: $PLATFORM ..."
cd app
case "$PLATFORM" in
  android) flutter create --platforms=android . ;;
  ios)     flutter create --platforms=ios . ;;
  web)     flutter create --platforms=web . ;;
  *)       flutter create --platforms=web . ;;
esac

echo ""
echo "3/4 Загрузка зависимостей приложения ..."
flutter pub get
cd ..

echo ""
echo "4/4 Загрузка зависимостей остальных частей ..."
for p in api bot sync; do (cd "$p" && dart pub get >/dev/null && echo "   $p — готово"); done

echo ""
echo "ГОТОВО. Проверьте проект командой:  bash tool/verify.sh"
