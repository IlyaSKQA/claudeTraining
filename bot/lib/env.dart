import 'dart:io';

/// Читает key=value файл (generated/api.env). Переменные окружения имеют приоритет.
class Env {
  Env(this._values);

  final Map<String, String> _values;

  static Env load(String path) {
    final values = <String, String>{};
    final file = File(path);
    if (file.existsSync()) {
      for (final rawLine in file.readAsLinesSync()) {
        final line = rawLine.trim();
        if (line.isEmpty || line.startsWith('#')) continue;
        final index = line.indexOf('=');
        if (index <= 0) continue;
        values[line.substring(0, index).trim()] =
            line.substring(index + 1).trim();
      }
    }
    values.addAll(Platform.environment);
    return Env(values);
  }

  String require(String key) {
    final value = _values[key];
    if (value == null || value.isEmpty) {
      throw StateError('Не задан параметр $key. '
          'Запустите: dart tool/bin/configure.dart');
    }
    return value;
  }

  String get(String key, String fallback) {
    final value = _values[key];
    return (value == null || value.isEmpty) ? fallback : value;
  }

  int getInt(String key, int fallback) =>
      int.tryParse(_values[key] ?? '') ?? fallback;

  bool getBool(String key, bool fallback) {
    final value = _values[key]?.toLowerCase();
    if (value == null || value.isEmpty) return fallback;
    return value == 'true' || value == '1' || value == 'yes';
  }
}
