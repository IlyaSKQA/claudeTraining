import 'package:flutter_test/flutter_test.dart';
import 'package:zephyr_traceability_app/core/view_state.dart';
import 'package:zephyr_traceability_app/data/fake_traceability_repository.dart';
import 'package:zephyr_traceability_app/domain/entities.dart';
import 'package:zephyr_traceability_app/domain/repository.dart';
import 'package:zephyr_traceability_app/domain/usecases.dart';
import 'package:zephyr_traceability_app/view/controllers/test_cycle_list_controller.dart';

class _EmptyRepo implements TraceabilityRepository {
  @override
  Future<Page<TestCycleSummary>> getTestCycles({
    required int page,
    required int pageSize,
  }) async =>
      Page<TestCycleSummary>.empty(pageSize: pageSize);

  @override
  Future<TestCycleHeader> getTestCycleHeader(int cycleId) =>
      throw UnimplementedError();

  @override
  Future<Page<TestCaseRow>> getTestCases(
    int cycleId, {
    required int page,
    required int pageSize,
  }) =>
      throw UnimplementedError();

  @override
  Future<Page<TestStepLine>> getTestSteps(
    int cycleId, {
    required int page,
    required int pageSize,
  }) =>
      throw UnimplementedError();

  @override
  Future<TestCaseDetail> getTestCaseDetail(int testCaseId) =>
      throw UnimplementedError();

  @override
  Future<AuthorProfile> getAuthorProfile(int ownerId) =>
      throw UnimplementedError();
}

class _FailingRepo extends _EmptyRepo {
  @override
  Future<Page<TestCycleSummary>> getTestCycles({
    required int page,
    required int pageSize,
  }) async =>
      throw Exception('база недоступна');
}

void main() {
  test('контроллер доходит до состояния с данными', () async {
    final controller = TestCycleListController(
      GetTestCycles(FakeTraceabilityRepository()),
      pageSize: 10,
    );
    await controller.load(1);
    expect(controller.state.status, ViewStatus.data);
    expect(controller.state.data!.items, hasLength(10));
  });

  test('переключение страницы меняет содержимое', () async {
    final controller = TestCycleListController(
      GetTestCycles(FakeTraceabilityRepository()),
      pageSize: 10,
    );
    await controller.load(1);
    final firstName = controller.state.data!.items.first.name;

    await controller.goToPage(2);
    expect(controller.page, 2);
    expect(controller.state.data!.items.first.name, isNot(firstName));
  });

  test('пустой источник даёт понятное сообщение', () async {
    final controller =
        TestCycleListController(GetTestCycles(_EmptyRepo()), pageSize: 10);
    await controller.load(1);
    expect(controller.state.status, ViewStatus.empty);
    expect(controller.state.message, 'Тест-сюиты не найдены.');
  });

  test('сбой источника не роняет экран, а показывает ошибку', () async {
    final controller =
        TestCycleListController(GetTestCycles(_FailingRepo()), pageSize: 10);
    await controller.load(1);
    expect(controller.state.status, ViewStatus.error);
    expect(controller.state.message, contains('база недоступна'));
  });
}
