import '../../../data/repositories/incident_report_repository.dart';
import '../../../data/repositories/repository_exception.dart';
import '../../../data/models/incident_report.dart';
import '../../../data/models/report_status.dart' as db;
import '../../offline/offline_cache.dart';
import '../domain/report_record.dart' as ui;
import '../domain/reports_repository.dart';

/// A [ReportsRepository] that can fall back to data saved on the device.
abstract class CachedReportsSource {
  /// True when the last [ReportsRepository.fetchMyReports] returned cached
  /// data because the server could not be reached.
  bool get lastLoadFromCache;
}

class SupabaseReportsAdapter implements ReportsRepository, CachedReportsSource {
  /// [currentUserId] turns on the offline cache (Member 5). Without it the
  /// adapter behaves exactly as before.
  SupabaseReportsAdapter(this._repository, {this.currentUserId});

  final IncidentReportRepository _repository;
  final String? Function()? currentUserId;

  @override
  bool lastLoadFromCache = false;

  @override
  Future<List<ui.ReportRecord>> fetchMyReports() async {
    final userId = currentUserId?.call();
    try {
      final reports = await _repository.fetchMyReports();
      lastLoadFromCache = false;
      if (userId != null) {
        await OfflineCache.writeList(
            userId, OfflineCache.reports, [for (final r in reports) r.toJson()]);
      }
      return reports.map(toRecord).toList(growable: false);
    } on RepositoryException catch (e) {
      // Only a connection problem falls back to the cache, and only to the
      // cache of the student who is signed in now.
      if (!e.isNetworkError || userId == null) rethrow;
      final cached = await OfflineCache.readList(userId, OfflineCache.reports);
      if (cached.isEmpty) rethrow;
      lastLoadFromCache = true;
      return cached
          .map((json) => toRecord(IncidentReport.fromJson(json)))
          .toList(growable: false);
    }
  }

  static ui.ReportRecord toRecord(IncidentReport report) {
    return ui.ReportRecord(
      id: report.id,
      title: report.category.label,
      category: report.category.label,
      // Coordinates are optional since migration 0004 (text-only location).
      location: report.hasCoordinates
          ? '${report.latitude!.toStringAsFixed(5)}, '
              '${report.longitude!.toStringAsFixed(5)}'
          : report.locationLabel,
      description: report.description,
      status: switch (report.status) {
        db.ReportStatus.pending => ui.ReportStatus.pending,
        db.ReportStatus.inProgress => ui.ReportStatus.inProgress,
        db.ReportStatus.resolved => ui.ReportStatus.resolved,
      },
      createdAt: report.createdAt,
      reference: report.reportCode,
    );
  }
}
