import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import 'paged_controller.dart';

class TestCycleListController extends PagedController<TestCycleSummary> {
  TestCycleListController(this._getTestCycles, {required super.pageSize})
      : super(emptyMessage: 'Тест-сюиты не найдены.');

  final GetTestCycles _getTestCycles;

  @override
  Future<Page<TestCycleSummary>> fetch(int page) =>
      _getTestCycles(page: page, pageSize: pageSize);
}
