import 'report_status.dart';

/// One step of a report's progress (table report_status_history):
/// the status it reached, when, and the Campus Safety team's note.
class ReportStatusStep {
  const ReportStatusStep({
    required this.status,
    required this.changedAt,
    this.note,
  });

  final ReportStatus status;
  final DateTime changedAt;
  final String? note;

  static const String selectColumns = 'status, note, changed_at';

  factory ReportStatusStep.fromJson(Map<String, dynamic> json) {
    final note = (json['note'] as String?)?.trim();
    return ReportStatusStep(
      status: ReportStatus.fromDb(json['status'] as String),
      changedAt: DateTime.parse(json['changed_at'] as String).toLocal(),
      note: note == null || note.isEmpty ? null : note,
    );
  }

  /// The latest step for each status, e.g. to label a fixed
  /// Pending / In Progress / Resolved timeline.
  static Map<ReportStatus, ReportStatusStep> latestByStatus(
    Iterable<ReportStatusStep> steps,
  ) {
    final map = <ReportStatus, ReportStatusStep>{};
    for (final step in steps) {
      final seen = map[step.status];
      if (seen == null || !step.changedAt.isBefore(seen.changedAt)) {
        map[step.status] = step;
      }
    }
    return map;
  }
}
