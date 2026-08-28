import 'dart:convert';
import 'dart:io';

/// Клиент сервиса данных api/. Только чтение, только HTTP GET.
class ApiClient {
  ApiClient({required this.baseUrl, HttpClient? httpClient})
      : _http = httpClient ?? HttpClient();

  final String baseUrl;
  final HttpClient _http;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String> query = const {},
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(
      queryParameters: query.isEmpty ? null : query,
    );
    final request = await _http.getUrl(uri);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode != 200) {
      throw ApiClientException(
        'Сервис данных вернул код ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) return decoded;
    return <String, dynamic>{'items': decoded};
  }

  void close() => _http.close(force: true);
}

class ApiClientException implements Exception {
  ApiClientException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
