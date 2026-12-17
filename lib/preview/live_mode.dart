import 'package:flutter/widgets.dart';

/// Tells the shared screens whether they run with the real Supabase backend.
///
/// The "DEMO" labels belong to the demo (fixture) app only, so screens check
/// [LiveMode.of] and hide them in the live Student App. Without a [LiveMode]
/// above them, screens keep their demo behaviour.
class LiveMode extends InheritedWidget {
  const LiveMode({super.key, required this.isLive, required super.child});

  final bool isLive;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LiveMode>()?.isLive ?? false;

  @override
  bool updateShouldNotify(LiveMode oldWidget) => oldWidget.isLive != isLive;
}
