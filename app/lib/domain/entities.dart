/// Сущности для отображения. Не зависят от Flutter, HTTP и базы данных.
library;

/// Одна страница результатов + данные для навигации.
class Page<T> {
  const Page({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.totalItems,
    required this.totalPages,
  });

  final List<T> items;
  final int page;
  final int pageSize;
  final int totalItems;
  final int totalPages;

  bool get hasPrevious => page > 1;
  bool get hasNext => page < totalPages;
  bool get isEmpty => items.isEmpty;

  /// Номер первой строки на странице (для подписи «1–10 из 42»).
  int get firstItemNumber => isEmpty ? 0 : (page - 1) * pageSize + 1;

  /// Номер последней строки на странице.
  int get lastItemNumber => isEmpty ? 0 : firstItemNumber + items.length - 1;

  factory Page.empty({int pageSize = 10}) => Page<T>(
        items: <T>[],
        page: 1,
        pageSize: pageSize,
        totalItems: 0,
        totalPages: 0,
      );

  /// Пересчитывает totalPages, если источник данных его не передал.
  static int pagesFor(int totalItems, int pageSize) {
    if (totalItems <= 0 || pageSize <= 0) return 0;
    return (totalItems + pageSize - 1) ~/ pageSize;
  }
}

class TestCycleSummary {
  const TestCycleSummary({
    required this.id,
    required this.name,
    required this.runCount,
    required this.testCaseCount,
    required this.ownerName,
    this.createdOn,
  });

  final int id;
  final String name;
  final int runCount;
  final int testCaseCount;
  final String ownerName;
  final DateTime? createdOn;
}

class JiraIssueRef {
  const JiraIssueRef({
    required this.key,
    required this.type,
    required this.summary,
  });

  final String key;
  final String type;
  final String summary;
}

class TestCaseRow {
  const TestCaseRow({
    required this.id,
    required this.key,
    required this.name,
    required this.runCount,
    required this.cycleNames,
    required this.issues,
    this.createdOn,
  });

  final int id;
  final String key;
  final String name;
  final int runCount;

  /// Тест-сюиты, в которых участвует этот тест-кейс.
  final List<String> cycleNames;

  /// Связанные задачи Jira (Story / Task / Sub-task).
  final List<JiraIssueRef> issues;
  final DateTime? createdOn;
}

class TestStepLine {
  const TestStepLine({
    required this.testCaseId,
    required this.testCaseKey,
    required this.testCaseName,
    required this.stepIndex,
    this.description,
    this.expectedResult,
  });

  final int testCaseId;
  final String testCaseKey;
  final String testCaseName;
  final int stepIndex;
  final String? description;
  final String? expectedResult;
}

class TestCycleHeader {
  const TestCycleHeader({
    required this.id,
    required this.name,
    this.createdOn,
    this.ownerId,
    this.ownerName,
  });

  final int id;
  final String name;
  final DateTime? createdOn;
  final int? ownerId;
  final String? ownerName;
}

class TestCaseDetail {
  const TestCaseDetail({
    required this.id,
    required this.name,
    required this.cycleNames,
    required this.issues,
    this.runTimeMs,
    this.status,
  });

  final int id;
  final String name;

  /// null означает «время прогона не найдено».
  final int? runTimeMs;

  /// null означает «статус не найден».
  final String? status;
  final List<String> cycleNames;
  final List<JiraIssueRef> issues;
}

class AuthorProfile {
  const AuthorProfile({
    required this.displayName,
    required this.frCreated,
    required this.taskCreated,
    required this.frCompleted,
    required this.taskCompleted,
  });

  final String displayName;
  final int frCreated;
  final int taskCreated;
  final int frCompleted;
  final int taskCompleted;
}
