// Member 4: Web Admin Report Details shows the same Report ID the student
// sees (CSR-YYYY-NNNN) and the Campus Area, with GPS only as extra detail.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:team_repo/admin/pages/report_detail_page.dart';
import 'package:team_repo/data/models/incident_report.dart';
import 'package:team_repo/data/models/report_category.dart';
import 'package:team_repo/data/models/report_status.dart';
import 'package:team_repo/data/repositories/incident_report_repository.dart';

class _Repo implements IncidentReportRepository {
  _Repo({this.latitude, this.longitude});
  final double? latitude;
  final double? longitude;

  @override
  Future<IncidentReport> fetchReport(String id) async => IncidentReport(
    id: id,
    reportCode: 'CSR-2026-0042',
    reporterId: 'student-a',
    category: ReportCategory.facilityDamage,
    description: 'Pipe leak',
    campusArea: 'Academic Resource Centre (ARC) / Library',
    locationDetail: 'Level 2',
    latitude: latitude,
    longitude: longitude,
    photoPath: null,
    status: ReportStatus.pending,
    createdAt: DateTime.utc(2026, 12, 15),
    updatedAt: DateTime.utc(2026, 12, 15),
  );

  @override
  Future<String?> photoUrl(
    String? path, {
    Duration expiresIn = const Duration(hours: 1),
  }) async => null;

  @override
  dynamic noSuchMethod(Invocation call) => throw UnimplementedError();
}

Future<void> _open(WidgetTester tester, _Repo repo) async {
  tester.view.physicalSize = const Size(1280, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: ReportDetailPage(
        reportId: '9b1f0c1e-0000-4000-8000-000000000000',
        repository: repo,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('GPS report shows Campus Area, GPS and the CSR Report ID', (
    tester,
  ) async {
    await _open(tester, _Repo(latitude: 2.3, longitude: 111.8));
    expect(
      find.text(
        'Academic Resource Centre (ARC) / Library · Level 2\n'
        'GPS: 2.300000, 111.800000',
      ),
      findsOneWidget,
    );
    expect(find.text('CSR-2026-0042'), findsOneWidget);
    expect(find.textContaining('9b1f0c1e'), findsNothing);
  });

  testWidgets('Text-only report shows the Campus Area alone', (tester) async {
    await _open(tester, _Repo());
    expect(
      find.text('Academic Resource Centre (ARC) / Library · Level 2'),
      findsOneWidget,
    );
    expect(find.textContaining('GPS:'), findsNothing);
  });
}
