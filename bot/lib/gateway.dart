import 'api_client.dart';

/// Ядро бота: разбирает текстовую команду и возвращает готовый ответ.
/// Не зависит ни от Telegram, ни от Slack, ни от Teams — их адаптеры
/// просто передают сюда текст и отправляют результат обратно.
class BotGateway {
  BotGateway({required ApiClient api, required this.pageSize}) : _api = api;

  final ApiClient _api;
  final int pageSize;

  static const helpText = '''
Доступные команды:
  /suites [страница]        — список тест-сюитов
  /suite <номер> [страница] — тест-кейсы внутри сюита
  /steps <номер> [страница] — шаги тест-кейсов сюита
  /case <номер>             — карточка тест-кейса
  /author <номер>           — профиль автора
  /help                     — эта справка

Пример: /suites 2   (вторая страница списка)''';

  Future<String> handle(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty) return helpText;

    // Telegram присылает команды вида "/suites@MyBot" — отрезаем имя бота.
    final parts = text.split(RegExp(r'\s+'));
    final command = parts.first.split('@').first.toLowerCase();
    final rest = parts.skip(1).toList();

    try {
      switch (command) {
        case '/start':
        case '/help':
          return helpText;
        case '/suites':
          return _suites(_argInt(rest, 0) ?? 1);
        case '/suite':
          final id = _argInt(rest, 0);
          if (id == null) return 'Укажите номер сюита. Пример: /suite 1';
          return _suiteCases(id, _argInt(rest, 1) ?? 1);
        case '/steps':
          final id = _argInt(rest, 0);
          if (id == null) return 'Укажите номер сюита. Пример: /steps 1';
          return _suiteSteps(id, _argInt(rest, 1) ?? 1);
        case '/case':
          final id = _argInt(rest, 0);
          if (id == null) return 'Укажите номер тест-кейса. Пример: /case 1';
          return _caseDetail(id);
        case '/author':
          final id = _argInt(rest, 0);
          if (id == null) return 'Укажите номер автора. Пример: /author 1';
          return _author(id);
        default:
          return 'Неизвестная команда "$command".\n\n$helpText';
      }
    } on ApiClientException catch (e) {
      if (e.statusCode == 404) {
        return 'Запись не найдена. Проверьте номер и попробуйте снова.';
      }
      return 'Сервис данных недоступен: ${e.message}\n'
          'Проверьте, что запущен api (dart run bin/server.dart).';
    } catch (e) {
      return 'Не удалось получить данные: $e';
    }
  }

  int? _argInt(List<String> args, int index) {
    if (index >= args.length) return null;
    return int.tryParse(args[index]);
  }

  String _footer(Map<String, dynamic> body, String commandHint) {
    final page = body['page'] ?? 1;
    final totalPages = body['totalPages'] ?? 0;
    final totalItems = body['totalItems'] ?? 0;
    if (totalPages == 0) return '';
    final more = (page as int) < (totalPages as int)
        ? '\nСледующая страница: $commandHint ${page + 1}'
        : '';
    return '\n— страница $page из $totalPages (всего $totalItems)$more';
  }

  List<Map<String, dynamic>> _items(Map<String, dynamic> body) {
    final items = body['items'];
    if (items is List) return items.whereType<Map<String, dynamic>>().toList();
    return const [];
  }

  String _list(Object? value, {String ifEmpty = 'нет'}) {
    if (value is List && value.isNotEmpty) return value.join(', ');
    return ifEmpty;
  }

  Future<String> _suites(int page) async {
    final body = await _api.getJson('/api/cycles',
        query: {'page': '$page', 'pageSize': '$pageSize'});
    final items = _items(body);
    if (items.isEmpty) return 'Тест-сюиты не найдены.';
    final lines = items.map((row) =>
        '#${row['id']} ${row['name']} — прогонов: ${row['run_count']}, '
        'тест-кейсов: ${row['test_case_count']}');
    return 'ТЕСТ-СЮИТЫ\n${lines.join('\n')}'
        '${_footer(body, '/suites')}'
        '\nПодробнее: /suite <номер>';
  }

  Future<String> _suiteCases(int cycleId, int page) async {
    final header = await _api.getJson('/api/cycles/$cycleId');
    final body = await _api.getJson('/api/cycles/$cycleId/cases',
        query: {'page': '$page', 'pageSize': '$pageSize'});
    final items = _items(body);
    final title = 'СЮИТ #$cycleId ${header['name'] ?? ''}\n'
        'Автор: ${header['owner_name'] ?? 'не найден'}\n'
        'Создан: ${header['created_on'] ?? 'не найдено'}\n';
    if (items.isEmpty) return '$title\nТест-кейсы не найдены.';
    final lines = items.map((row) =>
        '#${row['test_case_id']} ${row['test_case_name']} '
        '(прогонов: ${row['run_count']})\n'
        '   сюиты: ${_list(row['cycle_names'])}\n'
        '   задачи Jira: ${_list(row['issue_keys'], ifEmpty: 'связи не найдены')}');
    return '$title\nТЕСТ-КЕЙСЫ\n${lines.join('\n')}'
        '${_footer(body, '/suite $cycleId')}';
  }

  Future<String> _suiteSteps(int cycleId, int page) async {
    final body = await _api.getJson('/api/cycles/$cycleId/steps',
        query: {'page': '$page', 'pageSize': '$pageSize'});
    final items = _items(body);
    if (items.isEmpty) return 'Шаги не найдены.';
    final lines = items.map((row) =>
        '${row['test_case_key']} шаг ${row['step_index']}: '
        '${row['description'] ?? ''} → ${row['expected_result'] ?? ''}');
    return 'ШАГИ (сюит #$cycleId)\n${lines.join('\n')}'
        '${_footer(body, '/steps $cycleId')}';
  }

  Future<String> _caseDetail(int testCaseId) async {
    final row = await _api.getJson('/api/cases/$testCaseId');
    final runTime = row['run_time_ms'];
    return 'ТЕСТ-КЕЙС #$testCaseId\n'
        'Название: ${row['name'] ?? 'не найдено'}\n'
        'Время прогона: ${runTime == null ? 'не найдено' : '$runTime мс'}\n'
        'Статус: ${row['status'] ?? 'не найден'}\n'
        'Входит в сюиты: ${_list(row['cycle_names'])}\n'
        'Задачи Jira: ${_list(row['issue_keys'], ifEmpty: 'связи не найдены')}';
  }

  Future<String> _author(int ownerId) async {
    final row = await _api.getJson('/api/authors/$ownerId');
    return 'АВТОР: ${row['display_name'] ?? 'не найден'}\n'
        'Feature requests создано: ${row['fr_created'] ?? 0}\n'
        'Feature requests завершено: ${row['fr_completed'] ?? 0}\n'
        'Task cards создано: ${row['task_created'] ?? 0}\n'
        'Task cards завершено: ${row['task_completed'] ?? 0}';
  }
}
