import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zephyr_traceability_app/data/api_data_source.dart';
import 'package:zephyr_traceability_app/data/api_traceability_repository.dart';

void main() {
  test('разбирает постраничный ответ сервиса данных', () async {
    final client = MockClient((request) async {
      expect(request.url.path, '/api/cycles');
      expect(request.url.queryParameters['page'], '2');
      expect(request.url.queryParameters['pageSize'], '10');
      return http.Response(
        jsonEncode({
          'items': [
            {
              'id': 5,
              'name': 'Regression Suite',
              'run_count': 3,
              'test_case_count': 2,
              'owner_name': 'Anna Author',
              'created_on': '2026-01-10T09:00:00Z',
            }
          ],
          'page': 2,
          'pageSize': 10,
          'totalItems': 23,
          'totalPages': 3,
        }),
        200,
      );
    });

    final repo = ApiTraceabilityRepository(
      ApiDataSource(baseUrl: 'http://localhost:8080', client: client),
    );
    final page = await repo.getTestCycles(page: 2, pageSize: 10);

    expect(page.page, 2);
    expect(page.totalPages, 3);
    expect(page.totalItems, 23);
    expect(page.items.single.name, 'Regression Suite');
  });

  test('склеивает три массива в список задач Jira', () async {
    final client = MockClient((_) async => http.Response(
          jsonEncode({
            'test_case_id': 1,
            'name': 'Login',
            'run_time_ms': 120000,
            'status': 'Passed',
            'cycle_names': ['Regression Suite'],
            'issue_keys': ['PROJ-100', 'PROJ-101'],
            'issue_types': ['Story', 'Task'],
            'issue_summaries': ['Auth epic', 'Endpoint'],
          }),
          200,
        ));

    final repo = ApiTraceabilityRepository(
      ApiDataSource(baseUrl: 'http://localhost:8080', client: client),
    );
    final detail = await repo.getTestCaseDetail(1);

    expect(detail.runTimeMs, 120000);
    expect(detail.issues, hasLength(2));
    expect(detail.issues.first.key, 'PROJ-100');
    expect(detail.issues.last.summary, 'Endpoint');
  });

  test('пустой ответ даёт нулевую страницу без сбоя', () async {
    final client = MockClient((_) async => http.Response(
          jsonEncode({
            'items': <Object>[],
            'page': 1,
            'pageSize': 10,
            'totalItems': 0,
            'totalPages': 0,
          }),
          200,
        ));

    final repo = ApiTraceabilityRepository(
      ApiDataSource(baseUrl: 'http://localhost:8080', client: client),
    );
    final page = await repo.getTestCycles(page: 1, pageSize: 10);

    expect(page.isEmpty, isTrue);
    expect(page.totalPages, 0);
  });

  test('ошибка сервиса превращается в понятное исключение', () async {
    final client = MockClient((_) async => http.Response('oops', 500));
    final repo = ApiTraceabilityRepository(
      ApiDataSource(baseUrl: 'http://localhost:8080', client: client),
    );
    expect(
      () => repo.getTestCycles(page: 1, pageSize: 10),
      throwsA(isA<Exception>()),
    );
  });
}
