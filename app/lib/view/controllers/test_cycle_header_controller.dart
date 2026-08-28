import 'package:flutter/foundation.dart';

import '../../core/view_state.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';

class TestCycleHeaderController extends ChangeNotifier {
  TestCycleHeaderController(this._getHeader);

  final GetTestCycleHeader _getHeader;

  ViewState<TestCycleHeader> state = ViewState.loading();

  Future<void> load(int cycleId) async {
    state = ViewState.loading();
    notifyListeners();
    try {
      state = ViewState.data(await _getHeader(cycleId));
    } catch (error) {
      state = ViewState.error('Не удалось загрузить тест-сюит: $error');
    }
    notifyListeners();
  }
}
