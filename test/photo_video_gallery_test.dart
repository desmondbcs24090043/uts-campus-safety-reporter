// Member 3: attached video shown in the same strip / full-screen viewer as
// the photos. No network: the video slide shows its safe error message.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:team_repo/preview/demo_report_photos.dart';
import 'package:team_repo/preview_integrated/preview_app_integrated.dart';

void main() {
  testWidgets('Video appears after the photos and opens in the same viewer', (
    tester,
  ) async {
    final photo = DemoReportPhoto.samples.first;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DemoAttachedPhotos(
            photos: [
              photo,
              const DemoReportPhoto.video('https://example.test/v.mp4', 'Clip'),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Video'), findsOneWidget);
    expect(find.text('Tap a photo or video to view'), findsOneWidget);

    await tester.tap(find.byKey(const Key('live-report-video')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('report-photo-viewer')), findsOneWidget);
    expect(find.text('Video (2 of 2)'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous photo'));
    await tester.pumpAndSettle();
    expect(find.text('Photo 1 of 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Close photo'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('report-photo-viewer')), findsNothing);
  });

  testWidgets('Photos-only reports keep the old wording', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DemoAttachedPhotos(
            photos: DemoReportPhoto.samples.take(2).toList(),
          ),
        ),
      ),
    );
    expect(find.text('Tap a photo to enlarge'), findsOneWidget);
    expect(find.text('Video'), findsNothing);
  });
}
