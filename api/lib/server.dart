import 'dart:convert';
import 'dart:io';

import 'paging.dart';
import 'repository.dart';

/// Простой HTTP-сервер только для чтения. Отдаёт JSON с постраничными данными.
class ApiServer {
  ApiServer({
    required this.db,
    required this.defaultPageSize,
  });

  final TraceabilityDb db;
  final int defaultPageSize;

  HttpServer? _server;

  Future<void> start({required String host, required int port}) async {
    final server = await HttpServer.bind(host, port);
    _server = server;
    stdout.writeln('[api] сервис данных слушает http://$host:$port');
    stdout.writeln('[api] проверка работоспособности: '
        'http://localhost:$port/health');
    server.listen(_handle, onError: (Object error) {
      stderr.writeln('[api] ошибка соединения: $error');
    });
  }

  Future<void> stop() async {
    await _server?.close(force: true);
    _server = null;
  }

  Future<void> _handle(HttpRequest request) async {
    // Браузер обращается с другого адреса, поэтому разрешаем CORS для чтения.
    request.response.headers
      ..set('Access-Control-Allow-Origin', '*')
      ..set('Access-Control-Allow-Methods', 'GET, OPTIONS')
      ..set('Access-Control-Allow-Headers', 'Content-Type')
      ..contentType = ContentType.json;

    if (request.method == 'OPTIONS') {
      request.response.statusCode = HttpStatus.noContent;
      await request.response.close();
      return;
    }
    if (request.method != 'GET') {
      await _send(request, HttpStatus.methodNotAllowed,
          {'error': 'Поддерживается только GET (сервис только для чтения).'});
      return;
    }

    final segments = request.uri.pathSegments;
    final query = request.uri.queryParameters;
    final paging =
        PageRequest.fromQuery(query, defaultPageSize: defaultPageSize);

    try {
      // /health
      if (segments.length == 1 && segments[0] == 'health') {
        await _send(request, HttpStatus.ok, {'status': 'ok'});
        return;
      }

      if (segments.isEmpty || segments[0] != 'api') {
        await _send(request, HttpStatus.notFound,
            {'error': 'Неизвестный адрес: ${request.uri.path}'});
        return;
      }

      // /api/cycles
      if (segments.length == 2 && segments[1] == 'cycles') {
        await _send(request, HttpStatus.ok, await db.cycles(paging));
        return;
      }

      // /api/cycles/{id}  |  /api/cycles/{id}/cases  |  /api/cycles/{id}/steps
      if (segments.length >= 3 && segments[1] == 'cycles') {
        final id = int.tryParse(segments[2]);
        if (id == null) {
          await _send(request, HttpStatus.badRequest,
              {'error': 'Идентификатор сюита должен быть числом.'});
          return;
        }
        if (segments.length == 3) {
          final header = await db.cycleHeader(id);
          if (header == null) {
            await _send(request, HttpStatus.notFound,
                {'error': 'Тест-сюит $id не найден.'});
            return;
          }
          await _send(request, HttpStatus.ok, header);
          return;
        }
        if (segments.length == 4 && segments[3] == 'cases') {
          await _send(request, HttpStatus.ok, await db.cycleCases(id, paging));
          return;
        }
        if (segments.length == 4 && segments[3] == 'steps') {
          await _send(request, HttpStatus.ok, await db.cycleSteps(id, paging));
          return;
        }
      }

      // /api/cases/{id}
      if (segments.length == 3 && segments[1] == 'cases') {
        final id = int.tryParse(segments[2]);
        if (id == null) {
          await _send(request, HttpStatus.badRequest,
              {'error': 'Идентификатор тест-кейса должен быть числом.'});
          return;
        }
        final detail = await db.caseDetail(id);
        if (detail == null) {
          await _send(request, HttpStatus.notFound,
              {'error': 'Тест-кейс $id не найден.'});
          return;
        }
        await _send(request, HttpStatus.ok, detail);
        return;
      }

      // /api/authors/{id}
      if (segments.length == 3 && segments[1] == 'authors') {
        final id = int.tryParse(segments[2]);
        if (id == null) {
          await _send(request, HttpStatus.badRequest,
              {'error': 'Идентификатор автора должен быть числом.'});
          return;
        }
        final profile = await db.authorProfile(id);
        if (profile == null) {
          await _send(request, HttpStatus.notFound,
              {'error': 'Автор $id не найден.'});
          return;
        }
        await _send(request, HttpStatus.ok, profile);
        return;
      }

      await _send(request, HttpStatus.notFound,
          {'error': 'Неизвестный адрес: ${request.uri.path}'});
    } catch (error) {
      stderr.writeln('[api] сбой обработки ${request.uri}: $error');
      await _send(request, HttpStatus.internalServerError, {
        'error': 'Внутренняя ошибка сервиса данных. '
            'Проверьте, что база доступна и таблицы созданы.',
      });
    }
  }

  Future<void> _send(
    HttpRequest request,
    int statusCode,
    Object? body,
  ) async {
    request.response.statusCode = statusCode;
    request.response.write(jsonEncode(body, toEncodable: _encode));
    await request.response.close();
  }

  /// DateTime -> строка ISO-8601, чтобы JSON был читаемым для клиента.
  static Object? _encode(Object? value) {
    if (value is DateTime) return value.toIso8601String();
    return value.toString();
  }
}
