import 'package:connectivity_plus/connectivity_plus.dart';

/// Is the device online? Pages and BLoCs take this as an optional dependency,
/// so tests and previews (which pass nothing) never touch the plugin.
abstract class NetworkStatus {
  Future<bool> isOffline();

  /// Emits `true` when the device comes back online, `false` when it drops.
  Stream<bool> get onlineChanges;
}

/// Real implementation backed by connectivity_plus (Android, iOS and web).
class ConnectivityNetworkStatus implements NetworkStatus {
  ConnectivityNetworkStatus([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  static bool _online(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);

  @override
  Future<bool> isOffline() async {
    try {
      return !_online(await _connectivity.checkConnectivity());
    } catch (_) {
      return false; // Unknown: let the request try and fail normally.
    }
  }

  @override
  Stream<bool> get onlineChanges =>
      _connectivity.onConnectivityChanged.map(_online).distinct();
}
