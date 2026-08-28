import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../controllers/test_case_detail_controller.dart';
import '../widgets/async_view.dart';
import '../widgets/ui_helpers.dart';

/// Экран 3: карточка одного тест-кейса.
class TestCaseDetailScreen extends StatefulWidget {
  const TestCaseDetailScreen({super.key, required this.testCaseId});

  final int testCaseId;

  @override
  State<TestCaseDetailScreen> createState() => _TestCaseDetailScreenState();
}

class _TestCaseDetailScreenState extends State<TestCaseDetailScreen> {
  late final TestCaseDetailController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        TestCaseDetailController(GetTestCaseDetail(AppScope.of(context)));
    _controller.load(widget.testCaseId);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Тест-кейс')),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => AsyncView<TestCaseDetail>(
          state: _controller.state,
          builder: (testCase) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                valueOrNotFound(testCase.name, 'Название'),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              LabeledField(
                label: 'Время прогона',
                value: formatDuration(testCase.runTimeMs),
              ),
              LabeledField(
                label: 'Статус',
                value: valueOrNotFound(testCase.status, 'Статус'),
              ),
              const SizedBox(height: 16),
              Text(
                'Входит в тест-сюиты (рабочие элементы)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (testCase.cycleNames.isEmpty)
                const EmptyHint('Рабочие элементы не найдены')
              else
                for (final name in testCase.cycleNames) Text('• $name'),
              const SizedBox(height: 16),
              Text(
                'Связанные задачи Jira',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (testCase.issues.isEmpty)
                const EmptyHint('Связанные задачи не найдены')
              else
                for (final issue in testCase.issues)
                  Text('• ${issue.key} (${issue.type}) — ${issue.summary}'),
            ],
          ),
        ),
      ),
    );
  }
}
