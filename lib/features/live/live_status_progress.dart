import 'package:flutter/material.dart';

import '../../data/models/report_status_step.dart';
import '../../data/repositories/incident_report_repository.dart';
import '../../preview/demo_data.dart' show formatDemoDate;

/// Loads a real report's progress steps (time + Campus Safety team note,
/// migration 0007) and hands them to [builder]. While loading, or if they
/// can't be read, [builder] gets an empty map so the plain timeline shows.
class LiveStatusProgress extends StatefulWidget {
  const LiveStatusProgress({
    super.key,
    required this.reportId,
    required this.repository,
    required this.builder,
  });

  final String reportId;
  final IncidentReportRepository repository;
  final Widget Function(Map<String, ReportStatusStep> steps) builder;

  @override
  State<LiveStatusProgress> createState() => _LiveStatusProgressState();
}

class _LiveStatusProgressState extends State<LiveStatusProgress> {
  late final Future<Map<String, ReportStatusStep>> _steps = _load();

  Future<Map<String, ReportStatusStep>> _load() async {
    try {
      final steps = await widget.repository.fetchStatusHistory(widget.reportId);
      // Keyed by step name (pending / inProgress / resolved), which is the
      // same in the database model and the student UI's status enums.
      return {
        for (final e in ReportStatusStep.latestByStatus(steps).entries)
          e.key.name: e.value,
      };
    } catch (_) {
      return const {};
    }
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<Map<String, ReportStatusStep>>(
        future: _steps,
        builder: (context, snapshot) =>
            widget.builder(snapshot.data ?? const {}),
      );
}

/// "19 Dec 2026 · 14:30" style, matching the comment times.
String formatStepTime(DateTime value) {
  final hours = value.hour.toString().padLeft(2, '0');
  final minutes = value.minute.toString().padLeft(2, '0');
  return '${formatDemoDate(value)} · $hours:$minutes';
}
