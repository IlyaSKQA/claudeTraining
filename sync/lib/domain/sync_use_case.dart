import 'entities.dart';
import 'sources.dart';

/// Orchestrates a full refresh: pull -> normalise -> resolve links -> persist.
/// Pure orchestration; depends only on abstractions (Dependency Inversion).
class SyncUseCase {
  SyncUseCase({
    required ZephyrSource zephyr,
    required JiraSource jira,
    required SnapshotWriter writer,
    void Function(String message)? log,
  })  : _zephyr = zephyr,
        _jira = jira,
        _writer = writer,
        _log = log ?? ((_) {});

  final ZephyrSource _zephyr;
  final JiraSource _jira;
  final SnapshotWriter _writer;
  final void Function(String) _log;

  Future<Snapshot> run(String projectKey) async {
    _log('Fetching Jira issues for $projectKey ...');
    final issues = await _jira.fetchIssues(projectKey);

    _log('Fetching Zephyr test cycles ...');
    final cycles = await _zephyr.fetchTestCycles(projectKey);

    _log('Fetching Zephyr test cases ...');
    final cases = await _zephyr.fetchTestCases(projectKey);

    _log('Fetching Zephyr test executions ...');
    final executions = await _zephyr.fetchTestExecutions(projectKey);

    final users = _collectUsers(cycles, cases, issues);

    final snapshot = Snapshot(
      users: users,
      cycles: cycles,
      cases: cases,
      executions: executions,
      issues: issues,
    );

    _log('Persisting snapshot: '
        '${users.length} users, ${cycles.length} cycles, '
        '${cases.length} cases, ${executions.length} executions, '
        '${issues.length} issues ...');
    await _writer.write(snapshot);
    _log('Done.');
    return snapshot;
  }

  /// Dedupe every account id we have seen; prefer a real Jira display name.
  List<AppUser> _collectUsers(
    List<TestCycle> cycles,
    List<TestCase> cases,
    List<JiraIssue> issues,
  ) {
    final byId = <String, AppUser>{};

    void add(String? accountId, {String? name, String? email}) {
      if (accountId == null || accountId.isEmpty) return;
      final existing = byId[accountId];
      final hasRealName = name != null && name.isNotEmpty;
      if (existing == null) {
        byId[accountId] =
            AppUser(jiraAccountId: accountId, displayName: name ?? accountId, email: email);
      } else if (hasRealName && existing.displayName == accountId) {
        byId[accountId] =
            AppUser(jiraAccountId: accountId, displayName: name, email: email ?? existing.email);
      }
    }

    for (final i in issues) {
      add(i.reporter?.accountId, name: i.reporter?.displayName, email: i.reporter?.email);
      add(i.assignee?.accountId, name: i.assignee?.displayName, email: i.assignee?.email);
    }
    for (final c in cycles) {
      add(c.ownerAccountId);
    }
    for (final c in cases) {
      add(c.ownerAccountId);
    }
    return byId.values.toList();
  }
}
