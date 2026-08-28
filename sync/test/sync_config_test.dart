import 'package:test/test.dart';
import 'package:zephyr_sync/core/sync_config.dart';

void main() {
  group('SyncConfig', () {
    test('переменные окружения имеют приоритет и заполняют все поля', () {
      final config = SyncConfig.fromEnv(
        env: const {
          'ZEPHYR_TOKEN': 'z-token',
          'JIRA_BASE_URL': 'https://x.atlassian.net',
          'JIRA_EMAIL': 'a@b.c',
          'JIRA_TOKEN': 'j-token',
          'PROJECT_KEY': 'PROJ',
          'DATABASE_URL': 'postgres://u:p@h:5432/d',
        },
        envFilePath: 'нет-такого-файла.env',
      );

      expect(config.zephyrToken, 'z-token');
      expect(config.projectKey, 'PROJ');
      // Значение по умолчанию подставляется, если не задано.
      expect(config.zephyrBaseUrl, contains('zephyrscale'));
      // По умолчанию SSL включён (безопасный вариант для облачных баз).
      expect(config.databaseSsl, isTrue);
    });

    test('DATABASE_SSL=false отключает SSL для локальной базы', () {
      final config = SyncConfig.fromEnv(
        env: const {
          'ZEPHYR_TOKEN': 'z',
          'JIRA_BASE_URL': 'https://x.atlassian.net',
          'JIRA_EMAIL': 'a@b.c',
          'JIRA_TOKEN': 'j',
          'PROJECT_KEY': 'PROJ',
          'DATABASE_URL': 'postgres://u:p@h:5432/d',
          'DATABASE_SSL': 'false',
        },
        envFilePath: 'нет-такого-файла.env',
      );
      expect(config.databaseSsl, isFalse);
    });

    test('при отсутствии обязательного параметра даёт понятную подсказку', () {
      expect(
        () => SyncConfig.fromEnv(
          env: const {'ZEPHYR_TOKEN': 'z'},
          envFilePath: 'нет-такого-файла.env',
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('configure.dart'),
          ),
        ),
      );
    });
  });
}
