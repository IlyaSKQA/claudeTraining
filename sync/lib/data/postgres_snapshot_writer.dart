import 'package:postgres/postgres.dart';

import '../domain/entities.dart';
import '../domain/sources.dart';

/// Persists a full snapshot in a single transaction (full refresh).
/// Postgres specifics live ONLY here.
class PostgresSnapshotWriter implements SnapshotWriter {
  /// [ssl] должен быть true для облачных баз (Supabase, Azure)
  /// и false для локальной базы или базы в Docker.
  PostgresSnapshotWriter(
    this._endpoint, {
    bool ssl = true,
    ConnectionSettings? settings,
  }) : _settings = settings ??
            ConnectionSettings(
              sslMode: ssl ? SslMode.require : SslMode.disable,
            );

  final Endpoint _endpoint;
  final ConnectionSettings _settings;

  /// Builds an [Endpoint] from a postgres://user:pass@host:port/db URL.
  static Endpoint endpointFromUrl(String url) {
    final uri = Uri.parse(url);
    return Endpoint(
      host: uri.host,
      port: uri.hasPort ? uri.port : 5432,
      database: uri.pathSegments.isNotEmpty ? uri.pathSegments.first : 'postgres',
      username: Uri.decodeComponent(uri.userInfo.split(':').first),
      password: uri.userInfo.contains(':')
          ? Uri.decodeComponent(uri.userInfo.split(':').last)
          : null,
    );
  }

  @override
  Future<void> write(Snapshot s) async {
    final conn = await Connection.open(_endpoint, settings: _settings);
    try {
      await conn.runTx((tx) async {
        // Clean slate (children first to respect FKs).
        for (final t in const [
          'tc_issue_link',
          'test_execution',
          'test_step',
          'test_case',
          'test_cycle',
          'jira_issue',
          'app_user',
        ]) {
          await tx.execute('delete from $t');
        }

        final userId = <String, int>{};
        for (final u in s.users) {
          final r = await tx.execute(
            Sql.named('insert into app_user(jira_account_id, display_name, email) '
                'values (@a,@n,@e) returning id'),
            parameters: {'a': u.jiraAccountId, 'n': u.displayName, 'e': u.email},
          );
          userId[u.jiraAccountId] = r.first.first! as int;
        }

        final cycleId = <String, int>{};
        for (final c in s.cycles) {
          final r = await tx.execute(
            Sql.named('insert into test_cycle'
                '(zephyr_id, zephyr_key, name, project_key, owner_id, created_on) '
                'values (@z,@k,@n,@p,@o,@c) returning id'),
            parameters: {
              'z': c.zephyrId,
              'k': c.zephyrKey,
              'n': c.name,
              'p': c.projectKey,
              'o': userId[c.ownerAccountId],
              'c': c.createdOn,
            },
          );
          cycleId[c.zephyrId] = r.first.first! as int;
        }

        final caseIdByKey = <String, int>{};
        for (final tc in s.cases) {
          final r = await tx.execute(
            Sql.named('insert into test_case'
                '(zephyr_id, zephyr_key, name, project_key, owner_id, created_on, '
                ' estimated_time_ms, status_name) '
                'values (@z,@k,@n,@p,@o,@c,@e,@s) returning id'),
            parameters: {
              'z': tc.zephyrId,
              'k': tc.zephyrKey,
              'n': tc.name,
              'p': tc.projectKey,
              'o': userId[tc.ownerAccountId],
              'c': tc.createdOn,
              'e': tc.estimatedTimeMs,
              's': tc.statusName,
            },
          );
          final id = r.first.first! as int;
          caseIdByKey[tc.zephyrKey] = id;
          for (final step in tc.steps) {
            await tx.execute(
              Sql.named('insert into test_step'
                  '(test_case_id, step_index, description, expected_result) '
                  'values (@t,@i,@d,@x)'),
              parameters: {
                't': id,
                'i': step.stepIndex,
                'd': step.description,
                'x': step.expectedResult,
              },
            );
          }
        }

        final issueIdByJiraId = <String, int>{};
        for (final i in s.issues) {
          final r = await tx.execute(
            Sql.named('insert into jira_issue'
                '(jira_key, issue_type, summary, status, is_resolved, '
                ' reporter_id, assignee_id, resolved_on) '
                'values (@k,@t,@s,@st,@r,@rep,@asg,@res) returning id'),
            parameters: {
              'k': i.key,
              't': i.issueType,
              's': i.summary,
              'st': i.status,
              'r': i.isResolved,
              'rep': userId[i.reporter?.accountId],
              'asg': userId[i.assignee?.accountId],
              'res': i.resolvedOn,
            },
          );
          issueIdByJiraId[i.id] = r.first.first! as int;
        }

        for (final tc in s.cases) {
          final caseId = caseIdByKey[tc.zephyrKey];
          if (caseId == null) continue;
          for (final jiraId in tc.linkedIssueIds) {
            final issueId = issueIdByJiraId[jiraId];
            if (issueId == null) continue; // link points outside this project
            await tx.execute(
              Sql.named('insert into tc_issue_link(test_case_id, jira_issue_id) '
                  'values (@c,@i) on conflict do nothing'),
              parameters: {'c': caseId, 'i': issueId},
            );
          }
        }

        for (final e in s.executions) {
          final caseId = caseIdByKey[e.testCaseKey];
          final cyId = cycleId[e.testCycleId];
          if (caseId == null || cyId == null) continue;
          await tx.execute(
            Sql.named('insert into test_execution'
                '(zephyr_id, test_case_id, test_cycle_id, status_name, '
                ' executed_on, execution_time_ms) '
                'values (@z,@c,@y,@s,@o,@t)'),
            parameters: {
              'z': e.zephyrId,
              'c': caseId,
              'y': cyId,
              's': e.statusName,
              'o': e.executedOn,
              't': e.executionTimeMs,
            },
          );
        }
      });
    } finally {
      await conn.close();
    }
  }
}
