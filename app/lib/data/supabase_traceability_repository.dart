import '../domain/entities.dart';
import '../domain/repository.dart';
import 'row_mapper.dart';
import 'supabase_rest_data_source.dart';

/// Читает представления базы напрямую через Supabase PostgREST.
class SupabaseTraceabilityRepository implements TraceabilityRepository {
  SupabaseTraceabilityRepository(this._db);

  final SupabaseRestDataSource _db;

  Page<T> _toPage<T>(
    RestPage restPage,
    T Function(Map<String, dynamic> row) map,
    int page,
    int pageSize,
  ) {
    return Page<T>(
      items: restPage.rows.map(map).toList(),
      page: page,
      pageSize: pageSize,
      totalItems: restPage.totalItems,
      totalPages: Page.pagesFor(restPage.totalItems, pageSize),
    );
  }

  @override
  Future<Page<TestCycleSummary>> getTestCycles({
    required int page,
    required int pageSize,
  }) async {
    final result = await _db.selectPage(
      'v_test_cycle_summary',
      page: page,
      pageSize: pageSize,
      query: const {'order': 'name.asc'},
    );
    return _toPage(result, RowMapper.cycleSummary, page, pageSize);
  }

  @override
  Future<TestCycleHeader> getTestCycleHeader(int cycleId) async {
    final rows = await _db.select(
      'v_test_cycle_header',
      query: {'id': 'eq.$cycleId'},
    );
    if (rows.isEmpty) {
      throw Exception('Тест-сюит $cycleId не найден.');
    }
    return RowMapper.cycleHeader(rows.first, cycleId);
  }

  @override
  Future<Page<TestCaseRow>> getTestCases(
    int cycleId, {
    required int page,
    required int pageSize,
  }) async {
    final result = await _db.selectPage(
      'v_cycle_test_case',
      page: page,
      pageSize: pageSize,
      query: {'cycle_id': 'eq.$cycleId', 'order': 'test_case_name.asc'},
    );
    return _toPage(result, RowMapper.caseRow, page, pageSize);
  }

  @override
  Future<Page<TestStepLine>> getTestSteps(
    int cycleId, {
    required int page,
    required int pageSize,
  }) async {
    final result = await _db.selectPage(
      'v_cycle_test_step',
      page: page,
      pageSize: pageSize,
      query: {
        'cycle_id': 'eq.$cycleId',
        'order': 'test_case_key.asc,step_index.asc',
      },
    );
    return _toPage(result, RowMapper.stepLine, page, pageSize);
  }

  @override
  Future<TestCaseDetail> getTestCaseDetail(int testCaseId) async {
    final rows = await _db.select(
      'v_test_case_detail',
      query: {'test_case_id': 'eq.$testCaseId'},
    );
    if (rows.isEmpty) {
      throw Exception('Тест-кейс $testCaseId не найден.');
    }
    return RowMapper.caseDetail(rows.first, testCaseId);
  }

  @override
  Future<AuthorProfile> getAuthorProfile(int ownerId) async {
    final rows = await _db.select(
      'v_author_profile',
      query: {'owner_id': 'eq.$ownerId'},
    );
    if (rows.isEmpty) {
      throw Exception('Автор $ownerId не найден.');
    }
    return RowMapper.authorProfile(rows.first);
  }
}
