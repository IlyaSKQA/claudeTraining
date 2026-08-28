import 'dart:convert';

import 'package:http/http.dart' as http;

/// Результат постраничного запроса к PostgREST: строки + общее количество.
class RestPage {
  const RestPage({required this.rows, required this.totalItems});

  final List<Map<String, dynamic>> rows;
  final int totalItems;
}

/// Обёртка над Supabase PostgREST. Только чтение (GET).
class SupabaseRestDataSource {
  SupabaseRestDataSource({
    required this.baseUrl,
    required this.anonKey,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final String anonKey;
  final http.Client _client;

  Map<String, String> _headers({bool withCount = false}) => {
        'apikey': anonKey,
        'Authorization': 'Bearer $anonKey',
        'Accept': 'application/json',
        if (withCount) 'Prefer': 'count=exact',
      };

  Future<List<Map<String, dynamic>>> select(
    String resource, {
    Map<String, String> query = const {},
  }) async {
    final uri = Uri.parse('$baseUrl/rest/v1/$resource')
        .replace(queryParameters: {'select': '*', ...query});
    final response = await _client.get(uri, headers: _headers());
    if (response.statusCode != 200) {
      throw Exception('Supabase ответил ${response.statusCode}: ${response.body}');
    }
    return (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
  }

  /// Постраничное чтение: limit/offset + точное количество через Content-Range.
  Future<RestPage> selectPage(
    String resource, {
    required int page,
    required int pageSize,
    Map<String, String> query = const {},
  }) async {
    final offset = (page - 1) * pageSize;
    final uri = Uri.parse('$baseUrl/rest/v1/$resource').replace(queryParameters: {
      'select': '*',
      ...query,
      'limit': '$pageSize',
      'offset': '$offset',
    });
    final response = await _client.get(uri, headers: _headers(withCount: true));
    if (response.statusCode != 200 && response.statusCode != 206) {
      throw Exception('Supabase ответил ${response.statusCode}: ${response.body}');
    }
    final rows = (jsonDecode(response.body) as List).cast<Map<String, dynamic>>();
    return RestPage(
      rows: rows,
      totalItems: _totalFromContentRange(
        response.headers['content-range'],
        fallback: offset + rows.length,
      ),
    );
  }

  /// Разбирает заголовок вида "0-9/42" и возвращает 42.
  static int _totalFromContentRange(String? header, {required int fallback}) {
    if (header == null) return fallback;
    final slash = header.indexOf('/');
    if (slash < 0) return fallback;
    return int.tryParse(header.substring(slash + 1).trim()) ?? fallback;
  }
}
