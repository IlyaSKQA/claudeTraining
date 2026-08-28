import 'package:test/test.dart';
import 'package:zephyr_api/paging.dart';

void main() {
  group('PageRequest', () {
    test('значения по умолчанию', () {
      final request = PageRequest.fromQuery(const {});
      expect(request.page, 1);
      expect(request.pageSize, 10);
      expect(request.offset, 0);
    });

    test('корректно считает смещение', () {
      final request = PageRequest.fromQuery(const {'page': '3', 'pageSize': '25'});
      expect(request.offset, 50);
    });

    test('защищается от мусора и отрицательных значений', () {
      final request =
          PageRequest.fromQuery(const {'page': '-5', 'pageSize': 'abc'});
      expect(request.page, 1);
      expect(request.pageSize, 10);
    });

    test('ограничивает слишком большой размер страницы', () {
      final request = PageRequest.fromQuery(const {'pageSize': '5000'});
      expect(request.pageSize, 200);
    });
  });

  group('pageResponse', () {
    test('считает количество страниц с округлением вверх', () {
      final body = pageResponse(
        items: const [],
        request: const PageRequest(page: 1, pageSize: 10),
        totalItems: 42,
      );
      expect(body['totalPages'], 5);
      expect(body['totalItems'], 42);
    });

    test('пустой результат даёт ноль страниц', () {
      final body = pageResponse(
        items: const [],
        request: const PageRequest(page: 1, pageSize: 10),
        totalItems: 0,
      );
      expect(body['totalPages'], 0);
    });
  });
}
