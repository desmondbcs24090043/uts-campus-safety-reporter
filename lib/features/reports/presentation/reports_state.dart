import '../domain/report_record.dart';

sealed class ReportsState {
  const ReportsState();
}

final class ReportsInitial extends ReportsState {
  const ReportsInitial();
}

final class ReportsLoading extends ReportsState {
  const ReportsLoading();
}

final class ReportsLoaded extends ReportsState {
  ReportsLoaded({
    required List<ReportRecord> records,
    this.statusFilter,
    this.query = '',
    this.isOffline = false,
  }) : records = List<ReportRecord>.unmodifiable(records);

  final List<ReportRecord> records;
  final ReportStatus? statusFilter;
  final String query;

  /// True when [records] come from the on-device cache (no connection).
  final bool isOffline;

  List<ReportRecord> get visibleRecords {
    final term = query.trim().toLowerCase();
    return records.where((record) {
      final matchesStatus = statusFilter == null || record.status == statusFilter;
      final haystack = '${record.id} ${record.displayId} ${record.title} ${record.category} ${record.location}'.toLowerCase();
      return matchesStatus && (term.isEmpty || haystack.contains(term));
    }).toList(growable: false);
  }

  bool get hasNoReports => records.isEmpty;
  bool get hasNoMatchingReports => records.isNotEmpty && visibleRecords.isEmpty;

  ReportsLoaded copyWithQuery(String nextQuery) => ReportsLoaded(
        records: records,
        statusFilter: statusFilter,
        query: nextQuery,
        isOffline: isOffline,
      );

  ReportsLoaded copyWithStatus(ReportStatus? nextStatus) => ReportsLoaded(
        records: records,
        statusFilter: nextStatus,
        query: query,
        isOffline: isOffline,
      );
}

final class ReportsFailure extends ReportsState {
  const ReportsFailure(this.message);
  final String message;
}
