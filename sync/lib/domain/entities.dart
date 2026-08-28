/// Normalised, source-agnostic snapshot model.
/// These entities know nothing about HTTP, JSON or Postgres (Clean Architecture).
library;

class AppUser {
  const AppUser({
    required this.jiraAccountId,
    required this.displayName,
    this.email,
  });

  final String jiraAccountId;
  final String displayName;
  final String? email;
}

class TestCycle {
  const TestCycle({
    required this.zephyrId,
    required this.name,
    required this.projectKey,
    this.zephyrKey,
    this.ownerAccountId,
    this.createdOn,
  });

  final String zephyrId;
  final String? zephyrKey;
  final String name;
  final String projectKey;
  final String? ownerAccountId;
  final DateTime? createdOn;
}

class TestStep {
  const TestStep({
    required this.stepIndex,
    this.description,
    this.expectedResult,
  });

  final int stepIndex;
  final String? description;
  final String? expectedResult;
}

class TestCase {
  const TestCase({
    required this.zephyrId,
    required this.zephyrKey,
    required this.name,
    required this.projectKey,
    this.ownerAccountId,
    this.createdOn,
    this.estimatedTimeMs,
    this.statusName,
    this.steps = const [],
    this.linkedIssueIds = const [],
  });

  final String zephyrId;
  final String zephyrKey;
  final String name;
  final String projectKey;
  final String? ownerAccountId;
  final DateTime? createdOn;
  final int? estimatedTimeMs;
  final String? statusName;
  final List<TestStep> steps;

  /// Numeric Jira issue ids returned by Zephyr; resolved to keys during sync.
  final List<String> linkedIssueIds;
}

class TestExecution {
  const TestExecution({
    required this.zephyrId,
    required this.testCaseKey,
    required this.testCycleId,
    this.statusName,
    this.executedOn,
    this.executionTimeMs,
  });

  final String zephyrId;
  final String testCaseKey;
  final String testCycleId;
  final String? statusName;
  final DateTime? executedOn;
  final int? executionTimeMs;
}

class JiraUserRef {
  const JiraUserRef({required this.accountId, this.displayName, this.email});
  final String accountId;
  final String? displayName;
  final String? email;
}

class JiraIssue {
  const JiraIssue({
    required this.id,
    required this.key,
    required this.issueType,
    this.summary,
    this.status,
    this.isResolved = false,
    this.reporter,
    this.assignee,
    this.resolvedOn,
  });

  /// Numeric Jira id (matches the ids Zephyr returns in test-case links).
  final String id;
  final String key;
  final String issueType;
  final String? summary;
  final String? status;
  final bool isResolved;
  final JiraUserRef? reporter;
  final JiraUserRef? assignee;
  final DateTime? resolvedOn;
}

/// Everything one sync run collected, ready to be persisted atomically.
class Snapshot {
  const Snapshot({
    required this.users,
    required this.cycles,
    required this.cases,
    required this.executions,
    required this.issues,
  });

  final List<AppUser> users;
  final List<TestCycle> cycles;
  final List<TestCase> cases;
  final List<TestExecution> executions;
  final List<JiraIssue> issues;
}
