import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zephyr_traceability_app/data/supabase_rest_data_source.dart';
import 'package:zephyr_traceability_app/data/supabase_traceability_repository.dart';

void main() {
  test('использует limit/offset и читает общее количество из Content-Range',
      () async {
    final client = MockClient((request) async {
      expect(request.url.path, contains('v_test_cycle_summary'));
      expect(request.headers['apikey'], 'anon');
      expect(request.headers['Prefer'], 'count=exact');
      expect(request.url.queryParameters['limit'], '10');
      expect(request.url.queryParameters['offset'], '10');
      return http.Response(
        jsonEncode([
          {
            'id': 1,
            'name': 'Regression Suite',
            'run_count': 3,
            'test_case_count': 2,
            'owner_name': 'Anna Author',
            'created_on': '2026-01-10T09:00:00Z',
          }
        ]),
        200,
        headers: {'content-range': '10-19/23'},
      );
    });

    final repo = SupabaseTraceabilityRepository(
      SupabaseRestDataSource(
        baseUrl: 'https://x.supabase.co',
        anonKey: 'anon',
        client: client,
      ),
    );
    final page = await repo.getTestCycles(page: 2, pageSize: 10);

    expect(page.totalItems, 23);
    expect(page.totalPages, 3);
    expect(page.page, 2);
    expect(page.items.single.runCount, 3);
  });

  test('отсутствие Content-Range не приводит к сбою', () async {
    final client = MockClient((_) async => http.Response(
          jsonEncode([
            {'id': 1, 'name': 'Suite', 'run_count': 0, 'test_case_count': 0}
          ]),
          200,
        ));

    final repo = SupabaseTraceabilityRepository(
      SupabaseRestDataSource(
        baseUrl: 'https://x.supabase.co',
        anonKey: 'anon',
        client: client,
      ),
    );
    final page = await repo.getTestCycles(page: 1, pageSize: 10);
    expect(page.items, hasLength(1));
    expect(page.totalItems, 1);
  });

  test('отсутствующий тест-кейс даёт понятную ошибку', () async {
    final client = MockClient((_) async => http.Response('[]', 200));
    final repo = SupabaseTraceabilityRepository(
      SupabaseRestDataSource(
        baseUrl: 'https://x.supabase.co',
        anonKey: 'anon',
        client: client,
      ),
    );
    expect(() => repo.getTestCaseDetail(42), throwsA(isA<Exception>()));
  });
}
