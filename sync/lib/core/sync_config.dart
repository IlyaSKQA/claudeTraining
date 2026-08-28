import 'dart:io';

/// Настройки синхронизации. Берутся из generated/sync.env
/// (его создаёт tool/bin/configure.dart), переменные окружения имеют приоритет.
class SyncConfig {
  SyncConfig({
    required this.zephyrBaseUrl,
    required this.zephyrToken,
    required this.jiraBaseUrl,
    required this.jiraEmail,
    required this.jiraToken,
    required this.projectKey,
    required this.databaseUrl,
    required this.databaseSsl,
  });

  final String zephyrBaseUrl;
  final String zephyrToken;
  final String jiraBaseUrl;
  final String jiraEmail;
  final String jiraToken;
  final String projectKey;
  final String databaseUrl;

  /// true для облачных баз (Supabase, Azure), false для локальной и Docker.
  final bool databaseSsl;

  /// Читает файл вида KEY=value, пропуская комментарии и пустые строки.
  static Map<String, String> readEnvFile(String path) {
    final values = <String, String>{};
    final file = File(path);
    if (!file.existsSync()) return values;
    for (final rawLine in file.readAsLinesSync()) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final index = line.indexOf('=');
      if (index <= 0) continue;
      values[line.substring(0, index).trim()] = line.substring(index + 1).trim();
    }
    return values;
  }

  factory SyncConfig.fromEnv({
    Map<String, String>? env,
    String envFilePath = '../generated/sync.env',
  }) {
    final values = <String, String>{
      ...readEnvFile(envFilePath),
      ...(env ?? Platform.environment),
    };

    String require(String key) {
      final value = values[key];
      if (value == null || value.isEmpty) {
        throw StateError(
          'Не задан параметр $key.\n'
          'Заполните config/stack.json (раздел "sync") и выполните:\n'
          '  dart tool/bin/configure.dart',
        );
      }
      return value;
    }

    String optional(String key, String fallback) {
      final value = values[key];
      return (value == null || value.isEmpty) ? fallback : value;
    }

    return SyncConfig(
      zephyrBaseUrl: optional(
        'ZEPHYR_BASE_URL',
        'https://api.zephyrscale.smartbear.com/v2',
      ),
      zephyrToken: require('ZEPHYR_TOKEN'),
      jiraBaseUrl: require('JIRA_BASE_URL'),
      jiraEmail: require('JIRA_EMAIL'),
      jiraToken: require('JIRA_TOKEN'),
      projectKey: require('PROJECT_KEY'),
      databaseUrl: require('DATABASE_URL'),
      databaseSsl: optional('DATABASE_SSL', 'true').toLowerCase() == 'true',
    );
  }
}
