import 'package:flutter/material.dart';

import '../../domain/entities.dart';

/// Панель постраничной навигации: «первая / назад / номера / вперёд / последняя»
/// и подпись «показано 1–10 из 42».
class PaginationBar extends StatelessWidget {
  const PaginationBar({
    super.key,
    required this.page,
    required this.onPageSelected,
    this.maxNumberedButtons = 5,
  });

  final Page<Object?> page;
  final ValueChanged<int> onPageSelected;
  final int maxNumberedButtons;

  /// Возвращает окно номеров страниц вокруг текущей.
  List<int> _visiblePages() {
    final total = page.totalPages;
    if (total <= 0) return const <int>[];
    if (total <= maxNumberedButtons) {
      return List<int>.generate(total, (i) => i + 1);
    }
    final half = maxNumberedButtons ~/ 2;
    var start = page.page - half;
    if (start < 1) start = 1;
    var end = start + maxNumberedButtons - 1;
    if (end > total) {
      end = total;
      start = end - maxNumberedButtons + 1;
    }
    return List<int>.generate(end - start + 1, (i) => start + i);
  }

  @override
  Widget build(BuildContext context) {
    if (page.totalPages <= 1) {
      // Одна страница — навигация не нужна, но количество показываем.
      if (page.totalItems == 0) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'Всего записей: ${page.totalItems}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }

    final numbers = _visiblePages();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                tooltip: 'Первая страница',
                icon: const Icon(Icons.first_page),
                onPressed:
                    page.hasPrevious ? () => onPageSelected(1) : null,
              ),
              IconButton(
                tooltip: 'Предыдущая страница',
                icon: const Icon(Icons.chevron_left),
                onPressed: page.hasPrevious
                    ? () => onPageSelected(page.page - 1)
                    : null,
              ),
              for (final number in numbers)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: number == page.page
                      ? FilledButton(
                          onPressed: null,
                          child: Text('$number'),
                        )
                      : OutlinedButton(
                          onPressed: () => onPageSelected(number),
                          child: Text('$number'),
                        ),
                ),
              IconButton(
                tooltip: 'Следующая страница',
                icon: const Icon(Icons.chevron_right),
                onPressed:
                    page.hasNext ? () => onPageSelected(page.page + 1) : null,
              ),
              IconButton(
                tooltip: 'Последняя страница',
                icon: const Icon(Icons.last_page),
                onPressed: page.hasNext
                    ? () => onPageSelected(page.totalPages)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Показано ${page.firstItemNumber}\u2013${page.lastItemNumber} '
            'из ${page.totalItems} · страница ${page.page} из ${page.totalPages}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
