import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:zephyr_bot/api_client.dart';
import 'package:zephyr_bot/gateway.dart';

/// Поднимаем настоящий локальный HTTP-сервер с заготовленными ответами —
/// так проверяется и разбор команд, и работа с сервисом данных.
Future<HttpServer> _stubServer() async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((request) async {
    final path = request.uri.path;
    Object? body;
    if (path == '/api/cycles') {
      body = {
        'items': [
          {
            'id': 1,
            'name': 'Regression Suite',
            'run_count': 3,
            'test_case_count': 2,
          }
        ],
        'page': 1,
        'pageSize': 10,
        'totalItems': 15,
        'totalPages': 2,
      };
    } else if (path == '/api/cases/7') {
      body = {
        'name': 'Login',
        'run_time_ms': null,
        'status': 'Blocked',
        'cycle_names': ['Regression Suite'],
        'issue_keys': <String>[],
      };
    } else if (path == '/api/authors/1') {
      body = {
        'display_name': 'Anna Author',
        'fr_created': 2,
        'fr_completed': 1,
        'task_created': 1,
        'task_completed': 0,
      };
    } else {
      request.response.statusCode = HttpStatus.notFound;
      request.response.write('{}');
      await request.response.close();
      return;
    }
    request.response.headers.contentType = ContentType.json;
    request.response.write(jsonEncode(body));
    await request.response.close();
  });
  return server;
}

void main() {
  late HttpServer server;
  late BotGateway gateway;
  late ApiClient api;

  setUp(() async {
    server = await _stubServer();
    api = ApiClient(baseUrl: 'http://127.0.0.1:${server.port}');
    gateway = BotGateway(api: api, pageSize: 10);
  });

  tearDown(() async {
    api.close();
    await server.close(force: true);
  });

  test('/help выдаёт справку', () async {
    final reply = await gateway.handle('/help');
    expect(reply, contains('/suites'));
  });

  test('неизвестная команда не роняет бота', () async {
    final reply = await gateway.handle('/nonsense');
    expect(reply, contains('Неизвестная команда'));
  });

  test('/suites показывает список и навигацию по страницам', () async {
    final reply = await gateway.handle('/suites');
    expect(reply, contains('Regression Suite'));
    expect(reply, contains('страница 1 из 2'));
    expect(reply, contains('/suites 2'));
  });

  test('имя бота в команде игнорируется (/suites@MyBot)', () async {
    final reply = await gateway.handle('/suites@MyBot');
    expect(reply, contains('Regression Suite'));
  });

  test('/case сообщает об отсутствующих данных понятным текстом', () async {
    final reply = await gateway.handle('/case 7');
    expect(reply, contains('Время прогона: не найдено'));
    expect(reply, contains('связи не найдены'));
  });

  test('/case без номера просит указать номер', () async {
    final reply = await gateway.handle('/case');
    expect(reply, contains('Укажите номер'));
  });

  test('/author показывает четыре показателя', () async {
    final reply = await gateway.handle('/author 1');
    expect(reply, contains('Anna Author'));
    expect(reply, contains('Feature requests создано: 2'));
  });

  test('отсутствующая запись даёт понятное сообщение, а не сбой', () async {
    final reply = await gateway.handle('/case 999');
    expect(reply, contains('не найдена'));
  });
}
