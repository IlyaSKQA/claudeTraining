import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:zephyr_sync/data/zephyr_scale_api.dart';

void main() {
  group('ZephyrScaleApi', () {
    test('parses test cycles and follows pagination', () async {
      final client = MockClient((req) async {
        final start = req.url.queryParameters['startAt'];
        if (req.url.path.endsWith('/testcycles')) {
          if (start == '0') {
            return http.Response(
              jsonEncode({
                'values': [
                  {
                    'id': '11',
                    'key': 'PROJ-R1',
                    'name': 'Regression',
                    'owner': {'accountId': 'acc-1'},
                    'createdOn': '2026-01-10T09:00:00Z',
                  }
                ],
                'isLast': true,
              }),
              200,
            );
          }
        }
        return http.Response('{"values":[],"isLast":true}', 200);
      });

      final api = ZephyrScaleApi(baseUrl: 'https://z/v2', token: 't', client: client);
      final cycles = await api.fetchTestCycles('PROJ');

      expect(cycles, hasLength(1));
      expect(cycles.single.name, 'Regression');
      expect(cycles.single.ownerAccountId, 'acc-1');
      expect(cycles.single.createdOn, DateTime.utc(2026, 1, 10, 9));
    });

    test('throws ApiException on non-200', () async {
      final client = MockClient((_) async => http.Response('nope', 503));
      final api = ZephyrScaleApi(baseUrl: 'https://z/v2', token: 't', client: client);
      expect(() => api.fetchTestCycles('PROJ'), throwsA(isA<Exception>()));
    });

    test('fetches cases with steps and linked issue ids', () async {
      final client = MockClient((req) async {
        final p = req.url.path;
        if (p.endsWith('/testcases')) {
          return http.Response(
            jsonEncode({
              'values': [
                {'id': '1', 'key': 'PROJ-T1', 'name': 'Login', 'estimatedTime': 120000}
              ],
              'isLast': true,
            }),
            200,
          );
        }
        if (p.endsWith('/teststeps')) {
          return http.Response(
            jsonEncode({
              'values': [
                {'inline': {'description': 'open', 'expectedResult': 'form'}}
              ],
              'isLast': true,
            }),
            200,
          );
        }
        if (p.endsWith('/links')) {
          return http.Response(jsonEncode({'issues': [{'issueId': '10100'}]}), 200);
        }
        return http.Response('{"values":[],"isLast":true}', 200);
      });

      final api = ZephyrScaleApi(baseUrl: 'https://z/v2', token: 't', client: client);
      final cases = await api.fetchTestCases('PROJ');

      expect(cases, hasLength(1));
      expect(cases.single.estimatedTimeMs, 120000);
      expect(cases.single.steps.single.description, 'open');
      expect(cases.single.linkedIssueIds, ['10100']);
    });
  });
}
