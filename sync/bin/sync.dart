import 'dart:io';

import 'package:zephyr_sync/core/sync_config.dart';
import 'package:zephyr_sync/data/jira_cloud_api.dart';
import 'package:zephyr_sync/data/postgres_snapshot_writer.dart';
import 'package:zephyr_sync/data/zephyr_scale_api.dart';
import 'package:zephyr_sync/domain/sync_use_case.dart';

/// Точка входа синхронизации: Zephyr + Jira -> база данных.
Future<void> main(List<String> args) async {
  final SyncConfig config;
  try {
    config = SyncConfig.fromEnv(
      envFilePath: args.isNotEmpty ? args.first : '../generated/sync.env',
    );
  } on StateError catch (e) {
    stderr.writeln('ОШИБКА НАСТРОЕК');
    stderr.writeln(e.message);
    exit(2);
  }

  final useCase = SyncUseCase(
    zephyr: ZephyrScaleApi(
      baseUrl: config.zephyrBaseUrl,
      token: config.zephyrToken,
    ),
    jira: JiraCloudApi(
      baseUrl: config.jiraBaseUrl,
      email: config.jiraEmail,
      token: config.jiraToken,
    ),
    writer: PostgresSnapshotWriter(
      PostgresSnapshotWriter.endpointFromUrl(config.databaseUrl),
      ssl: config.databaseSsl,
    ),
    log: (message) => stdout.writeln('[sync] $message'),
  );

  try {
    await useCase.run(config.projectKey);
  } catch (error) {
    stderr.writeln('');
    stderr.writeln('ОШИБКА СИНХРОНИЗАЦИИ: $error');
    stderr.writeln('');
    stderr.writeln('Что проверить:');
    stderr.writeln('  1) Токены Zephyr и Jira не истекли?');
    stderr.writeln('  2) Верен ли projectKey (ключ проекта в Jira)?');
    stderr.writeln('  3) Доступна ли база и созданы ли таблицы (db/schema.sql)?');
    exit(3);
  }
}
