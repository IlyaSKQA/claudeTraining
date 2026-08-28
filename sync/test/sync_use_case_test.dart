import 'package:test/test.dart';
import 'package:zephyr_sync/domain/entities.dart';
import 'package:zephyr_sync/domain/sources.dart';
import 'package:zephyr_sync/domain/sync_use_case.dart';

class _FakeZephyr implements ZephyrSource {
  @override
  Future<List<TestCycle>> fetchTestCycles(String p) async => [
        const TestCycle(
            zephyrId: 'c1', name: 'Reg', projectKey: 'PROJ', ownerAccountId: 'acc-1'),
      ];
  @override
  Future<List<TestCase>> fetchTestCases(String p) async => [
        const TestCase(
            zephyrId: 't1',
            zephyrKey: 'PROJ-T1',
            name: 'Login',
            projectKey: 'PROJ',
            ownerAccountId: 'acc-2'),
      ];
  @override
  Future<List<TestExecution>> fetchTestExecutions(String p) async => [
        const TestExecution(zephyrId: 'e1', testCaseKey: 'PROJ-T1', testCycleId: 'c1'),
      ];
}

class _FakeJira implements JiraSource {
  @override
  Future<List<JiraIssue>> fetchIssues(String p) async => [
        const JiraIssue(
            id: '1',
            key: 'PROJ-1',
            issueType: 'Story',
            reporter: JiraUserRef(accountId: 'acc-1', displayName: 'Anna')),
      ];
}

class _CapturingWriter implements SnapshotWriter {
  Snapshot? captured;
  @override
  Future<void> write(Snapshot s) async => captured = s;
}

void main() {
  test('SyncUseCase pulls every source and merges users (Jira name wins)', () async {
    final writer = _CapturingWriter();
    final useCase = SyncUseCase(
      zephyr: _FakeZephyr(),
      jira: _FakeJira(),
      writer: writer,
    );

    final snap = await useCase.run('PROJ');

    expect(writer.captured, isNotNull);
    expect(snap.cycles, hasLength(1));
    expect(snap.cases, hasLength(1));
    expect(snap.executions, hasLength(1));

    // acc-1 (from Jira) keeps its display name; acc-2 (Zephyr-only) falls back to id.
    final anna = snap.users.firstWhere((u) => u.jiraAccountId == 'acc-1');
    expect(anna.displayName, 'Anna');
    final acc2 = snap.users.firstWhere((u) => u.jiraAccountId == 'acc-2');
    expect(acc2.displayName, 'acc-2');
  });
}
