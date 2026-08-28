import 'entities.dart';

/// Read side: the test-management system (Zephyr Scale today).
/// Swapping to Zephyr Squad means writing a new implementation only.
abstract interface class ZephyrSource {
  Future<List<TestCycle>> fetchTestCycles(String projectKey);
  Future<List<TestCase>> fetchTestCases(String projectKey);
  Future<List<TestExecution>> fetchTestExecutions(String projectKey);
}

/// Read side: the issue tracker (Jira Cloud).
abstract interface class JiraSource {
  Future<List<JiraIssue>> fetchIssues(String projectKey);
}

/// Write side: persist a full snapshot.
abstract interface class SnapshotWriter {
  Future<void> write(Snapshot snapshot);
}
