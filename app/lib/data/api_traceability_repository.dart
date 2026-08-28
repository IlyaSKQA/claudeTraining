import '../domain/entities.dart';
import '../domain/repository.dart';
import 'api_data_source.dart';
import 'row_mapper.dart';

/// Читает данные через собственный сервис api/. Формат ответа задан в api/lib.
class ApiTraceabilityRepository implements TraceabilityRepository {
  ApiTraceabilityRepository(this._api);

  final ApiDataSource _api;

  Page<T> _page<T>(
    Map<String, dynamic> body,
    T Function(Map<String, dynamic> row) map,
    int requestedPageSize,
  ) {
    final rawItems = body['items'];
    final items = <T>[];
    if (rawItems is List) {
      for (final row in rawItems) {
        if (row is Map<String, dynamic>) items.add(map(row));
      }
    }
    final pageSize = RowMapper.intOrNull(body['pageSize']) ?? requestedPageSize;
    final totalItems = RowMapper.intOrNull(body['totalItems']) ?? items.length;
    return Page<T>(
      items: items,
      page: RowMapper.intOrNull(body['page']) ?? 1,
      pageSize: pageSize,
      totalItems: totalItems,
      totalPages: RowMapper.intOrNull(body['totalPages']) ??
          Page.pagesFor(totalItems, pageSize),
    );
  }

  Map<String, String> _query(int page, int pageSize) => {
        'page': '$page',
        'pageSize': '$pageSize',
      };

  @override
  Future<Page<TestCycleSummary>> getTestCycles({
    required int page,
    required int pageSize,
  }) async {
    final body = await _api.getJson('/api/cycles', query: _query(page, pageSize));
    return _page(body, RowMapper.cycleSummary, pageSize);
  }

  @override
  Future<TestCycleHeader> getTestCycleHeader(int cycleId) async {
    final body = await _api.getJson('/api/cycles/$cycleId');
    return RowMapper.cycleHeader(body, cycleId);
  }

  @override
  Future<Page<TestCaseRow>> getTestCases(
    int cycleId, {
    required int page,
    required int pageSize,
  }) async {
    final body = await _api.getJson(
      '/api/cycles/$cycleId/cases',
      query: _query(page, pageSize),
    );
    return _page(body, RowMapper.caseRow, pageSize);
  }

  @override
  Future<Page<TestStepLine>> getTestSteps(
    int cycleId, {
    required int page,
    required int pageSize,
  }) async {
    final body = await _api.getJson(
      '/api/cycles/$cycleId/steps',
      query: _query(page, pageSize),
    );
    return _page(body, RowMapper.stepLine, pageSize);
  }

  @override
  Future<TestCaseDetail> getTestCaseDetail(int testCaseId) async {
    final body = await _api.getJson('/api/cases/$testCaseId');
    return RowMapper.caseDetail(body, testCaseId);
  }

  @override
  Future<AuthorProfile> getAuthorProfile(int ownerId) async {
    final body = await _api.getJson('/api/authors/$ownerId');
    return RowMapper.authorProfile(body);
  }
}
