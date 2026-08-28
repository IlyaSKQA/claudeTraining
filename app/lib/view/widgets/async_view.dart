import 'package:flutter/material.dart';

import '../../core/view_state.dart';
import 'ui_helpers.dart';

/// Единообразно отображает четыре состояния загрузки данных.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.state, required this.builder});

  final ViewState<T> state;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    switch (state.status) {
      case ViewStatus.loading:
        return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        );
      case ViewStatus.error:
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            state.message ?? 'Произошла ошибка.',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        );
      case ViewStatus.empty:
        return Padding(
          padding: const EdgeInsets.all(16),
          child: EmptyHint(state.message ?? 'Данных нет.'),
        );
      case ViewStatus.data:
        return builder(state.data as T);
    }
  }
}
