import '../domain/entities.dart';

/// Общие преобразования JSON-строк в сущности. Используется и Supabase-, и Api-
/// адаптером, чтобы правила разбора данных не дублировались.
class RowMapper {
  static DateTime? date(Object? value) {
    if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
    return null;
  }

  static int intOf(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse('${value ?? ''}') ?? 0;
  }

  static int? intOrNull(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toInt();
    return int.tryParse('$value');
  }

  static String stringOf(Object? value, {String fallback = ''}) {
    if (value == null) return fallback;
    final text = '$value';
    return text.isEmpty ? fallback : text;
  }

  static String? stringOrNull(Object? value) {
    if (value == null) return null;
    final text = '$value';
    return text.isEmpty ? null : text;
  }

  static List<String> stringList(Object? value) {
    if (value is List) {
      return value.where((e) => e != null).map((e) => '$e').toList();
    }
    return const <String>[];
  }

  /// Собирает список задач Jira из трёх параллельных массивов представления.
  static List<JiraIssueRef> issues(Map<String, dynamic> row) {
    final keys = stringList(row['issue_keys']);
    final types = stringList(row['issue_types']);
    final summaries = stringList(row['issue_summaries']);
    return <JiraIssueRef>[
      for (var i = 0; i < keys.length; i++)
        JiraIssueRef(
          key: keys[i],
          type: i < types.length ? types[i] : '',
          summary: i < summaries.length ? summaries[i] : '',
        ),
    ];
  }

  static TestCycleSummary cycleSummary(Map<String, dynamic> row) =>
      TestCycleSummary(
        id: intOf(row['id']),
        name: stringOf(row['name'], fallback: 'без названия'),
        runCount: intOf(row['run_count']),
        testCaseCount: intOf(row['test_case_count']),
        ownerName: stringOf(row['owner_name'], fallback: 'автор не найден'),
        createdOn: date(row['created_on']),
      );

  static TestCycleHeader cycleHeader(Map<String, dynamic> row, int fallbackId) =>
      TestCycleHeader(
        id: row['id'] == null ? fallbackId : intOf(row['id']),
        name: stringOf(row['name'], fallback: 'без названия'),
        createdOn: date(row['created_on']),
        ownerId: intOrNull(row['owner_id']),
        ownerName: stringOrNull(row['owner_name']),
      );

  static TestCaseRow caseRow(Map<String, dynamic> row) => TestCaseRow(
        id: intOf(row['test_case_id']),
        key: stringOf(row['test_case_key']),
        name: stringOf(row['test_case_name'], fallback: 'без названия'),
        runCount: intOf(row['run_count']),
        cycleNames: stringList(row['cycle_names']),
        issues: issues(row),
        createdOn: date(row['created_on']),
      );

  static TestStepLine stepLine(Map<String, dynamic> row) => TestStepLine(
        testCaseId: intOf(row['test_case_id']),
        testCaseKey: stringOf(row['test_case_key']),
        testCaseName: stringOf(row['test_case_name']),
        stepIndex: intOf(row['step_index']),
        description: stringOrNull(row['description']),
        expectedResult: stringOrNull(row['expected_result']),
      );

  static TestCaseDetail caseDetail(Map<String, dynamic> row, int fallbackId) =>
      TestCaseDetail(
        id: row['test_case_id'] == null
            ? fallbackId
            : intOf(row['test_case_id']),
        name: stringOf(row['name'], fallback: 'без названия'),
        runTimeMs: intOrNull(row['run_time_ms']),
        status: stringOrNull(row['status']),
        cycleNames: stringList(row['cycle_names']),
        issues: issues(row),
      );

  static AuthorProfile authorProfile(Map<String, dynamic> row) => AuthorProfile(
        displayName:
            stringOf(row['display_name'], fallback: 'автор не найден'),
        frCreated: intOf(row['fr_created']),
        taskCreated: intOf(row['task_created']),
        frCompleted: intOf(row['fr_completed']),
        taskCompleted: intOf(row['task_completed']),
      );
}
