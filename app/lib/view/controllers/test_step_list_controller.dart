import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import 'paged_controller.dart';

class TestStepListController extends PagedController<TestStepLine> {
  TestStepListController(
    this._getTestSteps, {
    required this.cycleId,
    required super.pageSize,
  }) : super(emptyMessage: 'Шаги тест-кейсов не найдены.');

  final GetTestSteps _getTestSteps;
  final int cycleId;

  @override
  Future<Page<TestStepLine>> fetch(int page) =>
      _getTestSteps(cycleId, page: page, pageSize: pageSize);
}
