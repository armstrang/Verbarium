import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/app/app.dart';
import 'package:verbarium/app/native.dart';
import 'package:verbarium/ui/art.dart';
import 'package:verbarium/ui/root.dart';

import 'screens_test.dart' as s;

/// A page that opens with a painted cover runs it up behind the status bar: white icons over the cover, the page's
/// own icons once it has scrolled away, and nothing but the cover ever under the clock.
void main() {
  const bar = 32.0;
  setUpAll(() async {
    App.phoneLanguage = () => 'id';
    Native.off = true;
    splashOn = false;
    await s.fonts();
  });

  Future<void> open(WidgetTester t, {String theme = 'light', bool onboarded = true}) async {
    s.phone(t);
    t.view.padding = const FakeViewPadding(top: bar * 2);
    t.view.viewPadding = const FakeViewPadding(top: bar * 2);
    await s.learner(t, theme: theme, onboarded: onboarded);
    await t.pumpWidget(const VerbariumApp());
    await s.beat(t, 900);
  }

  Brightness? icons() => SystemChrome.latestStyle?.statusBarIconBrightness;

  void onTop(WidgetTester t, String where) {
    expect(t.getTopLeft(find.byType(StoryCover)).dy, 0, reason: '$where: the cover starts at the edge of the screen');
    expect(icons(), Brightness.light, reason: '$where: white icons over the cover');
  }

  testWidgets('every tab’s cover and the arena’s reach the top edge, their buttons stay below the bar', (t) async {
    await open(t);
    onTop(t, 'Today');
    expect(t.getTopLeft(find.byIcon(Icons.tune)).dy, greaterThanOrEqualTo(bar));
    await s.shot(t, '98-status-bar-hari-ini');
    for (final (i, name) in const [(1, 'negeri'), (2, 'karakter'), (3, 'kronik')]) {
      Shell.tab.value = i;
      await s.beat(t, 900);
      onTop(t, name);
      await s.shot(t, '98-status-bar-$name');
    }
    await t.tap(find.text('Arena').last);
    await s.beat(t, 900);
    expect(t.getTopLeft(find.byType(StoryCover).last).dy, 0);
    expect(icons(), Brightness.light);
    expect(t.getTopLeft(find.byIcon(Icons.arrow_back)).dy, greaterThanOrEqualTo(bar));
    await s.shot(t, '98-status-bar-arena');
    Shell.tab.value = 0;
  });

  for (final (theme, after) in const [('light', Brightness.dark), ('dark', Brightness.light)]) {
    testWidgets('scrolled past the cover, the bar is the page’s own again ($theme)', (t) async {
      Shell.tab.value = 0;
      await open(t, theme: theme);
      onTop(t, theme);
      final end = t.getBottomLeft(find.byType(StoryCover)).dy;
      final list = find.byType(ListView).first;
      // the cover's last strip is under the bar: paper below it, and the page is cut between the two
      await t.drag(list, Offset(0, -(end - 10)), touchSlopY: 0);
      await s.beat(t);
      expect(icons(), after);
      final clip = find.descendant(of: find.byType(CoverPage), matching: find.byType(ClipPath)).first;
      Path shown() => t.widget<ClipPath>(clip).clipper!.getClip(t.getSize(clip));
      final path = shown();
      expect(path.contains(const Offset(100, 5)), isTrue, reason: 'the cover itself');
      expect(path.contains(const Offset(100, bar - 4)), isFalse, reason: 'the page does not run under the clock');
      expect(path.contains(const Offset(100, bar + 4)), isTrue);
      await s.shot(t, '98-status-bar-digulir-$theme');
      await t.drag(list, const Offset(0, -400), touchSlopY: 0);
      await s.beat(t);
      expect(icons(), after);
      expect(shown().contains(const Offset(100, 5)), isFalse);
      await t.drag(list, const Offset(0, 3000), touchSlopY: 0);
      await s.beat(t);
      onTop(t, 'back at the top');
    });
  }

  testWidgets('the first run’s cover reaches the top edge too', (t) async {
    await open(t, onboarded: false);
    onTop(t, 'first run');
    await s.shot(t, '98-status-bar-awal');
  });
}
