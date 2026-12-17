import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../data/models/incident_report.dart';
import '../../data/models/report_attachment.dart';
import '../../data/models/report_category.dart';
import '../../data/repositories/incident_report_repository.dart';
import '../../data/repositories/repository_exception.dart';
import '../live/live_backend.dart';
import 'draft_media_store.dart';
import 'offline_cache.dart';

/// Thrown when a report cannot be kept as an offline draft.
class OfflineDraftException implements Exception {
  const OfflineDraftException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Reports written without a connection (Member 5: offline drafts).
///
/// Drafts belong to the student who wrote them: they are stored under that
/// user's id and only sent by [sendPending] while the same student is signed
/// in, so another account on the same phone can never submit them.
class OfflineDrafts {
  OfflineDrafts({
    required this.currentUserId,
    required this.reports,
    this.media = const DraftMediaStore(),
  });

  final String? Function() currentUserId;
  final IncidentReportRepository reports;
  final DraftMediaStore media;

  static bool _sending = false;

  /// Photos/videos can be kept offline on phones only.
  bool get canKeepMedia => media.supported;

  Future<void> save(LiveReportInput input) async {
    final uid = currentUserId();
    if (uid == null) {
      throw const OfflineDraftException('Please log in again.');
    }
    final hasMedia = input.photos.isNotEmpty || input.video != null;
    if (hasMedia && !media.supported) {
      throw const OfflineDraftException(
        'You are offline. Photos and videos cannot be saved offline in the '
        'browser. Reconnect and submit again.',
      );
    }
    final id =
        '${DateTime.now().microsecondsSinceEpoch}'
        '_${Random().nextInt(1000000)}';
    try {
      final photos = <Map<String, String>>[];
      for (var i = 0; i < input.photos.length; i++) {
        final ext = mediaExtension(input.photos[i]);
        final path = await media.save(
          id,
          'photo_$i.$ext',
          await input.photos[i].readAsBytes(),
        );
        photos.add({'path': path, 'ext': ext});
      }
      Map<String, String>? video;
      if (input.video != null) {
        final ext = mediaExtension(input.video!);
        final path = await media.save(
          id,
          'video.$ext',
          await input.video!.readAsBytes(),
        );
        video = {'path': path, 'ext': ext};
      }
      final drafts = await OfflineCache.readList(uid, OfflineCache.drafts);
      await OfflineCache.writeList(uid, OfflineCache.drafts, [
        ...drafts,
        {
          'id': id,
          'saved_at': DateTime.now().toUtc().toIso8601String(),
          'category': input.category.dbValue,
          'description': input.description,
          'campus_area': input.campusArea,
          'location_detail': input.locationDetail,
          'latitude': input.location?.latitude,
          'longitude': input.location?.longitude,
          'from_map': input.fromMap,
          'photos': photos,
          'video': video,
        },
      ]);
    } catch (e, st) {
      await media.deleteDraft(id);
      if (e is OfflineDraftException) rethrow;
      debugPrint('Offline draft could not be saved: $e\n$st');
      throw const OfflineDraftException(
        'The report could not be saved on this device.',
      );
    }
  }

  /// Drafts of the signed-in student that are still waiting to be sent.
  Future<int> pendingCount() async {
    final uid = currentUserId();
    if (uid == null) return 0;
    final drafts = await OfflineCache.readList(uid, OfflineCache.drafts);
    return drafts.where((d) => d['error'] == null).length;
  }

  /// Sends the signed-in student's drafts. Stops at the first connection
  /// problem (the rest wait for next time). Returns how many were sent.
  Future<int> sendPending() async {
    final uid = currentUserId();
    if (uid == null || _sending) return 0;
    _sending = true;
    var sent = 0;
    try {
      final drafts = [...await OfflineCache.readList(uid, OfflineCache.drafts)];
      for (final draft in [...drafts]) {
        if (draft['error'] != null) continue; // refused before: not retried
        try {
          await reports.createReportWithMedia(
            _toReport(draft),
            photos: [
              for (final p in (draft['photos'] as List? ?? const []))
                ?await _upload(Map<String, dynamic>.from(p as Map)),
            ],
            video: draft['video'] == null
                ? null
                : await _upload(
                    Map<String, dynamic>.from(draft['video'] as Map),
                  ),
          );
          drafts.remove(draft);
          sent++;
          await media.deleteDraft(draft['id'] as String);
        } on RepositoryException catch (e) {
          if (e.isNetworkError) break; // still offline: keep it and the rest
          if (e.reportWasSaved) {
            // The report exists; only some media failed. Never send twice.
            drafts.remove(draft);
            sent++;
          } else {
            // The server refused it (e.g. invalid). Keep it, don't retry.
            draft['error'] = e.message;
          }
        }
        // Save progress after every draft so nothing is sent twice.
        await OfflineCache.writeList(uid, OfflineCache.drafts, drafts);
      }
    } finally {
      _sending = false;
    }
    return sent;
  }

  Future<MediaUpload?> _upload(Map<String, dynamic> m) async {
    final bytes = await media.read(m['path'] as String);
    return bytes == null
        ? null
        : MediaUpload(bytes: bytes, extension: m['ext'] as String);
  }

  static NewIncidentReport _toReport(Map<String, dynamic> d) {
    final lat = (d['latitude'] as num?)?.toDouble();
    final lng = (d['longitude'] as num?)?.toDouble();
    return NewIncidentReport(
      category: ReportCategory.fromDb(d['category'] as String),
      description: d['description'] as String,
      campusArea: d['campus_area'] as String,
      locationDetail: d['location_detail'] as String?,
      latitude: lat,
      longitude: lng,
      locationSource: lat == null || lng == null
          ? LocationSource.none
          : (d['from_map'] == true ? LocationSource.map : LocationSource.gps),
    );
  }
}
