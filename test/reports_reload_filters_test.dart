import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:team_repo/features/reports/data/demo_reports_repository.dart';
import 'package:team_repo/features/reports/domain/report_record.dart';
import 'package:team_repo/features/reports/presentation/reports_bloc.dart';
import 'package:team_repo/features/reports/presentation/reports_event.dart';
import 'package:team_repo/features/reports/presentation/reports_state.dart';

Future<ReportsLoaded> _nextLoaded(ReportsBloc bloc) => bloc.stream
    .firstWhere((s) => s is ReportsLoaded)
    .then((s) => s as ReportsLoaded);

Future<ReportsBloc> _filteredBloc({Stream<bool>? online}) async {
  final bloc = ReportsBloc(DemoReportsRepository(), onlineChanges: online);
  bloc.add(const ReportsRequested());
  await _nextLoaded(bloc);
  bloc.add(const ReportsStatusFilterChanged(ReportStatus.pending));
  bloc.add(const ReportsSearchChanged('CSR'));
  await bloc.stream.firstWhere((s) => s is ReportsLoaded && s.query == 'CSR');
  return bloc;
}

void main() {
  test('Reload button clears the filter and the search', () async {
    final bloc = await _filteredBloc();
    bloc.add(const ReportsRequested());
    final loaded = await _nextLoaded(bloc);
    expect(loaded.statusFilter, isNull);
    expect(loaded.query, '');
    await bloc.close();
  });

  test(
    'Coming back online reloads but keeps the filter and the search',
    () async {
      final online = StreamController<bool>();
      final bloc = await _filteredBloc(online: online.stream);
      online.add(true);
      final loaded = await _nextLoaded(bloc);
      expect(loaded.statusFilter, ReportStatus.pending);
      expect(loaded.query, 'CSR');
      await bloc.close();
      unawaited(online.close());
    },
  );
}
