import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/supabase_reports_adapter.dart';
import '../domain/reports_repository.dart';
import 'reports_event.dart';
import 'reports_state.dart';

class ReportsBloc extends Bloc<ReportsEvent, ReportsState> {
  /// [onlineChanges] and [beforeLoad] are optional (Member 5, live app only):
  /// when the device comes back online the list reloads, and [beforeLoad]
  /// first sends any reports saved offline. Previews and tests pass neither.
  ReportsBloc(
    this._repository, {
    Stream<bool>? onlineChanges,
    this.beforeLoad,
  }) : super(const ReportsInitial()) {
    on<ReportsRequested>(_load);
    on<ReportsStatusFilterChanged>((event, emit) {
      final current = state;
      if (current is ReportsLoaded) {
        emit(current.copyWithStatus(event.status));
      }
    });
    on<ReportsSearchChanged>((event, emit) {
      final current = state;
      if (current is ReportsLoaded) {
        emit(current.copyWithQuery(event.query));
      }
    });
    _onlineSub = onlineChanges?.listen((online) {
      if (online && !isClosed) add(const ReportsRequested(keepFilters: true));
    }, onError: (_) {});
  }

  final ReportsRepository _repository;
  final Future<void> Function()? beforeLoad;
  StreamSubscription<bool>? _onlineSub;

  Future<void> _load(ReportsRequested event, Emitter<ReportsState> emit) async {
    final current = state;
    // A refresh keeps the current list on screen instead of a spinner.
    if (current is! ReportsLoaded) emit(const ReportsLoading());
    try {
      // Sending saved drafts must never stop the list from loading.
      await beforeLoad?.call();
    } catch (_) {}
    try {
      final records = await _repository.fetchMyReports();
      final keep = event.keepFilters && current is ReportsLoaded;
      final fromCache = switch (_repository) {
        CachedReportsSource(:final lastLoadFromCache) => lastLoadFromCache,
        _ => false,
      };
      emit(
        ReportsLoaded(
          records: records,
          statusFilter: keep ? current.statusFilter : null,
          query: keep ? current.query : '',
          isOffline: fromCache,
        ),
      );
    } catch (_) {
      // Do not expose raw database errors or personal data to students.
      emit(const ReportsFailure('Unable to load reports. Please try again.'));
    }
  }

  @override
  Future<void> close() async {
    await _onlineSub?.cancel();
    return super.close();
  }
}
