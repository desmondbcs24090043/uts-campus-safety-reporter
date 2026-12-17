// Member 5: offline caching, offline drafts and the offline notice.
// Checks the problems found in the first version: cached data and drafts
// must stay with the student who owns them, nothing is sent twice, and a
// server refusal is never turned into an automatic retry.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:team_repo/data/models/app_notification.dart';
import 'package:team_repo/data/models/incident_report.dart';
import 'package:team_repo/data/models/report_attachment.dart';
import 'package:team_repo/data/models/report_category.dart';
import 'package:team_repo/data/models/report_status.dart';
import 'package:team_repo/data/repositories/incident_report_repository.dart';
import 'package:team_repo/data/repositories/repository_exception.dart';
import 'package:team_repo/features/live/live_backend.dart';
import 'package:team_repo/features/offline/device_notifier.dart';
import 'package:team_repo/features/offline/draft_media_store.dart';
import 'package:team_repo/features/offline/offline_cache.dart';
import 'package:team_repo/features/offline/offline_drafts.dart';
import 'package:team_repo/features/reports/data/supabase_reports_adapter.dart';
import 'package:team_repo/features/reports/domain/report_record.dart' as ui;
import 'package:team_repo/features/reports/domain/reports_repository.dart';
import 'package:team_repo/features/reports/presentation/reports_bloc.dart';
import 'package:team_repo/features/reports/presentation/reports_event.dart';
import 'package:team_repo/features/reports/presentation/reports_state.dart';
import 'package:team_repo/preview/notifications_ui.dart';

const _network = RepositoryException(
  'Network problem. Please check your connection and try again.',
  isNetworkError: true,
);

IncidentReport _report(String id, {String code = 'CSR-2026-0001'}) =>
    IncidentReport(
      id: id,
      reportCode: code,
      reporterId: 'student-a',
      category: ReportCategory.lighting,
      description: 'Dark walkway near the car park',
      campusArea: 'Campus Car Park & Main Entrance',
      latitude: null,
      longitude: null,
      photoPath: null,
      status: ReportStatus.pending,
      createdAt: DateTime.utc(2026, 12, 17),
      updatedAt: DateTime.utc(2026, 12, 17),
    );

class _Repo implements IncidentReportRepository {
  Object? fail; // thrown by the next calls while set
  final created = <NewIncidentReport>[];
  final createdPhotos = <int>[];

  @override
  Future<List<IncidentReport>> fetchMyReports({int limit = 50}) async {
    if (fail != null) throw fail!;
    return [_report('r1')];
  }

  @override
  Future<IncidentReport> createReportWithMedia(
    NewIncidentReport draft, {
    List<MediaUpload> photos = const [],
    MediaUpload? video,
  }) async {
    if (fail != null) throw fail!;
    created.add(draft);
    createdPhotos.add(photos.length);
    return _report('new-${created.length}');
  }

  // resolvePlatformSpecificImplementation: no Android part in tests.
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _MemoryMedia implements DraftMediaStore {
  _MemoryMedia({this.supported = true});
  @override
  final bool supported;
  final files = <String, Uint8List>{};

  @override
  Future<String> save(String draftId, String name, Uint8List bytes) async {
    final path = '$draftId/$name';
    files[path] = bytes;
    return path;
  }

  @override
  Future<Uint8List?> read(String path) async => files[path];

  @override
  Future<void> deleteDraft(String draftId) async =>
      files.removeWhere((k, _) => k.startsWith('$draftId/'));
}

LiveReportInput _input({List<XFile> photos = const []}) => LiveReportInput(
      category: ReportCategory.lighting,
      description: 'Street light is broken near block B',
      campusArea: 'Campus Car Park & Main Entrance',
      photos: photos,
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('RepositoryException', () {
    test('only "no reply from the server" counts as a network error', () {
      expect(RepositoryException.from(Exception('socket closed')).isNetworkError,
          isTrue);
      expect(
        RepositoryException.from(
          const PostgrestException(message: 'denied', code: '42501'),
        ).isNetworkError,
        isFalse,
      );
    });
  });

  group('Cached reports', () {
    test('offline shows the signed-in student\'s cache, never another\'s',
        () async {
      final repo = _Repo();
      var user = 'student-a';
      final adapter =
          SupabaseReportsAdapter(repo, currentUserId: () => user);

      await adapter.fetchMyReports(); // online: saved for student A
      expect(adapter.lastLoadFromCache, isFalse);

      repo.fail = _network;
      final offlineA = await adapter.fetchMyReports();
      expect(offlineA.single.displayId, 'CSR-2026-0001');
      expect(adapter.lastLoadFromCache, isTrue);

      user = 'student-b'; // same phone, other student, still offline
      expect(adapter.fetchMyReports(), throwsA(isA<RepositoryException>()));
    });

    test('sign-out clears the cache', () async {
      final repo = _Repo();
      final adapter =
          SupabaseReportsAdapter(repo, currentUserId: () => 'student-a');
      await adapter.fetchMyReports();
      await OfflineCache.clearUser('student-a');
      repo.fail = _network;
      expect(adapter.fetchMyReports(), throwsA(isA<RepositoryException>()));
    });

    test('a server refusal is not hidden behind cached data', () async {
      final repo = _Repo();
      final adapter =
          SupabaseReportsAdapter(repo, currentUserId: () => 'student-a');
      await adapter.fetchMyReports();
      repo.fail = const RepositoryException('You do not have permission.');
      expect(adapter.fetchMyReports(), throwsA(isA<RepositoryException>()));
    });
  });

  group('Offline drafts', () {
    test('only the student who wrote a draft can send it', () async {
      final repo = _Repo();
      var user = 'student-a';
      final drafts = OfflineDrafts(
        currentUserId: () => user,
        reports: repo,
        media: _MemoryMedia(),
      );
      await drafts.save(_input());

      user = 'student-b';
      expect(await drafts.pendingCount(), 0);
      expect(await drafts.sendPending(), 0);
      expect(repo.created, isEmpty);

      user = 'student-a';
      expect(await drafts.pendingCount(), 1);
      expect(await drafts.sendPending(), 1);
      expect(repo.created.single.campusArea, 'Campus Car Park & Main Entrance');
      expect(await drafts.sendPending(), 0, reason: 'never sent twice');
    });

    test('photos are kept with the draft and sent with it', () async {
      final repo = _Repo();
      final media = _MemoryMedia();
      final drafts = OfflineDrafts(
        currentUserId: () => 'student-a',
        reports: repo,
        media: media,
      );
      await drafts.save(_input(photos: [
        XFile.fromData(Uint8List.fromList([1, 2, 3]), name: 'light.jpg'),
      ]));
      expect(media.files, hasLength(1));
      await drafts.sendPending();
      expect(repo.createdPhotos.single, 1);
      expect(media.files, isEmpty, reason: 'copies removed after sending');
    });

    test('still offline: the draft waits; online later: it is sent', () async {
      final repo = _Repo()..fail = _network;
      final drafts = OfflineDrafts(
        currentUserId: () => 'student-a',
        reports: repo,
        media: _MemoryMedia(),
      );
      await drafts.save(_input());
      expect(await drafts.sendPending(), 0);
      expect(await drafts.pendingCount(), 1);

      repo.fail = null;
      expect(await drafts.sendPending(), 1);
      expect(await drafts.pendingCount(), 0);
    });

    test('a refused draft is not retried again and again', () async {
      final repo = _Repo()
        ..fail = const RepositoryException('Some values are not valid.');
      final drafts = OfflineDrafts(
        currentUserId: () => 'student-a',
        reports: repo,
        media: _MemoryMedia(),
      );
      await drafts.save(_input());
      expect(await drafts.sendPending(), 0);
      repo.fail = null;
      expect(await drafts.sendPending(), 0);
      expect(repo.created, isEmpty);
    });

    test('report saved but media failed: never submitted twice', () async {
      final repo = _Repo()
        ..fail = const RepositoryException('saved', reportWasSaved: true);
      final drafts = OfflineDrafts(
        currentUserId: () => 'student-a',
        reports: repo,
        media: _MemoryMedia(),
      );
      await drafts.save(_input());
      expect(await drafts.sendPending(), 1);
      repo.fail = null;
      expect(await drafts.sendPending(), 0);
      expect(repo.created, isEmpty);
    });

    test('browser: a draft with photos is refused with a clear message',
        () async {
      final drafts = OfflineDrafts(
        currentUserId: () => 'student-a',
        reports: _Repo(),
        media: _MemoryMedia(supported: false),
      );
      expect(
        drafts.save(_input(photos: [
          XFile.fromData(Uint8List.fromList([1]), name: 'a.jpg'),
        ])),
        throwsA(isA<OfflineDraftException>()),
      );
      await drafts.save(_input()); // text-only draft still works
      expect(await drafts.pendingCount(), 1);
    });
  });

  group('Reports list', () {
    test('reloads when the connection comes back and flags cached data',
        () async {
      final source = _CountingReports();
      final online = StreamController<bool>();
      var sent = 0;
      final bloc = ReportsBloc(
        source,
        onlineChanges: online.stream,
        beforeLoad: () async => sent++,
      )..add(const ReportsRequested());
      await bloc.stream.firstWhere((s) => s is ReportsLoaded);
      expect((bloc.state as ReportsLoaded).isOffline, isTrue);

      source.fromCache = false;
      online.add(true);
      await bloc.stream.firstWhere(
          (s) => s is ReportsLoaded && !s.isOffline);
      expect(source.calls, 2);
      expect(sent, 2, reason: 'drafts are sent before each load');
      await bloc.close();
      await online.close();
    });
  });

  group('Phone notifications', () {
    AppNotification note(String id, {bool read = false}) => AppNotification(
          id: id,
          reportId: 'r1',
          kind: NotificationKind.values.first,
          title: 'Report updated',
          message: 'Your report is now In Progress.',
          isRead: read,
          createdAt: DateTime.utc(2026, 12, 17),
        );

    test('old ones are not shown again; a new unread one is shown once',
        () async {
      final plugin = _FakePlugin();
      final notifier = DeviceNotifier(plugin: plugin, supported: true);
      final first = StreamController<List<AppNotification>>();
      final second = StreamController<List<AppNotification>>();

      // Started twice quickly (e.g. back online right after opening).
      unawaited(notifier.start(first.stream));
      await notifier.start(second.stream);
      expect(first.hasListener, isFalse, reason: 'only the newest listens');

      second.add([note('old')]);
      await Future<void>.delayed(Duration.zero);
      expect(plugin.shown, isEmpty);

      second.add([note('new'), note('old'), note('read', read: true)]);
      second.add([note('new'), note('old')]);
      await Future<void>.delayed(Duration.zero);
      expect(plugin.shown, ['Report updated']);

      await notifier.stop();
      expect(second.hasListener, isFalse);
      // Not awaited: a controller nobody listens to never finishes closing.
      unawaited(first.close());
      unawaited(second.close());
    });
  });

  testWidgets('notifications show the offline notice when cached',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: NotificationsV2Page(
        notifications: [],
        previewMode: false,
        isOffline: true,
      ),
    ));
    expect(find.text('Offline – showing saved data'), findsOneWidget);
  });
}

class _CountingReports implements ReportsRepository, CachedReportsSource {
  int calls = 0;
  bool fromCache = true;

  @override
  bool get lastLoadFromCache => fromCache;

  @override
  Future<List<ui.ReportRecord>> fetchMyReports() async {
    calls++;
    return const [];
  }
}

class _FakePlugin implements FlutterLocalNotificationsPlugin {
  final shown = <String?>[];

  @override
  Future<bool?> initialize(
    InitializationSettings initializationSettings, {
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
        onDidReceiveBackgroundNotificationResponse,
  }) async =>
      true;

  @override
  Future<void> show(int id, String? title, String? body,
      NotificationDetails? notificationDetails,
      {String? payload}) async {
    shown.add(title);
  }

  // resolvePlatformSpecificImplementation: no Android part in tests.
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.memberName == #resolvePlatformSpecificImplementation
          ? null
          : throw UnimplementedError();
}
