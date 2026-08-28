import 'package:flutter_test/flutter_test.dart';
import 'package:zephyr_traceability_app/data/fake_traceability_repository.dart';

void main() {
  final repo = FakeTraceabilityRepository();

  test('список сюитов выдаётся постранично', () async {
    final first = await repo.getTestCycles(page: 1, pageSize: 10);
    expect(first.items, hasLength(10));
    expect(first.totalItems, 23);
    expect(first.totalPages, 3);
    expect(first.items.first.name, 'Regression Suite');
    expect(first.hasPrevious, isFalse);
    expect(first.hasNext, isTrue);
  });

  test('последняя страница содержит остаток записей', () async {
    final last = await repo.getTestCycles(page: 3, pageSize: 10);
    expect(last.items, hasLength(3));
    expect(last.hasNext, isFalse);
    expect(last.page, 3);
  });

  test('слишком большой номер страницы не приводит к сбою', () async {
    final page = await repo.getTestCycles(page: 999, pageSize: 10);
    expect(page.page, 3);
    expect(page.items, isNotEmpty);
  });

  test('заголовок сюита содержит автора для перехода в профиль', () async {
    final header = await repo.getTestCycleHeader(1);
    expect(header.ownerName, 'Anna Author');
    expect(header.ownerId, 1);
  });

  test('тест-кейсы сюита содержат список сюитов и связи Jira', () async {
    final page = await repo.getTestCases(1, page: 1, pageSize: 10);
    final first = page.items.firstWhere((row) => row.id == 1);
    expect(first.cycleNames, containsAll(['Regression Suite', 'Smoke Suite']));
    expect(first.issues, hasLength(2));

    final orphan = page.items.firstWhere((row) => row.id == 3);
    expect(orphan.issues, isEmpty);
  });

  test('шаги выдаются в исходном порядке', () async {
    final page = await repo.getTestSteps(1, page: 1, pageSize: 10);
    expect(page.items.first.stepIndex, 1);
    expect(page.items, isNotEmpty);
  });

  test('у осиротевшего тест-кейса нет времени прогона и связей', () async {
    final detail = await repo.getTestCaseDetail(3);
    expect(detail.runTimeMs, isNull);
    expect(detail.issues, isEmpty);
  });

  test('профиль автора отдаёт четыре показателя', () async {
    final profile = await repo.getAuthorProfile(1);
    expect(profile.frCreated, 2);
    expect(profile.frCompleted, 1);
    expect(profile.taskCreated, 1);
    expect(profile.taskCompleted, 0);
  });

  test('несуществующий сюит даёт понятную ошибку', () async {
    expect(() => repo.getTestCycleHeader(9999), throwsA(isA<Exception>()));
  });
}
