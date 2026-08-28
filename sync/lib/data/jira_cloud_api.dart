import 'dart:convert';
import 'package:http/http.dart' as http;

import '../core/api_exception.dart';
import '../core/json_utils.dart';
import '../domain/entities.dart';
import '../domain/sources.dart';

/// Jira Cloud REST API v3. Auth: HTTP Basic with email + API token.
///
/// Uses the current **Enhanced JQL search** endpoint `/rest/api/3/search/jql`.
/// The legacy `/rest/api/3/search` (startAt/total pagination) was removed from
/// Jira Cloud in 2025, so this client uses cursor pagination via `nextPageToken`
/// and never relies on a `total` field.
class JiraCloudApi implements JiraSource {
  JiraCloudApi({
    required this.baseUrl, // https://your-domain.atlassian.net
    required this.email,
    required this.token,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final String email;
  final String token;
  final http.Client _client;

  Map<String, String> get _headers {
    final basic = base64Encode(utf8.encode('$email:$token'));
    return {'Authorization': 'Basic $basic', 'Accept': 'application/json'};
  }

  @override
  Future<List<JiraIssue>> fetchIssues(String projectKey) async {
    final out = <JiraIssue>[];
    const max = 100;
    const fields = 'summary,issuetype,status,reporter,assignee,resolutiondate';
    String? nextPageToken;

    while (true) {
      final uri = Uri.parse('$baseUrl/rest/api/3/search/jql').replace(queryParameters: {
        'jql': 'project=$projectKey order by created asc',
        'fields': fields,
        'maxResults': '$max',
        if (nextPageToken != null) 'nextPageToken': nextPageToken,
      });
      final res = await _client.get(uri, headers: _headers);
      if (res.statusCode != 200) {
        throw ApiException('Jira request failed',
            statusCode: res.statusCode, url: uri.toString());
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final issues = (body['issues'] as List? ?? const []).cast<Map<String, dynamic>>();
      out.addAll(issues.map(_toIssue));

      nextPageToken = parseString(body['nextPageToken']);
      final isLast = body['isLast'] == true;
      if (issues.isEmpty || nextPageToken == null || isLast) break;
    }
    return out;
  }

  JiraIssue _toIssue(Map<String, dynamic> j) {
    final f = (j['fields'] as Map<String, dynamic>? ?? const {});
    final categoryKey =
        parseString(readPath(f, ['status.statusCategory.key']))?.toLowerCase();
    final resolvedOn = parseDate(f['resolutiondate']);
    return JiraIssue(
      id: parseString(j['id'])!,
      key: parseString(j['key'])!,
      issueType: parseString(readPath(f, ['issuetype.name'])) ?? 'Unknown',
      summary: parseString(f['summary']),
      status: parseString(readPath(f, ['status.name'])),
      isResolved: categoryKey == 'done' || resolvedOn != null,
      reporter: _toUser(f['reporter']),
      assignee: _toUser(f['assignee']),
      resolvedOn: resolvedOn,
    );
  }

  JiraUserRef? _toUser(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final accountId = parseString(raw['accountId']);
    if (accountId == null) return null;
    return JiraUserRef(
      accountId: accountId,
      displayName: parseString(raw['displayName']),
      email: parseString(raw['emailAddress']),
    );
  }
}
