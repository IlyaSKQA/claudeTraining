/// Настройки, попадающие в приложение при сборке (--dart-define).
/// Значения формирует tool/bin/configure.dart из config/stack.json,
/// поэтому вручную здесь ничего править не нужно.
class AppConfig {
  /// fake | supabase | api
  static const String dataSource =
      String.fromEnvironment('DATA_SOURCE', defaultValue: 'fake');

  /// Сколько строк показывать на одной странице.
  static const int pageSize = int.fromEnvironment('PAGE_SIZE', defaultValue: 10);

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Адрес сервиса данных api/ (для локальной, Docker, Azure, Cloudflare базы).
  static const String apiBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:8080');
}
