import 'package:flutter/foundation.dart';

import '../../core/view_state.dart';
import '../../domain/entities.dart';

/// Базовый контроллер для экранов с постраничным выводом.
/// Хранит номер текущей страницы и умеет её менять.
abstract class PagedController<T> extends ChangeNotifier {
  PagedController({required this.pageSize, required this.emptyMessage});

  final int pageSize;
  final String emptyMessage;

  ViewState<Page<T>> state = ViewState.loading();
  int _page = 1;

  int get page => _page;

  /// Загружает конкретную страницу из источника данных.
  Future<Page<T>> fetch(int page);

  Future<void> load([int? page]) async {
    final target = page ?? _page;
    state = ViewState.loading();
    notifyListeners();
    try {
      final result = await fetch(target);
      _page = result.page;
      state = result.isEmpty
          ? ViewState.empty(emptyMessage)
          : ViewState.data(result);
    } catch (error) {
      state = ViewState.error('Не удалось загрузить данные: $error');
    }
    notifyListeners();
  }

  Future<void> goToPage(int page) => load(page);
}
