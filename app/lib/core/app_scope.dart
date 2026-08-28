import 'package:flutter/widgets.dart';

import '../domain/repository.dart';

/// Tiny dependency-injection seam: exposes the chosen repository to the tree
/// without pulling in a state-management package.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.repository, required super.child});

  final TraceabilityRepository repository;

  static TraceabilityRepository of(BuildContext context) {
    // getInheritedWidgetOfExactType (not dependOn...) so this is safe to call
    // from State.initState. The repository is set once and never changes, so
    // we don't need to subscribe to updates.
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in widget tree');
    return scope!.repository;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      oldWidget.repository != repository;
}
