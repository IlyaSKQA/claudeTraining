import 'entities.dart';
import 'repository.dart';

/// Небольшие сценарии использования: по одному на экранную операцию.
class GetTestCycles {
  GetTestCycles(this._repo);
  final TraceabilityRepository _repo;

  Future<Page<TestCycleSummary>> call({
    required int page,
    required int pageSize,
  }) =>
      _repo.getTestCycles(page: page, pageSize: pageSize);
}

class GetTestCycleHeader {
  GetTestCycleHeader(this._repo);
  final TraceabilityRepository _repo;

  Future<TestCycleHeader> call(int cycleId) => _repo.getTestCycleHeader(cycleId);
}

class GetTestCases {
  GetTestCases(this._repo);
  final TraceabilityRepository _repo;

  Future<Page<TestCaseRow>> call(
    int cycleId, {
    required int page,
    required int pageSize,
  }) =>
      _repo.getTestCases(cycleId, page: page, pageSize: pageSize);
}

class GetTestSteps {
  GetTestSteps(this._repo);
  final TraceabilityRepository _repo;

  Future<Page<TestStepLine>> call(
    int cycleId, {
    required int page,
    required int pageSize,
  }) =>
      _repo.getTestSteps(cycleId, page: page, pageSize: pageSize);
}

class GetTestCaseDetail {
  GetTestCaseDetail(this._repo);
  final TraceabilityRepository _repo;

  Future<TestCaseDetail> call(int testCaseId) =>
      _repo.getTestCaseDetail(testCaseId);
}

class GetAuthorProfile {
  GetAuthorProfile(this._repo);
  final TraceabilityRepository _repo;

  Future<AuthorProfile> call(int ownerId) => _repo.getAuthorProfile(ownerId);
}
