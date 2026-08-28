#!/usr/bin/env bash
# ПРОВЕРКА ПЕРЕД ЗАЛИВКОЙ В GIT.
# Запускать из корневой папки ПОСЛЕ команды "git add ." и ДО "git commit":
#   bash tool/check-secrets.sh
# Скрипт ничего не отправляет и не удаляет — только проверяет и предупреждает.
set -u
PROBLEMS=0

say()  { echo "  $1"; }
bad()  { echo "  [ОПАСНО] $1"; PROBLEMS=1; }
ok()   { echo "  [OK]     $1"; }

if ! command -v git >/dev/null 2>&1; then
  echo "Git не установлен. Сначала выполните шаг 1 инструкции docs/GIT_UPLOAD.md."
  exit 2
fi
if [ ! -d .git ]; then
  echo "Здесь ещё нет репозитория Git (папки .git)."
  echo "Сначала выполните: git init"
  exit 2
fi

STAGED=$(git diff --cached --name-only)
if [ -z "$STAGED" ]; then
  echo "Нет файлов, подготовленных к отправке."
  echo "Сначала выполните: git add ."
  exit 2
fi

echo ""
echo "=============================================="
echo "1. Файлы, которые НИКОГДА нельзя отправлять"
echo "=============================================="
FOUND_FORBIDDEN=0
while IFS= read -r f; do
  case "$f" in
    config/stack.json|*.env|generated/*)
      if [ "$f" != "generated/README.txt" ]; then
        bad "в отправку попал файл с настройками/паролями: $f"
        FOUND_FORBIDDEN=1
      fi
      ;;
  esac
done <<< "$STAGED"
if [ "$FOUND_FORBIDDEN" -eq 0 ]; then
  ok "личные настройки и пароли в отправку не попали"
else
  say ""
  say "Как исправить (файлы останутся на диске, из отправки исчезнут):"
  say "    git rm --cached config/stack.json"
  say "    git rm -r --cached generated"
fi

echo ""
echo "=============================================="
echo "2. Поиск похожего на пароли и токены в тексте"
echo "=============================================="
HITS=0
while IFS= read -r f; do
  [ -f "$f" ] || continue
  case "$f" in *.png|*.zip|*.jpg|*.ico) continue ;; esac

  # Токены известного вида: Slack, GitHub, AWS, JWT (Supabase/Zephyr).
  if grep -qE '(xox[baprs]-[A-Za-z0-9-]{10,}|gh[pousr]_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}|eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{20,})' "$f" 2>/dev/null; then
    bad "$f — похоже на настоящий токен"
    HITS=1
  fi

  # Строка подключения с паролем.
  # Пропускаем: документацию (*.md), строки-комментарии в коде и типовые
  # заглушки вида user:pass@ или :<password>@ — это примеры, а не секреты.
  case "$f" in
    *.md|*.txt) ;;
    *)
      if grep -nE 'postgres(ql)?://[A-Za-z0-9_.-]+:[^@:/[:space:]]{4,}@' "$f" 2>/dev/null \
           | grep -vE '^[0-9]+:[[:space:]]*(//|#|\*|--)' \
           | grep -vEi ':(pass|passwd|password|secret|token|your[-_a-z0-9]*|my[-_a-z0-9]*|xxx+|changeme|placeholder|example|<[^>]*>)@' \
           | grep -q .; then
        bad "$f — строка подключения к базе вместе с паролем"
        HITS=1
      fi
      ;;
  esac
done <<< "$STAGED"
[ "$HITS" -eq 0 ] && ok "подозрительных токенов и паролей не найдено"

echo ""
echo "=============================================="
echo "ИТОГ"
echo "=============================================="
if [ "$PROBLEMS" -eq 0 ]; then
  echo "  ЧИСТО. Можно продолжать: git commit -m \"Первая загрузка проекта\""
  exit 0
fi
echo "  НАЙДЕНЫ РИСКИ — НЕ ОТПРАВЛЯЙТЕ, пока не исправите."
echo "  Подробности: docs/GIT_UPLOAD.md, раздел «Что нельзя заливать»."
exit 1
