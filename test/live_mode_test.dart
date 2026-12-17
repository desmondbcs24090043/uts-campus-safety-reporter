import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:team_repo/preview/live_mode.dart';

void main() {
  Future<bool> read(WidgetTester tester, Widget Function(Widget) wrap) async {
    late bool live;
    await tester.pumpWidget(wrap(Builder(builder: (context) {
      live = LiveMode.of(context);
      return const SizedBox();
    })));
    return live;
  }

  testWidgets('demo screens keep DEMO; the live app hides it', (tester) async {
    expect(await read(tester, (child) => child), isFalse);
    expect(
      await read(tester, (child) => LiveMode(isLive: true, child: child)),
      isTrue,
    );
  });
}
