import 'package:flutter/material.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../core/view_state.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../controllers/test_case_list_controller.dart';
import '../controllers/test_cycle_header_controller.dart';
import '../controllers/test_step_list_controller.dart';
import '../widgets/async_view.dart';
import '../widgets/pagination_bar.dart';
import '../widgets/ui_helpers.dart';
import 'author_profile_screen.dart';
import 'test_case_detail_screen.dart';

/// Экран 2: один тест-сюит. Тест-кейсы и шаги выводятся постранично
/// и переключаются независимо друг от друга.
class TestCycleDetailScreen extends StatefulWidget {
  const TestCycleDetailScreen({super.key, required this.cycleId});

  final int cycleId;

  @override
  State<TestCycleDetailScreen> createState() => _TestCycleDetailScreenState();
}

class _TestCycleDetailScreenState extends State<TestCycleDetailScreen> {
  late final TestCycleHeaderController _header;
  late final TestCaseListController _cases;
  late final TestStepListController _steps;

  @override
  void initState() {
    super.initState();
    final repository = AppScope.of(context);
    _header = TestCycleHeaderController(GetTestCycleHeader(repository));
    _cases = TestCaseListController(
      GetTestCases(repository),
      cycleId: widget.cycleId,
      pageSize: AppConfig.pageSize,
    );
    _steps = TestStepListController(
      GetTestSteps(repository),
      cycleId: widget.cycleId,
      pageSize: AppConfig.pageSize,
    );
    _header.load(widget.cycleId);
    _cases.load(1);
    _steps.load(1);
  }

  @override
  void dispose() {
    _header.dispose();
    _cases.dispose();
    _steps.dispose();
    super.dispose();
  }

  void _openCase(int testCaseId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TestCaseDetailScreen(testCaseId: testCaseId),
      ),
    );
  }

  void _openAuthor(int ownerId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuthorProfileScreen(ownerId: ownerId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Тест-сюит')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ListenableBuilder(
            listenable: _header,
            builder: (context, _) => AsyncView<TestCycleHeader>(
              state: _header.state,
              builder: (header) => _Header(
                header: header,
                onAuthorTap: _openAuthor,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text('Тест-кейсы', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ListenableBuilder(
            listenable: _cases,
            builder: (context, _) => _CasesBlock(
              state: _cases.state,
              onPageSelected: _cases.goToPage,
              onCaseTap: _openCase,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Шаги тест-кейсов (по порядку)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ListenableBuilder(
            listenable: _steps,
            builder: (context, _) => _StepsBlock(
              state: _steps.state,
              onPageSelected: _steps.goToPage,
              onCaseTap: _openCase,
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.header, required this.onAuthorTap});

  final TestCycleHeader header;
  final void Function(int ownerId) onAuthorTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(header.name, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            const Text('Автор: ', style: TextStyle(fontWeight: FontWeight.bold)),
            if (header.ownerId != null && header.ownerName != null)
              LinkText(
                header.ownerName!,
                onTap: () => onAuthorTap(header.ownerId!),
              )
            else
              const Text('автор не найден'),
          ],
        ),
        const SizedBox(height: 4),
        Text('Создан: ${formatDate(header.createdOn, label: 'Дата создания')}'),
      ],
    );
  }
}

class _CasesBlock extends StatelessWidget {
  const _CasesBlock({
    required this.state,
    required this.onPageSelected,
    required this.onCaseTap,
  });

  final ViewState<Page<TestCaseRow>> state;
  final ValueChanged<int> onPageSelected;
  final void Function(int id) onCaseTap;

  @override
  Widget build(BuildContext context) {
    return AsyncView<Page<TestCaseRow>>(
      state: state,
      builder: (page) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Тест-кейс')),
                DataColumn(label: Text('Создан')),
                DataColumn(label: Text('Прогонов'), numeric: true),
                DataColumn(label: Text('Тест-сюиты этого кейса')),
                DataColumn(label: Text('Связанные задачи Jira')),
              ],
              rows: [
                for (final row in page.items)
                  DataRow(cells: [
                    DataCell(LinkText(
                      row.name,
                      onTap: () => onCaseTap(row.id),
                    )),
                    DataCell(Text(
                      formatDate(row.createdOn, label: 'Дата создания'),
                    )),
                    DataCell(Text('${row.runCount}')),
                    DataCell(
                      row.cycleNames.isEmpty
                          ? const EmptyHint('Тест-сюиты не найдены')
                          : Text(row.cycleNames.join(', ')),
                    ),
                    DataCell(
                      row.issues.isEmpty
                          ? const EmptyHint('Связанные задачи не найдены')
                          : Text(row.issues
                              .map((issue) => '${issue.key} (${issue.type})')
                              .join(', ')),
                    ),
                  ]),
              ],
            ),
          ),
          PaginationBar(page: page, onPageSelected: onPageSelected),
        ],
      ),
    );
  }
}

class _StepsBlock extends StatelessWidget {
  const _StepsBlock({
    required this.state,
    required this.onPageSelected,
    required this.onCaseTap,
  });

  final ViewState<Page<TestStepLine>> state;
  final ValueChanged<int> onPageSelected;
  final void Function(int id) onCaseTap;

  @override
  Widget build(BuildContext context) {
    return AsyncView<Page<TestStepLine>>(
      state: state,
      builder: (page) {
        // Группируем шаги по тест-кейсу, сохраняя исходный порядок.
        final groups = <int, List<TestStepLine>>{};
        for (final step in page.items) {
          groups.putIfAbsent(step.testCaseId, () => <TestStepLine>[]).add(step);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final entry in groups.entries) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 4),
                child: LinkText(
                  '${entry.value.first.testCaseKey} — '
                  '${entry.value.first.testCaseName}',
                  onTap: () => onCaseTap(entry.key),
                ),
              ),
              for (final step in entry.value)
                Padding(
                  padding: const EdgeInsets.only(left: 16, bottom: 2),
                  child: Text(_stepText(step)),
                ),
            ],
            PaginationBar(page: page, onPageSelected: onPageSelected),
          ],
        );
      },
    );
  }

  static String _stepText(TestStepLine step) {
    final description = step.description ?? '';
    final expected = step.expectedResult ?? '';
    if (expected.isEmpty) return '${step.stepIndex}. $description';
    return '${step.stepIndex}. $description  \u2192  $expected';
  }
}
