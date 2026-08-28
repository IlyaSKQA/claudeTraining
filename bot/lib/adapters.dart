import 'dart:convert';
import 'dart:io';

import 'gateway.dart';

/// Общий интерфейс адаптера мессенджера.
abstract interface class BotAdapter {
  Future<void> start();
  Future<void> stop();
}

/// Telegram: длинные опросы (long polling). Внешний адрес и HTTPS не нужны —
/// поэтому это самый простой вариант для первого запуска.
class TelegramAdapter implements BotAdapter {
  TelegramAdapter({
    required this.token,
    required this.gateway,
    HttpClient? httpClient,
  }) : _http = httpClient ?? HttpClient();

  final String token;
  final BotGateway gateway;
  final HttpClient _http;

  bool _running = false;
  int _offset = 0;

  String get _base => 'https://api.telegram.org/bot$token';

  @override
  Future<void> start() async {
    _running = true;
    stdout.writeln('[bot] Telegram: запущен, ожидаю сообщения. '
        'Напишите боту /help');
    while (_running) {
      try {
        final updates = await _call('getUpdates', {
          'offset': '$_offset',
          'timeout': '25',
        });
        final result = updates['result'];
        if (result is List) {
          for (final raw in result) {
            if (raw is! Map<String, dynamic>) continue;
            final updateId = raw['update_id'];
            if (updateId is int) _offset = updateId + 1;
            final message = raw['message'];
            if (message is! Map<String, dynamic>) continue;
            final chat = message['chat'];
            final text = message['text'];
            if (chat is! Map<String, dynamic> || text is! String) continue;
            final reply = await gateway.handle(text);
            await _call('sendMessage', {
              'chat_id': '${chat['id']}',
              'text': reply,
            });
          }
        }
      } catch (error) {
        stderr.writeln('[bot] Telegram: ошибка опроса: $error');
        await Future<void>.delayed(const Duration(seconds: 5));
      }
    }
  }

  Future<Map<String, dynamic>> _call(
    String method,
    Map<String, String> query,
  ) async {
    final uri = Uri.parse('$_base/$method').replace(queryParameters: query);
    final request = await _http.getUrl(uri);
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode == 401) {
      throw StateError('Telegram отклонил токен (401). '
          'Проверьте telegram.botToken в config/stack.json.');
    }
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    return <String, dynamic>{};
  }

  @override
  Future<void> stop() async {
    _running = false;
    _http.close(force: true);
  }
}

/// Slack: приём событий по HTTP (Events API). Требует публичный адрес,
/// например через туннель (ngrok / Cloudflare Tunnel).
class SlackAdapter implements BotAdapter {
  SlackAdapter({
    required this.botToken,
    required this.port,
    required this.gateway,
    HttpClient? httpClient,
  }) : _http = httpClient ?? HttpClient();

  final String botToken;
  final int port;
  final BotGateway gateway;
  final HttpClient _http;

  HttpServer? _server;

  @override
  Future<void> start() async {
    final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    _server = server;
    stdout.writeln('[bot] Slack: слушаю порт $port '
        '(укажите этот адрес в Event Subscriptions)');
    server.listen((request) async {
      try {
        final raw = await utf8.decoder.bind(request).join();
        final payload = raw.isEmpty
            ? <String, dynamic>{}
            : jsonDecode(raw) as Map<String, dynamic>;

        // Проверка адреса при первичной настройке Slack.
        if (payload['type'] == 'url_verification') {
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.text
            ..write(payload['challenge'] ?? '');
          await request.response.close();
          return;
        }

        request.response.statusCode = HttpStatus.ok;
        await request.response.close();

        final event = payload['event'];
        if (event is Map<String, dynamic> &&
            event['type'] == 'message' &&
            event['bot_id'] == null) {
          final text = event['text'];
          final channel = event['channel'];
          if (text is String && channel is String) {
            final reply = await gateway.handle(text);
            await _postMessage(channel, reply);
          }
        }
      } catch (error) {
        stderr.writeln('[bot] Slack: ошибка обработки: $error');
      }
    });
  }

  Future<void> _postMessage(String channel, String text) async {
    final request =
        await _http.postUrl(Uri.parse('https://slack.com/api/chat.postMessage'));
    request.headers
      ..set(HttpHeaders.authorizationHeader, 'Bearer $botToken')
      ..contentType = ContentType.json;
    request.write(jsonEncode({'channel': channel, 'text': text}));
    final response = await request.close();
    await response.drain<void>();
  }

  @override
  Future<void> stop() async {
    await _server?.close(force: true);
    _http.close(force: true);
  }
}

/// Microsoft Teams: приём activity по HTTP (Bot Framework) и ответ на serviceUrl.
/// Требует публичный HTTPS-адрес.
class TeamsAdapter implements BotAdapter {
  TeamsAdapter({
    required this.appId,
    required this.appPassword,
    required this.port,
    required this.gateway,
    HttpClient? httpClient,
  }) : _http = httpClient ?? HttpClient();

  final String appId;
  final String appPassword;
  final int port;
  final BotGateway gateway;
  final HttpClient _http;

  HttpServer? _server;
  String? _cachedToken;
  DateTime _tokenExpiry = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Future<void> start() async {
    final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    _server = server;
    stdout.writeln('[bot] Teams: слушаю порт $port '
        '(укажите <публичный адрес>/api/messages в настройках бота)');
    server.listen((request) async {
      try {
        final raw = await utf8.decoder.bind(request).join();
        request.response.statusCode = HttpStatus.ok;
        await request.response.close();
        if (raw.isEmpty) return;

        final activity = jsonDecode(raw) as Map<String, dynamic>;
        if (activity['type'] != 'message') return;

        final text = activity['text'];
        final serviceUrl = activity['serviceUrl'];
        final conversation = activity['conversation'];
        if (text is! String ||
            serviceUrl is! String ||
            conversation is! Map<String, dynamic>) {
          return;
        }
        final reply = await gateway.handle(text);
        await _reply(
          serviceUrl: serviceUrl,
          conversationId: '${conversation['id']}',
          text: reply,
        );
      } catch (error) {
        stderr.writeln('[bot] Teams: ошибка обработки: $error');
      }
    });
  }

  Future<String> _token() async {
    if (_cachedToken != null && DateTime.now().isBefore(_tokenExpiry)) {
      return _cachedToken!;
    }
    final uri = Uri.parse(
        'https://login.microsoftonline.com/botframework.com/oauth2/v2.0/token');
    final request = await _http.postUrl(uri);
    request.headers.contentType =
        ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
    request.write('grant_type=client_credentials'
        '&client_id=${Uri.encodeQueryComponent(appId)}'
        '&client_secret=${Uri.encodeQueryComponent(appPassword)}'
        '&scope=${Uri.encodeQueryComponent('https://api.botframework.com/.default')}');
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final token = decoded['access_token'];
    if (token is! String) {
      throw StateError('Teams: не удалось получить токен. Ответ: $body');
    }
    final expiresIn = decoded['expires_in'];
    final seconds = expiresIn is num ? expiresIn.toInt() : 3600;
    _cachedToken = token;
    _tokenExpiry = DateTime.now().add(Duration(seconds: seconds - 60));
    return token;
  }

  Future<void> _reply({
    required String serviceUrl,
    required String conversationId,
    required String text,
  }) async {
    final token = await _token();
    final normalised =
        serviceUrl.endsWith('/') ? serviceUrl : '$serviceUrl/';
    final uri = Uri.parse(
        '${normalised}v3/conversations/$conversationId/activities');
    final request = await _http.postUrl(uri);
    request.headers
      ..set(HttpHeaders.authorizationHeader, 'Bearer $token')
      ..contentType = ContentType.json;
    request.write(jsonEncode({'type': 'message', 'text': text}));
    final response = await request.close();
    await response.drain<void>();
  }

  @override
  Future<void> stop() async {
    await _server?.close(force: true);
    _http.close(force: true);
  }
}
