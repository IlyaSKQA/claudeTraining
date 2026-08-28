import 'package:postgres/postgres.dart';

import 'paging.dart';

/// Чтение из представлений (views) базы. Только SELECT — сервис ничего не меняет.
class TraceabilityDb {
  TraceabilityDb(this._connection);

  final Connection _connection;

  static Endpoint endpointFromUrl(String url) {
    final uri = Uri.parse(url);
    final userInfo = uri.userInfo.split(':');
    return Endpoint(
      host: uri.host,
      port: uri.hasPort ? uri.port : 5432,
      database:
          uri.pathSegments.isNotEmpty ? uri.pathSegments.first : 'postgres',
      username: Uri.decodeComponent(userInfo.first),
      password: userInfo.length > 1 ? Uri.decodeComponent(userInfo[1]) : null,
    );
  }

  static Future<TraceabilityDb> connect(String url, {required bool ssl}) async {
    final connection = await Connection.open(
      endpointFromUrl(url),
      settings: ConnectionSettings(
        sslMode: ssl ? SslMode.require : SslMode.disable,
      ),
    );
    return TraceabilityDb(connection);
  }

  Future<void> close() => _connection.close();

  Future<int> _count(String sql, Map<String, Object?> parameters) async {
    final result = await _connection.execute(
      Sql.named(sql),
      parameters: parameters,
    );
    final value = result.first.first;
    if (value is int) return value;
    return int.tryParse('${value ?? 0}') ?? 0;
  }

  Future<List<Map<String, Object?>>> _rows(
    String sql,
    Map<String, Object?> parameters,
  ) async {
    final result = await _connection.execute(
      Sql.named(sql),
      parameters: parameters,
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  /// Экран 1: список тест-сюитов (Test Cycles) постранично.
  Future<Map<String, Object?>> cycles(PageRequest request) async {
    final total = await _count('select count(*) from v_test_cycle_summary', {});
    final items = await _rows(
      'select id, name, run_count, test_case_count, owner_name, created_on '
      'from v_test_cycle_summary order by name asc limit @limit offset @offset',
      {'limit': request.pageSize, 'offset': request.offset},
    );
    return pageResponse(items: items, request: request, totalItems: total);
  }

  /// Заголовок тест-сюита (автор + дата создания).
  Future<Map<String, Object?>?> cycleHeader(int cycleId) async {
    final rows = await _rows(
      'select id, name, created_on, owner_id, owner_name '
      'from v_test_cycle_header where id = @id',
      {'id': cycleId},
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Экран 2: тест-кейсы внутри сюита постранично.
  Future<Map<String, Object?>> cycleCases(
    int cycleId,
    PageRequest request,
  ) async {
    final total = await _count(
      'select count(*) from v_cycle_test_case where cycle_id = @id',
      {'id': cycleId},
    );
    final items = await _rows(
      'select test_case_id, test_case_key, test_case_name, created_on, '
      'run_count, cycle_names, issue_keys, issue_types, issue_summaries '
      'from v_cycle_test_case where cycle_id = @id '
      'order by test_case_name asc limit @limit offset @offset',
      {'id': cycleId, 'limit': request.pageSize, 'offset': request.offset},
    );
    return pageResponse(items: items, request: request, totalItems: total);
  }

  /// Экран 2: шаги тест-кейсов сюита постранично, в исходном порядке.
  Future<Map<String, Object?>> cycleSteps(
    int cycleId,
    PageRequest request,
  ) async {
    final total = await _count(
      'select count(*) from v_cycle_test_step where cycle_id = @id',
      {'id': cycleId},
    );
    final items = await _rows(
      'select test_case_id, test_case_key, test_case_name, step_index, '
      'description, expected_result from v_cycle_test_step '
      'where cycle_id = @id order by test_case_key asc, step_index asc '
      'limit @limit offset @offset',
      {'id': cycleId, 'limit': request.pageSize, 'offset': request.offset},
    );
    return pageResponse(items: items, request: request, totalItems: total);
  }

  /// Экран 3: один тест-кейс.
  Future<Map<String, Object?>?> caseDetail(int testCaseId) async {
    final rows = await _rows(
      'select test_case_id, name, test_case_key, run_time_ms, status, '
      'cycle_names, issue_keys, issue_types, issue_summaries '
      'from v_test_case_detail where test_case_id = @id',
      {'id': testCaseId},
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Экран 4: профиль автора.
  Future<Map<String, Object?>?> authorProfile(int ownerId) async {
    final rows = await _rows(
      'select owner_id, display_name, fr_created, task_created, '
      'fr_completed, task_completed from v_author_profile where owner_id = @id',
      {'id': ownerId},
    );
    return rows.isEmpty ? null : rows.first;
  }
}
