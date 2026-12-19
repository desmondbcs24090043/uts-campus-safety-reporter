// Member 4: status notes + report progress (migration 0007).
// Admin writes a note with a status change (required for Resolved); the
// student's Report progress shows when each step happened and the note.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:team_repo/admin/pages/report_detail_page.dart';
import 'package:team_repo/data/models/incident_report.dart';
import 'package:team_repo/data/models/report_category.dart';
import 'package:team_repo/data/models/report_status.dart';
import 'package:team_repo/data/models/report_status_step.dart';
import 'package:team_repo/data/repositories/incident_report_repository.dart';
import 'package:team_repo/features/live/live_status_progress.dart';
import 'package:team_repo/preview/preview_theme.dart';
import 'package:team_repo/preview_integrated/preview_app_integrated.dart';

IncidentReport _report(ReportStatus status) => IncidentReport(
  id: 'report-1',
  reportCode: 'CSR-2026-0003',
  reporterId: 'student-a',
  category: ReportCategory.lighting,
  description: 'Street light broken near Block C walkway',
  campusArea: 'Block C',
  locationDetail: null,
  latitude: null,
  longitude: null,
  photoPath: null,
  status: status,
  createdAt: DateTime(2026, 12, 19, 10),
  updatedAt: DateTime(2026, 12, 20, 9, 15),
);

class _Repo implements IncidentReportRepository {
  _Repo(this.status, {this.history = const []});
  ReportStatus status;
  List<ReportStatusStep> history;
  final saved = <(ReportStatus, String?)>[];

  @override
  Future<IncidentReport> fetchReport(String id) async => _report(status);

  @override
  Future<IncidentReport> updateStatus(
    String reportId,
    ReportStatus newStatus, {
    String? note,
  }) async {
    saved.add((newStatus, note));
    status = newStatus;
    return _report(status);
  }

  @override
  Future<List<ReportStatusStep>> fetchStatusHistory(String reportId) async =>
      history;

  @override
  Future<String?> photoUrl(
    String? path, {
    Duration expiresIn = const Duration(hours: 1),
  }) async => null;

  @override
  dynamic noSuchMethod(Invocation call) => throw UnimplementedError();
}

Future<void> _openAdmin(WidgetTester tester, _Repo repo) async {
  tester.view.physicalSize = const Size(1280, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: ReportDetailPage(reportId: 'report-1', repository: repo),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _choose(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
}

Future<void> _saveAndConfirm(WidgetTester tester) async {
  await tester.tap(find.text('Save status'));
  await tester.pumpAndSettle();
  if (find.text('Confirm').evaluate().isNotEmpty) {
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
  }
}

void main() {
  test('steps read from the database and keep the latest per status', () {
    final steps = [
      ReportStatusStep.fromJson({
        'status': 'pending',
        'note': null,
        'changed_at': '2026-12-19T02:00:00Z',
      }),
      ReportStatusStep.fromJson({
        'status': 'in_progress',
        'note': '  Maintenance team informed.  ',
        'changed_at': '2026-12-19T06:30:00Z',
      }),
      ReportStatusStep.fromJson({
        'status': 'in_progress',
        'note': '',
        'changed_at': '2026-12-19T07:00:00Z',
      }),
    ];
    expect(steps[1].note, 'Maintenance team informed.');
    expect(steps[2].note, isNull);
    final latest = ReportStatusStep.latestByStatus(steps);
    expect(latest.keys, [ReportStatus.pending, ReportStatus.inProgress]);
    expect(latest[ReportStatus.inProgress], same(steps[2]));
  });

  testWidgets('Resolved needs a note before anything is saved', (tester) async {
    final repo = _Repo(ReportStatus.inProgress);
    await _openAdmin(tester, repo);

    await _choose(tester, 'Resolved');
    expect(find.text('Note for the student (required)'), findsOneWidget);
    await tester.tap(find.text('Save status'));
    await tester.pumpAndSettle();
    expect(
      find.text('Write what was done before marking it Resolved.'),
      findsOneWidget,
    );
    expect(find.text('Confirm'), findsNothing);
    expect(repo.saved, isEmpty);

    await tester.enterText(
      find.byKey(const Key('admin-status-note')),
      'Street light was repaired on 20 Dec.',
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Write what was done before marking it Resolved.'),
      findsNothing,
    );
    await _saveAndConfirm(tester);
    expect(repo.saved, [
      (ReportStatus.resolved, 'Street light was repaired on 20 Dec.'),
    ]);
    // The box is cleared for the next change.
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('admin-status-note')))
          .controller!
          .text,
      isEmpty,
    );
  });

  testWidgets('moving back warns that later steps are removed', (tester) async {
    final repo = _Repo(ReportStatus.resolved);
    await _openAdmin(tester, repo);

    await _choose(tester, 'Pending');
    expect(find.text('Note for the student (optional)'), findsOneWidget);
    await tester.tap(find.text('Save status'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining("later steps will be removed from the student's"),
      findsOneWidget,
    );
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(repo.saved, [(ReportStatus.pending, '')]);
  });

  testWidgets('student sees the time and note of each reached step', (
    tester,
  ) async {
    final submitted = DateTime(2026, 12, 19, 10);
    final started = DateTime(2026, 12, 19, 14, 30);
    final repo = _Repo(
      ReportStatus.inProgress,
      history: [
        ReportStatusStep(status: ReportStatus.pending, changedAt: submitted),
        ReportStatusStep(
          status: ReportStatus.inProgress,
          changedAt: started,
          note: 'Maintenance team informed.',
        ),
      ],
    );
    final identities = StreamController<String?>.broadcast();
    addTearDown(identities.close);
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildPreviewTheme(),
        home: LiveStudentReportDetailsPage(
          reportId: 'report-1',
          repository: repo,
          currentUserId: () => 'student-a',
          identityChanges: identities.stream,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Report progress'), findsOneWidget);
    expect(find.text('Submitted ${formatStepTime(submitted)}'), findsOneWidget);
    expect(
      find.text('${formatStepTime(started)} · Campus Safety team'),
      findsOneWidget,
    );
    expect(find.text('Maintenance team informed.'), findsOneWidget);
    // Resolved is not reached yet, so it has no time or note.
    expect(find.byKey(const Key('report-step-resolved')), findsNothing);
  });
}
