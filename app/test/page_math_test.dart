import 'package:flutter_test/flutter_test.dart';
import 'package:zephyr_traceability_app/domain/entities.dart';

void main() {
  group('Page', () {
    test('считает количество страниц с округлением вверх', () {
      expect(Page.pagesFor(42, 10), 5);
      expect(Page.pagesFor(40, 10), 4);
      expect(Page.pagesFor(1, 10), 1);
      expect(Page.pagesFor(0, 10), 0);
    });

    test('защищается от нулевого размера страницы', () {
      expect(Page.pagesFor(10, 0), 0);
    });

    test('правильно определяет наличие соседних страниц', () {
      const page = Page<int>(
        items: [1, 2],
        page: 2,
        pageSize: 2,
        totalItems: 6,
        totalPages: 3,
      );
      expect(page.hasPrevious, isTrue);
      expect(page.hasNext, isTrue);
      expect(page.firstItemNumber, 3);
      expect(page.lastItemNumber, 4);
    });

    test('на последней странице нет перехода вперёд', () {
      const page = Page<int>(
        items: [5],
        page: 3,
        pageSize: 2,
        totalItems: 5,
        totalPages: 3,
      );
      expect(page.hasNext, isFalse);
      expect(page.lastItemNumber, 5);
    });

    test('пустая страница не показывает номера строк', () {
      final page = Page<int>.empty();
      expect(page.isEmpty, isTrue);
      expect(page.firstItemNumber, 0);
      expect(page.lastItemNumber, 0);
      expect(page.totalPages, 0);
    });
  });
}
