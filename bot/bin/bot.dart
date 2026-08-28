import 'dart:io';

import 'package:zephyr_bot/adapters.dart';
import 'package:zephyr_bot/api_client.dart';
import 'package:zephyr_bot/env.dart';
import 'package:zephyr_bot/gateway.dart';

/// Точка входа бота. Вид мессенджера берётся из generated/bot.env (BOT_KIND).
Future<void> main(List<String> args) async {
  final envPath = args.isNotEmpty ? args.first : '../generated/bot.env';
  final env = Env.load(envPath);

  final kind = env.get('BOT_KIND', 'none').toLowerCase();
  if (kind == 'none') {
    stdout.writeln('chatbot = "none" в config/stack.json — бот не нужен.');
    stdout.writeln('Чтобы включить, укажите telegram, slack или teams '
        'и заново запустите: dart tool/bin/configure.dart');
    exit(0);
  }

  final apiBaseUrl = env.get('API_BASE_URL', 'http://localhost:8080');
  final pageSize = env.getInt('PAGE_SIZE', 10);
  final api = ApiClient(baseUrl: apiBaseUrl);

  // Ранняя проверка: без сервиса данных бот бесполезен.
  try {
    await api.getJson('/health');
    stdout.writeln('[bot] сервис данных доступен: $apiBaseUrl');
  } catch (error) {
    stderr.writeln('ОШИБКА: сервис данных недоступен по адресу $apiBaseUrl');
    stderr.writeln('Причина: $error');
    stderr.writeln('Сначала запустите api: '
        'cd api && dart pub get && dart run bin/server.dart');
    exit(3);
  }

  final gateway = BotGateway(api: api, pageSize: pageSize);

  final BotAdapter adapter;
  switch (kind) {
    case 'telegram':
      adapter = TelegramAdapter(
        token: env.require('TELEGRAM_BOT_TOKEN'),
        gateway: gateway,
      );
      break;
    case 'slack':
      adapter = SlackAdapter(
        botToken: env.require('SLACK_BOT_TOKEN'),
        port: env.getInt('SLACK_PORT', 8081),
        gateway: gateway,
      );
      break;
    case 'teams':
      adapter = TeamsAdapter(
        appId: env.require('TEAMS_APP_ID'),
        appPassword: env.require('TEAMS_APP_PASSWORD'),
        port: env.getInt('TEAMS_PORT', 8082),
        gateway: gateway,
      );
      break;
    default:
      stderr.writeln('ОШИБКА: неизвестный BOT_KIND = "$kind". '
          'Допустимо: telegram, slack, teams, none.');
      exit(2);
  }

  ProcessSignal.sigint.watch().listen((_) async {
    stdout.writeln('');
    stdout.writeln('[bot] остановка ...');
    await adapter.stop();
    api.close();
    exit(0);
  });

  await adapter.start();
}
