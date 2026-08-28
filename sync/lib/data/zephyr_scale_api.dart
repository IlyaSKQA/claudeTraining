import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/api_exception.dart';
import '../core/json_utils.dart';
import '../domain/entities.dart';
import '../domain/sources.dart';

/// Zephyr Scale Cloud REST API v2 (https://api.zephyrscale.smartbear.com/v2).
/// Auth: Bearer JWT. JSON field names are isolated here on purpose — if you
/// are on Zephyr Squad or a different version, this is the only file to edit.
class ZephyrScaleApi implements ZephyrSource {
  ZephyrScaleApi({
    required this.baseUrl,
    required this.token,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final String token;
  final http.Client _client;

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      };

  /// Walks Zephyr's `{values, isLast, next}` pagination and yields every value.
  Future<List<Map<String, dynamic>>> _getAll(
    String path,
    Map<String, String> query,
  ) async {
    final out = <Map<String, dynamic>>[];
    var startAt = 0;
    const max = 100;
    while (true) {
      final uri = Uri.parse('$baseUrl/$path').replace(queryParameters: {
        ...query,
        'maxResults': '$max',
        'startAt': '$startAt',
      });
      final res = await _client.get(uri, headers: _headers);
      if (res.statusCode != 200) {
        throw ApiException('Zephyr request failed',
            statusCode: res.statusCode, url: uri.toString());
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final values = (body['values'] as List? ?? const [])
          .cast<Map<String, dynamic>>();
      out.addAll(values);
      final isLast = body['isLast'] == true || values.length < max;
      if (isLast) break;
      startAt += max;
    }
    return out;
  }

  @override
  Future<List<TestCycle>> fetchTestCycles(String projectKey) async {
    final rows = await _getAll('testcycles', {'projectKey': projectKey});
    return rows.map((j) {
      return TestCycle(
        zephyrId: parseString(readPath(j, ['id']))!,
        zephyrKey: parseString(readPath(j, ['key'])),
        name: parseString(readPath(j, ['name'])) ?? '(unnamed cycle)',
        projectKey: projectKey,
        ownerAccountId:
            parseString(readPath(j, ['owner.accountId', 'owner.self', 'ownerId'])),
        createdOn: parseDate(readPath(j, ['createdOn', 'createdDate'])),
      );
    }).toList();
  }

  @override
  Future<List<TestCase>> fetchTestCases(String projectKey) async {
    final rows = await _getAll('testcases', {'projectKey': projectKey});
    final cases = <TestCase>[];
    for (final j in rows) {
      final key = parseString(readPath(j, ['key']))!;
      final steps = await _fetchSteps(key);
      final issueIds = await _fetchLinkedIssueIds(key);
      cases.add(TestCase(
        zephyrId: parseString(readPath(j, ['id']))!,
        zephyrKey: key,
        name: parseString(readPath(j, ['name'])) ?? '(unnamed case)',
        projectKey: projectKey,
        ownerAccountId: parseString(readPath(j, ['owner.accountId', 'ownerId'])),
        createdOn: parseDate(readPath(j, ['createdOn', 'createdDate'])),
        estimatedTimeMs: parseInt(readPath(j, ['estimatedTime'])),
        statusName: parseString(readPath(j, ['status.name', 'statusName'])),
        steps: steps,
        linkedIssueIds: issueIds,
      ));
    }
    return cases;
  }

  Future<List<TestStep>> _fetchSteps(String testCaseKey) async {
    final rows = await _getAll('testcases/$testCaseKey/teststeps', const {});
    var index = 0;
    return rows.map((j) {
      index++;
      return TestStep(
        stepIndex: index,
        description: parseString(readPath(j, ['inline.description', 'description'])),
        expectedResult:
            parseString(readPath(j, ['inline.expectedResult', 'expectedResult'])),
      );
    }).toList();
  }

  /// Returns the numeric Jira issue ids linked to a test case.
  Future<List<String>> _fetchLinkedIssueIds(String testCaseKey) async {
    final uri = Uri.parse('$baseUrl/testcases/$testCaseKey/links');
    final res = await _client.get(uri, headers: _headers);
    if (res.statusCode != 200) return const [];
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final issues = (body['issues'] as List? ?? const []).cast<Map<String, dynamic>>();
    return issues
        .map((i) => parseString(readPath(i, ['issueId', 'target', 'id'])))
        .whereType<String>()
        .map((s) => s.split('/').last) // self-links end with the id
        .toList();
  }

  @override
  Future<List<TestExecution>> fetchTestExecutions(String projectKey) async {
    final rows = await _getAll('testexecutions', {'projectKey': projectKey});
    return rows.map((j) {
      return TestExecution(
        zephyrId: parseString(readPath(j, ['id']))!,
        testCaseKey: parseString(readPath(j, ['testCase.key', 'testCaseKey']))!,
        testCycleId: parseString(readPath(j, ['testCycle.id', 'testCycleId']))!,
        statusName:
            parseString(readPath(j, ['testExecutionStatus.name', 'status.name', 'statusName'])),
        executedOn: parseDate(readPath(j, ['executedOn', 'actualEndDate'])),
        executionTimeMs: parseInt(readPath(j, ['executionTime'])),
      );
    }).toList();
  }
}
