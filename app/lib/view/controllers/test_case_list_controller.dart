import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import 'paged_controller.dart';

class TestCaseListController extends PagedController<TestCaseRow> {
  TestCaseListController(
    this._getTestCases, {
    required this.cycleId,
    required super.pageSize,
  }) : super(emptyMessage: 'Тест-кейсы не найдены.');

  final GetTestCases _getTestCases;
  final int cycleId;

  @override
  Future<Page<TestCaseRow>> fetch(int page) =>
      _getTestCases(cycleId, page: page, pageSize: pageSize);
}
