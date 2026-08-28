import 'dart:io';

import 'package:zephyr_api/env.dart';
import 'package:zephyr_api/repository.dart';
import 'package:zephyr_api/server.dart';

/// Точка входа сервиса данных.
/// Настройки берутся из generated/api.env (создаётся configure.dart).
Future<void> main(List<String> args) async {
  final envPath = args.isNotEmpty ? args.first : '../generated/api.env';
  final env = Env.load(envPath);

  final String databaseUrl;
  try {
    databaseUrl = env.require('DATABASE_URL');
  } on StateError catch (e) {
    stderr.writeln('ОШИБКА: ${e.message}');
    stderr.writeln('Ожидался файл: $envPath');
    exit(2);
  }

  final host = env.get('API_HOST', '0.0.0.0');
  final port = env.getInt('API_PORT', 8080);
  final pageSize = env.getInt('PAGE_SIZE', 10);
  final ssl = env.getBool('DATABASE_SSL', false);

  TraceabilityDb db;
  try {
    db = await TraceabilityDb.connect(databaseUrl, ssl: ssl);
  } catch (error) {
    stderr.writeln('ОШИБКА: не удалось подключиться к базе данных.');
    stderr.writeln('Причина: $error');
    stderr.writeln('');
    stderr.writeln('Что проверить:');
    stderr.writeln('  1) База запущена? Для Docker: docker compose ps');
    stderr.writeln('  2) Верны ли host/port/user/password в config/stack.json?');
    stderr.writeln('  3) Для облачных баз (Azure, Supabase) нужен "ssl": true');
    exit(3);
  }

  final server = ApiServer(db: db, defaultPageSize: pageSize);
  await server.start(host: host, port: port);

  // Корректное завершение по Ctrl+C.
  ProcessSignal.sigint.watch().listen((_) async {
    stdout.writeln('');
    stdout.writeln('[api] остановка ...');
    await server.stop();
    await db.close();
    exit(0);
  });
}
