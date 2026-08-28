import 'entities.dart';

/// Единственная абстракция, от которой зависит слой отображения.
/// Реализации: Fake (демо), Supabase (PostgREST), Api (сервис api/).
abstract interface class TraceabilityRepository {
  Future<Page<TestCycleSummary>> getTestCycles({
    required int page,
    required int pageSize,
  });

  Future<TestCycleHeader> getTestCycleHeader(int cycleId);

  Future<Page<TestCaseRow>> getTestCases(
    int cycleId, {
    required int page,
    required int pageSize,
  });

  Future<Page<TestStepLine>> getTestSteps(
    int cycleId, {
    required int page,
    required int pageSize,
  });

  Future<TestCaseDetail> getTestCaseDetail(int testCaseId);

  Future<AuthorProfile> getAuthorProfile(int ownerId);
}
