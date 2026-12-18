import '../domain/report_record.dart';

sealed class ReportsEvent {
  const ReportsEvent();
}

// Can be used for initial loading and explicit refresh.
// An explicit refresh (the Reload button) clears the filter and search;
// the automatic reload when the phone comes back online keeps them.
final class ReportsRequested extends ReportsEvent {
  const ReportsRequested({this.keepFilters = false});
  final bool keepFilters;
}

final class ReportsStatusFilterChanged extends ReportsEvent {
  const ReportsStatusFilterChanged(this.status);
  final ReportStatus? status; // null means All.
}

final class ReportsSearchChanged extends ReportsEvent {
  const ReportsSearchChanged(this.query);
  final String query;
}
