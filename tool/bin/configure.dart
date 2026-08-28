// Генератор запуска. Читает config/stack.json, проверяет значения и создаёт
// в папке generated/ готовые скрипты и env-файлы.
// Зависимостей нет — работает на чистом Dart SDK.
import 'dart:convert';
import 'dart:io';

const platforms = <String>['web', 'android', 'ios', 'docker'];
const databases = <String>[
  'fake',
  'supabase',
  'postgres-local',
  'postgres-docker',
  'postgres-azure',
  'cloudflare',
];
const chatbots = <String>['none', 'telegram', 'slack', 'teams'];

/// Базы, к которым приложение обращается через собственный сервис api/.
const needsApi = <String>[
  'postgres-local',
  'postgres-docker',
  'postgres-azure',
  'cloudflare',
];

final errors = <String>[];

void fail(String message) => errors.add(message);

Map<String, dynamic> section(Map<String, dynamic> root, String key) {
  final value = root[key];
  if (value is Map<String, dynamic>) return value;
  return <String, dynamic>{};
}

String str(Map<String, dynamic> map, String key, {String fallback = ''}) {
  final value = map[key];
  if (value == null) return fallback;
  return value.toString();
}

int intOf(Map<String, dynamic> map, String key, int fallback) {
  final value = map[key];
  if (value is num) return value.toInt();
  return int.tryParse('${value ?? ''}') ?? fallback;
}

Future<void> main(List<String> args) async {
  final repoRoot = Directory.current;
  final configFile = File('${repoRoot.path}/config/stack.json');

  if (!configFile.existsSync()) {
    stderr.writeln('ОШИБКА: не найден файл config/stack.json');
    stderr.writeln('');
    stderr.writeln('Если вы только что скачали проект из Git — это нормально: '
        'файл с паролями специально не хранится в репозитории.');
    stderr.writeln('Создайте его копированием образца:');
    stderr.writeln('  Windows:      copy config\\stack.example.json config\\stack.json');
    stderr.writeln('  macOS/Linux:  cp config/stack.example.json config/stack.json');
    stderr.writeln('');
    stderr.writeln('И запускайте команду из корневой папки проекта '
        '(там, где лежит README.md).');
    exit(2);
  }

  Map<String, dynamic> config;
  try {
    config = jsonDecode(configFile.readAsStringSync()) as Map<String, dynamic>;
  } on FormatException catch (e) {
    stderr.writeln('ОШИБКА: config/stack.json повреждён (неверный JSON).');
    stderr.writeln('Подробности: ${e.message}');
    stderr.writeln('Частые причины: лишняя или пропущенная запятая, '
        'пропущенная кавычка.');
    stderr.writeln('Возьмите чистую копию: скопируйте config/stack.example.json '
        'в config/stack.json и заполните заново.');
    exit(2);
  }

  final platform = str(config, 'platform', fallback: 'web').toLowerCase();
  final database = str(config, 'database', fallback: 'fake').toLowerCase();
  final chatbot = str(config, 'chatbot', fallback: 'none').toLowerCase();

  if (!platforms.contains(platform)) {
    fail('platform = "$platform" — недопустимо. '
        'Разрешено: ${platforms.join(", ")}');
  }
  if (!databases.contains(database)) {
    fail('database = "$database" — недопустимо. '
        'Разрешено: ${databases.join(", ")}');
  }
  if (!chatbots.contains(chatbot)) {
    fail('chatbot = "$chatbot" — недопустимо. '
        'Разрешено: ${chatbots.join(", ")}');
  }

  final ui = section(config, 'ui');
  var pageSize = intOf(ui, 'pageSize', 10);
  if (pageSize < 5 || pageSize > 100) {
    fail('ui.pageSize = $pageSize — вне диапазона. Укажите число от 5 до 100.');
    pageSize = 10;
  }

  final api = section(config, 'api');
  final apiHost = str(api, 'host', fallback: '0.0.0.0');
  final apiPort = intOf(api, 'port', 8080);
  final apiPublicUrl =
      str(api, 'publicBaseUrl', fallback: 'http://localhost:$apiPort');

  final supabase = section(config, 'supabase');
  final supabaseUrl = str(supabase, 'url');
  final supabaseKey = str(supabase, 'anonKey');

  final pg = section(config, 'postgres');
  final pgHost = str(pg, 'host', fallback: 'localhost');
  final pgPort = intOf(pg, 'port', 5432);
  final pgDatabase = str(pg, 'database', fallback: 'zephyr');
  final pgUser = str(pg, 'user', fallback: 'zephyr');
  final pgPassword = str(pg, 'password', fallback: 'zephyr');
  final pgSsl = pg['ssl'] == true;

  final telegram = section(config, 'telegram');
  final slack = section(config, 'slack');
  final teams = section(config, 'teams');
  final sync = section(config, 'sync');

  // --- проверки зависимостей между настройками ---
  if (database == 'supabase') {
    if (supabaseUrl.isEmpty) {
      fail('database = "supabase", но supabase.url пустой. '
          'Вставьте Project URL из Supabase.');
    }
    if (supabaseKey.isEmpty) {
      fail('database = "supabase", но supabase.anonKey пустой. '
          'Вставьте ключ "anon public" из Supabase.');
    }
  }
  if (needsApi.contains(database) && pgPassword.isEmpty) {
    fail('database = "$database", но postgres.password пустой. '
        'Задайте пароль базы данных.');
  }
  if (chatbot == 'telegram' && str(telegram, 'botToken').isEmpty) {
    fail('chatbot = "telegram", но telegram.botToken пустой. '
        'Получите токен у @BotFather.');
  }
  if (chatbot == 'slack' && str(slack, 'botToken').isEmpty) {
    fail('chatbot = "slack", но slack.botToken пустой.');
  }
  if (chatbot == 'teams' && str(teams, 'appId').isEmpty) {
    fail('chatbot = "teams", но teams.appId пустой.');
  }
  if (chatbot != 'none' && database == 'fake') {
    fail('chatbot = "$chatbot" вместе с database = "fake" не имеет смысла: '
        'боту нужен сервис api и настоящая база. '
        'Выберите database из: ${needsApi.join(", ")}.');
  }

  if (errors.isNotEmpty) {
    stderr.writeln('');
    stderr.writeln('=== НАСТРОЙКИ НЕ ПРИНЯТЫ (${errors.length}) ===');
    for (var i = 0; i < errors.length; i++) {
      stderr.writeln('${i + 1}) ${errors[i]}');
    }
    stderr.writeln('');
    stderr.writeln('Исправьте config/stack.json и запустите команду снова.');
    stderr.writeln('Список допустимых значений: config/ALLOWED_VALUES.md');
    exit(1);
  }

  // --- какой источник данных использует приложение ---
  final String dataSource;
  if (database == 'fake') {
    dataSource = 'fake';
  } else if (database == 'supabase') {
    dataSource = 'supabase';
  } else {
    dataSource = 'api';
  }

  final defines = <String, String>{
    'DATA_SOURCE': dataSource,
    'PAGE_SIZE': '$pageSize',
    'SUPABASE_URL': supabaseUrl,
    'SUPABASE_ANON_KEY': supabaseKey,
    'API_BASE_URL': apiPublicUrl,
  };
  final defineArgs =
      defines.entries.map((e) => '--dart-define=${e.key}=${e.value}').toList();

  final outDir = Directory('${repoRoot.path}/generated');
  outDir.createSync(recursive: true);

  // --- целевое устройство для flutter run ---
  final String device;
  switch (platform) {
    case 'android':
      device = 'android';
      break;
    case 'ios':
      device = 'ios';
      break;
    default:
      device = 'chrome';
  }

  final runBody = defineArgs.join(' \\\n  ');
  final runBodyPs = defineArgs.join(' `\n  ');

  File('${outDir.path}/run-app.sh').writeAsStringSync('''
#!/usr/bin/env bash
# СОЗДАН АВТОМАТИЧЕСКИ. Не редактируйте: правьте config/stack.json
# и запускайте снова: dart tool/bin/configure.dart
set -e
cd "\$(dirname "\$0")/../app"
flutter run -d $device \\
  $runBody
''');

  File('${outDir.path}/run-app.ps1').writeAsStringSync('''
# СОЗДАН АВТОМАТИЧЕСКИ. Не редактируйте: правьте config/stack.json
# и запускайте снова: dart tool/bin/configure.dart
\$ErrorActionPreference = "Stop"
Set-Location "\$PSScriptRoot/../app"
flutter run -d $device `
  $runBodyPs
''');

  File('${outDir.path}/build-app.sh').writeAsStringSync('''
#!/usr/bin/env bash
# СОЗДАН АВТОМАТИЧЕСКИ. Сборка релиза для platform = $platform
set -e
cd "\$(dirname "\$0")/../app"
${platform == 'android' ? 'flutter build apk --release' : platform == 'ios' ? 'flutter build ios --release' : 'flutter build web --release'} \\
  $runBody
echo ""
echo "Готово. Результат сборки:"
echo "${platform == 'android' ? '  app/build/app/outputs/flutter-apk/app-release.apk' : platform == 'ios' ? '  app/build/ios/iphoneos' : '  app/build/web'}"
''');

  final dbUrl = 'postgres://$pgUser:$pgPassword@$pgHost:$pgPort/$pgDatabase';

  File('${outDir.path}/api.env').writeAsStringSync('''
# СОЗДАН АВТОМАТИЧЕСКИ из config/stack.json. Содержит пароль — не публикуйте.
API_HOST=$apiHost
API_PORT=$apiPort
PAGE_SIZE=$pageSize
DATABASE_URL=$dbUrl
DATABASE_SSL=${pgSsl ? 'true' : 'false'}
''');

  File('${outDir.path}/bot.env').writeAsStringSync('''
# СОЗДАН АВТОМАТИЧЕСКИ из config/stack.json. Содержит токены — не публикуйте.
BOT_KIND=$chatbot
API_BASE_URL=$apiPublicUrl
PAGE_SIZE=$pageSize
TELEGRAM_BOT_TOKEN=${str(telegram, 'botToken')}
SLACK_BOT_TOKEN=${str(slack, 'botToken')}
SLACK_PORT=${intOf(slack, 'port', 8081)}
TEAMS_APP_ID=${str(teams, 'appId')}
TEAMS_APP_PASSWORD=${str(teams, 'appPassword')}
TEAMS_PORT=${intOf(teams, 'port', 8082)}
''');

  File('${outDir.path}/sync.env').writeAsStringSync('''
# СОЗДАН АВТОМАТИЧЕСКИ из config/stack.json. Содержит токены — не публикуйте.
PROJECT_KEY=${str(sync, 'projectKey', fallback: 'PROJ')}
ZEPHYR_BASE_URL=${str(sync, 'zephyrBaseUrl', fallback: 'https://api.zephyrscale.smartbear.com/v2')}
ZEPHYR_TOKEN=${str(sync, 'zephyrToken')}
JIRA_BASE_URL=${str(sync, 'jiraBaseUrl')}
JIRA_EMAIL=${str(sync, 'jiraEmail')}
JIRA_TOKEN=${str(sync, 'jiraToken')}
DATABASE_URL=$dbUrl
DATABASE_SSL=${pgSsl ? 'true' : 'false'}
''');

  File('${outDir.path}/docker.env').writeAsStringSync('''
# СОЗДАН АВТОМАТИЧЕСКИ из config/stack.json — используется docker compose.
POSTGRES_DB=$pgDatabase
POSTGRES_USER=$pgUser
POSTGRES_PASSWORD=$pgPassword
API_PORT=$apiPort
PAGE_SIZE=$pageSize
''');

  // --- итоговая памятка ---
  final buffer = StringBuffer()
    ..writeln('')
    ..writeln('=== НАСТРОЙКИ ПРИНЯТЫ ===')
    ..writeln('Платформа:      $platform')
    ..writeln('База данных:    $database')
    ..writeln('Чат-бот:        $chatbot')
    ..writeln('Строк на стр.:  $pageSize')
    ..writeln('Источник данных приложения: $dataSource')
    ..writeln('')
    ..writeln('Создано в папке generated/:')
    ..writeln('  run-app.sh / run-app.ps1   — запуск приложения')
    ..writeln('  build-app.sh               — сборка релиза')
    ..writeln('  api.env, bot.env, sync.env, docker.env')
    ..writeln('')
    ..writeln('ЧТО ДЕЛАТЬ ДАЛЬШЕ:');

  var step = 1;
  if (platform == 'docker') {
    buffer.writeln('  ${step++}) docker compose --env-file generated/docker.env '
        '-f docker/docker-compose.yml up --build');
    buffer.writeln('     Затем откройте http://localhost:8088');
  } else {
    if (needsApi.contains(database)) {
      if (database == 'postgres-docker') {
        buffer.writeln('  ${step++}) Поднять базу: docker compose '
            '--env-file generated/docker.env -f docker/docker-compose.yml up -d db');
      }
      buffer.writeln('  ${step++}) Создать таблицы: см. README, раздел '
          '«Создание таблиц в базе»');
      buffer.writeln('  ${step++}) Запустить сервис данных: '
          'cd api && dart pub get && dart run bin/server.dart');
    }
    if (platform != 'web') {
      buffer.writeln('  ${step++}) Подготовить платформу: '
          'cd app && flutter create --platforms=$platform .');
    }
    buffer.writeln('  ${step++}) Запустить приложение: bash generated/run-app.sh');
    buffer.writeln('     (в Windows PowerShell: ./generated/run-app.ps1)');
  }
  if (chatbot != 'none') {
    buffer.writeln('  ${step++}) Запустить бота: '
        'cd bot && dart pub get && dart run bin/bot.dart');
  }
  buffer.writeln('');
  stdout.write(buffer.toString());
}
