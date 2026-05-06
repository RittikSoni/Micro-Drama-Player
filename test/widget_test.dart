import 'package:flutter_test/flutter_test.dart';

import 'package:asg/main.dart';
import 'package:asg/player/micro_drama_feed_screen.dart';

void main() {
  // video_player lacks a test embedding — exercise this screen on simulator/device.
  testWidgets(
    'Micro-drama feed boots',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MicroDramaPlayerApp());
      await tester.pump();
      expect(find.byType(MicroDramaFeedScreen), findsOneWidget);
    },
    skip: true,
  );
}
