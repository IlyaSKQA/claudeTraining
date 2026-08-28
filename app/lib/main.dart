import 'package:flutter/material.dart';

import 'core/app_config.dart';
import 'core/app_scope.dart';
import 'data/api_data_source.dart';
import 'data/api_traceability_repository.dart';
import 'data/fake_traceability_repository.dart';
import 'data/supabase_rest_data_source.dart';
import 'data/supabase_traceability_repository.dart';
import 'domain/repository.dart';
import 'view/screens/test_cycle_list_screen.dart';

void main() => runApp(ZephyrApp(repository: buildRepository()));

/// Выбирает источник данных по настройке DATA_SOURCE (её задаёт configure.dart).
TraceabilityRepository buildRepository() {
  switch (AppConfig.dataSource) {
    case 'supabase':
      return SupabaseTraceabilityRepository(
        SupabaseRestDataSource(
          baseUrl: AppConfig.supabaseUrl,
          anonKey: AppConfig.supabaseAnonKey,
        ),
      );
    case 'api':
      return ApiTraceabilityRepository(
        ApiDataSource(baseUrl: AppConfig.apiBaseUrl),
      );
    case 'fake':
    default:
      return FakeTraceabilityRepository();
  }
}

class ZephyrApp extends StatelessWidget {
  const ZephyrApp({super.key, required this.repository});

  final TraceabilityRepository repository;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      repository: repository,
      child: MaterialApp(
        title: 'Zephyr Traceability',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: Colors.indigo,
          useMaterial3: true,
        ),
        home: const TestCycleListScreen(),
      ),
    );
  }
}
