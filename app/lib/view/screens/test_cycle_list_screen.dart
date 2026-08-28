import 'package:flutter/material.dart';

import '../../core/app_config.dart';
import '../../core/app_scope.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';
import '../controllers/test_cycle_list_controller.dart';
import '../widgets/async_view.dart';
import '../widgets/pagination_bar.dart';
import '../widgets/ui_helpers.dart';
import 'test_cycle_detail_screen.dart';

/// Экран 1: постраничный список тест-сюитов (Zephyr Test Cycles).
class TestCycleListScreen extends StatefulWidget {
  const TestCycleListScreen({super.key});

  @override
  State<TestCycleListScreen> createState() => _TestCycleListScreenState();
}

class _TestCycleListScreenState extends State<TestCycleListScreen> {
  late final TestCycleListController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TestCycleListController(
      GetTestCycles(AppScope.of(context)),
      pageSize: AppConfig.pageSize,
    );
    _controller.load(1);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openCycle(int cycleId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TestCycleDetailScreen(cycleId: cycleId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Тест-сюиты'),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            icon: const Icon(Icons.refresh),
            onPressed: () => _controller.load(),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => AsyncView<Page<TestCycleSummary>>(
          state: _controller.state,
          builder: (page) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Тест-сюит')),
                    DataColumn(label: Text('Прогонов'), numeric: true),
                    DataColumn(label: Text('Тест-кейсов'), numeric: true),
                    DataColumn(label: Text('Автор')),
                  ],
                  rows: [
                    for (final cycle in page.items)
                      DataRow(cells: [
                        DataCell(LinkText(
                          cycle.name,
                          onTap: () => _openCycle(cycle.id),
                        )),
                        DataCell(Text('${cycle.runCount}')),
                        DataCell(Text('${cycle.testCaseCount}')),
                        DataCell(Text(cycle.ownerName)),
                      ]),
                  ],
                ),
              ),
              PaginationBar(
                page: page,
                onPageSelected: _controller.goToPage,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
