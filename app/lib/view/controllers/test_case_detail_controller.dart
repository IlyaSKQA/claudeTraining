import 'package:flutter/foundation.dart';

import '../../core/view_state.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';

class TestCaseDetailController extends ChangeNotifier {
  TestCaseDetailController(this._getDetail);

  final GetTestCaseDetail _getDetail;

  ViewState<TestCaseDetail> state = ViewState.loading();

  Future<void> load(int testCaseId) async {
    state = ViewState.loading();
    notifyListeners();
    try {
      state = ViewState.data(await _getDetail(testCaseId));
    } catch (error) {
      state = ViewState.error('Не удалось загрузить тест-кейс: $error');
    }
    notifyListeners();
  }
}
