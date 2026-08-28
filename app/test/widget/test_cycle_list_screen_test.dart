import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zephyr_traceability_app/core/app_scope.dart';
import 'package:zephyr_traceability_app/data/fake_traceability_repository.dart';
import 'package:zephyr_traceability_app/view/screens/test_cycle_list_screen.dart';

void main() {
  Widget wrap() => AppScope(
        repository: FakeTraceabilityRepository(),
        child: const MaterialApp(home: TestCycleListScreen()),
      );

  testWidgets('показывает список сюитов после загрузки', (tester) async {
    await tester.pumpWidget(wrap());

    // Первый кадр — индикатор загрузки.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text('Regression Suite'), findsOneWidget);
    expect(find.text('Smoke Suite'), findsOneWidget);
  });

  testWidgets('показывает панель постраничной навигации', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.textContaining('страница 1 из 3'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
  });

  testWidgets('переход на вторую страницу меняет содержимое', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pumpAndSettle();

    expect(find.textContaining('страница 2 из 3'), findsOneWidget);
    expect(find.text('Regression Suite'), findsNothing);
  });

  testWidgets('на первой странице кнопка «назад» отключена', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    final backButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.chevron_left),
    );
    expect(backButton.onPressed, isNull);
  });
}
