import 'dart:convert';

import 'package:http/http.dart' as http;

/// Клиент сервиса данных api/ (локальная, Docker, Azure, Cloudflare база).
class ApiDataSource {
  ApiDataSource({required this.baseUrl, http.Client? client})
      : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String> query = const {},
  }) async {
    final uri = Uri.parse('$baseUrl$path')
        .replace(queryParameters: query.isEmpty ? null : query);
    final response = await _client.get(uri, headers: const {
      'Accept': 'application/json',
    });
    if (response.statusCode != 200) {
      throw Exception(
        'Сервис данных ответил ${response.statusCode}. Адрес: $uri',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    throw Exception('Сервис данных вернул неожидаемый формат ответа.');
  }
}
