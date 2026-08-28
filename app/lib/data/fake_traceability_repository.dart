import '../domain/entities.dart';
import '../domain/repository.dart';

/// Демонстрационные данные в памяти: приложение работает без базы и без сети.
/// Данных намеренно много (23 сюита), чтобы была видна работа постраничного
/// интерфейса, и есть «осиротевший» тест-кейс без связей — для проверки
/// сообщений о ненайденных элементах.
class FakeTraceabilityRepository implements TraceabilityRepository {
  FakeTraceabilityRepository() {
    _cycles = _buildCycles();
    _casesByCycle = _buildCases();
    _stepsByCycle = _buildSteps();
  }

  late final List<TestCycleSummary> _cycles;
  late final Map<int, List<TestCaseRow>> _casesByCycle;
  late final Map<int, List<TestStepLine>> _stepsByCycle;

  static const _issue100 = JiraIssueRef(
    key: 'PROJ-100',
    type: 'Story',
    summary: 'User authentication epic',
  );
  static const _issue101 = JiraIssueRef(
    key: 'PROJ-101',
    type: 'Task',
    summary: 'Wire up login endpoint',
  );
  static const _issue102 = JiraIssueRef(
    key: 'PROJ-102',
    type: 'Sub-task',
    summary: 'Add password validation',
  );

  List<TestCycleSummary> _buildCycles() {
    final list = <TestCycleSummary>[
      TestCycleSummary(
        id: 1,
        name: 'Regression Suite',
        runCount: 3,
        testCaseCount: 3,
        ownerName: 'Anna Author',
        createdOn: DateTime.utc(2026, 1, 10, 9),
      ),
      TestCycleSummary(
        id: 2,
        name: 'Smoke Suite',
        runCount: 1,
        testCaseCount: 1,
        ownerName: 'Bret Builder',
        createdOn: DateTime.utc(2026, 2, 1, 9),
      ),
    ];
    // Заполнители, чтобы список занимал несколько страниц.
    for (var i = 3; i <= 23; i++) {
      list.add(TestCycleSummary(
        id: i,
        name: 'Release Suite ${i - 2}',
        runCount: i % 5,
        testCaseCount: 2,
        ownerName: i.isEven ? 'Anna Author' : 'Bret Builder',
        createdOn: DateTime.utc(2026, 3, (i % 28) + 1, 9),
      ));
    }
    return list;
  }

  Map<int, List<TestCaseRow>> _buildCases() {
    final map = <int, List<TestCaseRow>>{
      1: <TestCaseRow>[
        TestCaseRow(
          id: 1,
          key: 'PROJ-T1',
          name: 'Login with valid credentials',
          runCount: 2,
          cycleNames: const ['Regression Suite', 'Smoke Suite'],
          issues: const [_issue100, _issue101],
          createdOn: DateTime.utc(2026, 1, 5, 10),
        ),
        TestCaseRow(
          id: 2,
          key: 'PROJ-T2',
          name: 'Login with invalid password',
          runCount: 1,
          cycleNames: const ['Regression Suite'],
          issues: const [_issue102],
          createdOn: DateTime.utc(2026, 1, 6, 10),
        ),
        TestCaseRow(
          id: 3,
          key: 'PROJ-T3',
          name: 'Orphaned case (links lost)',
          runCount: 1,
          cycleNames: const ['Regression Suite'],
          issues: const [], // связи потеряны при миграции
          createdOn: DateTime.utc(2026, 1, 7, 10),
        ),
      ],
      2: <TestCaseRow>[
        TestCaseRow(
          id: 1,
          key: 'PROJ-T1',
          name: 'Login with valid credentials',
          runCount: 2,
          cycleNames: const ['Regression Suite', 'Smoke Suite'],
          issues: const [_issue100, _issue101],
          createdOn: DateTime.utc(2026, 1, 5, 10),
        ),
      ],
    };
    for (var cycleId = 3; cycleId <= 23; cycleId++) {
      map[cycleId] = <TestCaseRow>[
        TestCaseRow(
          id: 100 + cycleId,
          key: 'PROJ-T${100 + cycleId}',
          name: 'Smoke check ${cycleId - 2}',
          runCount: 1,
          cycleNames: ['Release Suite ${cycleId - 2}'],
          issues: const [_issue100],
          createdOn: DateTime.utc(2026, 3, (cycleId % 28) + 1, 10),
        ),
        TestCaseRow(
          id: 200 + cycleId,
          key: 'PROJ-T${200 + cycleId}',
          name: 'Regression check ${cycleId - 2}',
          runCount: 0,
          cycleNames: ['Release Suite ${cycleId - 2}'],
          issues: const [],
          createdOn: DateTime.utc(2026, 3, (cycleId % 28) + 1, 11),
        ),
      ];
    }
    return map;
  }

  Map<int, List<TestStepLine>> _buildSteps() {
    final map = <int, List<TestStepLine>>{
      1: const <TestStepLine>[
        TestStepLine(
          testCaseId: 1,
          testCaseKey: 'PROJ-T1',
          testCaseName: 'Login with valid credentials',
          stepIndex: 1,
          description: 'Открыть страницу входа',
          expectedResult: 'Форма входа отображается',
        ),
        TestStepLine(
          testCaseId: 1,
          testCaseKey: 'PROJ-T1',
          testCaseName: 'Login with valid credentials',
          stepIndex: 2,
          description: 'Ввести корректные почту и пароль',
          expectedResult: 'Поля принимают ввод',
        ),
        TestStepLine(
          testCaseId: 1,
          testCaseKey: 'PROJ-T1',
          testCaseName: 'Login with valid credentials',
          stepIndex: 3,
          description: 'Нажать «Войти»',
          expectedResult: 'Открывается рабочий стол',
        ),
        TestStepLine(
          testCaseId: 2,
          testCaseKey: 'PROJ-T2',
          testCaseName: 'Login with invalid password',
          stepIndex: 1,
          description: 'Ввести неверный пароль',
          expectedResult: 'Показана ошибка',
        ),
        TestStepLine(
          testCaseId: 3,
          testCaseKey: 'PROJ-T3',
          testCaseName: 'Orphaned case (links lost)',
          stepIndex: 1,
          description: 'Открыть страницу входа',
          expectedResult: 'Форма входа отображается',
        ),
      ],
      2: const <TestStepLine>[
        TestStepLine(
          testCaseId: 1,
          testCaseKey: 'PROJ-T1',
          testCaseName: 'Login with valid credentials',
          stepIndex: 1,
          description: 'Открыть страницу входа',
          expectedResult: 'Форма входа отображается',
        ),
      ],
    };
    for (var cycleId = 3; cycleId <= 23; cycleId++) {
      map[cycleId] = <TestStepLine>[
        TestStepLine(
          testCaseId: 100 + cycleId,
          testCaseKey: 'PROJ-T${100 + cycleId}',
          testCaseName: 'Smoke check ${cycleId - 2}',
          stepIndex: 1,
          description: 'Открыть приложение',
          expectedResult: 'Главный экран отображается',
        ),
      ];
    }
    return map;
  }

  /// Универсальная нарезка списка на страницы.
  Page<T> _slice<T>(List<T> all, int page, int pageSize) {
    final totalPages = Page.pagesFor(all.length, pageSize);
    final safePage = totalPages == 0 ? 1 : page.clamp(1, totalPages);
    final start = (safePage - 1) * pageSize;
    final end = (start + pageSize) > all.length ? all.length : start + pageSize;
    return Page<T>(
      items: start >= all.length ? <T>[] : all.sublist(start, end),
      page: safePage,
      pageSize: pageSize,
      totalItems: all.length,
      totalPages: totalPages,
    );
  }

  @override
  Future<Page<TestCycleSummary>> getTestCycles({
    required int page,
    required int pageSize,
  }) async =>
      _slice(_cycles, page, pageSize);

  @override
  Future<TestCycleHeader> getTestCycleHeader(int cycleId) async {
    final cycle = _cycles.where((c) => c.id == cycleId).toList();
    if (cycle.isEmpty) {
      throw Exception('Тест-сюит $cycleId не найден.');
    }
    return TestCycleHeader(
      id: cycle.first.id,
      name: cycle.first.name,
      createdOn: cycle.first.createdOn,
      ownerId: cycle.first.ownerName == 'Anna Author' ? 1 : 2,
      ownerName: cycle.first.ownerName,
    );
  }

  @override
  Future<Page<TestCaseRow>> getTestCases(
    int cycleId, {
    required int page,
    required int pageSize,
  }) async =>
      _slice(_casesByCycle[cycleId] ?? const <TestCaseRow>[], page, pageSize);

  @override
  Future<Page<TestStepLine>> getTestSteps(
    int cycleId, {
    required int page,
    required int pageSize,
  }) async =>
      _slice(_stepsByCycle[cycleId] ?? const <TestStepLine>[], page, pageSize);

  @override
  Future<TestCaseDetail> getTestCaseDetail(int testCaseId) async {
    switch (testCaseId) {
      case 1:
        return const TestCaseDetail(
          id: 1,
          name: 'Login with valid credentials',
          runTimeMs: 120000,
          status: 'Passed',
          cycleNames: ['Regression Suite', 'Smoke Suite'],
          issues: [_issue100, _issue101],
        );
      case 2:
        return const TestCaseDetail(
          id: 2,
          name: 'Login with invalid password',
          runTimeMs: 90000,
          status: 'Failed',
          cycleNames: ['Regression Suite'],
          issues: [_issue102],
        );
      case 3:
        // Нет времени прогона и нет связей — проверка сообщений «не найдено».
        return const TestCaseDetail(
          id: 3,
          name: 'Orphaned case (links lost)',
          runTimeMs: null,
          status: 'Blocked',
          cycleNames: ['Regression Suite'],
          issues: [],
        );
      default:
        return TestCaseDetail(
          id: testCaseId,
          name: 'Демонстрационный тест-кейс $testCaseId',
          runTimeMs: 60000,
          status: 'Passed',
          cycleNames: const ['Release Suite'],
          issues: const [_issue100],
        );
    }
  }

  @override
  Future<AuthorProfile> getAuthorProfile(int ownerId) async {
    if (ownerId == 2) {
      return const AuthorProfile(
        displayName: 'Bret Builder',
        frCreated: 0,
        taskCreated: 1,
        frCompleted: 0,
        taskCompleted: 1,
      );
    }
    return const AuthorProfile(
      displayName: 'Anna Author',
      frCreated: 2,
      taskCreated: 1,
      frCompleted: 1,
      taskCompleted: 0,
    );
  }
}
