import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:zephyr_sync/data/jira_cloud_api.dart';

void main() {
  test('JiraCloudApi parses issues and resolves status category', () async {
    final client = MockClient((req) async {
      expect(req.headers['Authorization'], startsWith('Basic '));
      return http.Response(
        jsonEncode({
          'issues': [
            {
              'id': '10100',
              'key': 'PROJ-100',
              'fields': {
                'summary': 'Auth epic',
                'issuetype': {'name': 'Story'},
                'status': {
                  'name': 'Done',
                  'statusCategory': {'key': 'done'}
                },
                'reporter': {'accountId': 'acc-1', 'displayName': 'Anna'},
                'assignee': null,
                'resolutiondate': '2026-01-20T00:00:00.000+0000',
              }
            }
          ],
        }),
        200,
      );
    });

    final api = JiraCloudApi(
        baseUrl: 'https://x.atlassian.net', email: 'e@x', token: 't', client: client);
    final issues = await api.fetchIssues('PROJ');

    expect(issues, hasLength(1));
    final i = issues.single;
    expect(i.key, 'PROJ-100');
    expect(i.issueType, 'Story');
    expect(i.isResolved, isTrue);
    expect(i.reporter?.displayName, 'Anna');
  });
}
