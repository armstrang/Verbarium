import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/app/app.dart';
import 'package:verbarium/app/native.dart';
import 'package:verbarium/data/store.dart';
import 'package:verbarium/ui/art.dart';
import 'package:verbarium/ui/guild.dart';
import 'package:verbarium/ui/guild_exam.dart';
import 'package:verbarium/ui/guild_speak.dart';
import 'package:verbarium/ui/law.dart';
import 'package:verbarium/ui/root.dart';

import 'screens_test.dart' as s;

void main() {
  setUpAll(() async {
    App.phoneLanguage = () => 'id';
    Native.off = true;
    splashOn = false;
    await s.fonts();
  });

  testWidgets('Today keeps clean 5-slot dock with LawCard, no GuildCard, and Arena dock gold dot', (tester) async {
    s.phone(tester);
    await s.learner(tester, rank: 1, stage: 0, share: 0.2, banner: 'ielts');
    await tester.pumpWidget(const VerbariumApp());
    await s.beat(tester, 900);

    // Symmetric 5-slot dock stays intact
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Negeri'), findsOneWidget);
    expect(find.text('Arena'), findsOneWidget);
    expect(find.text('Karakter'), findsOneWidget);
    expect(find.text('Kronik'), findsOneWidget);
    expect(find.text('Guild'), findsNothing);

    // Gold dot appears on the raised Arena medallion when Guild has due items / fight open
    GuildDue.count.value = 3;
    await s.beat(tester, 200);
    expect(find.byKey(const Key('arena-dock-dot')), findsOneWidget);

    // Today stays clean: LawCard present, GuildCard removed
    await tester.scrollUntilVisible(
      find.byType(LawCard),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(LawCard), findsOneWidget);
    expect(find.text('Balai Serikat'), findsNothing);

    GuildDue.count.value = 0;
    await tester.pumpWidget(const SizedBox.shrink());
    await s.beat(tester);
  });

  testWidgets('Arena is sole Guild home with painted icons, banner/realm sync, StoryCover wings, and Hikayat', (
    tester,
  ) async {
    s.phone(tester);
    final app = await s.learner(tester, rank: 1, stage: 0, share: 0.3, banner: 'ielts');
    await tester.pumpWidget(const VerbariumApp());
    await s.beat(tester, 900);

    await tester.tap(find.text('Arena'));
    await s.beat(tester, 700);

    expect(find.text('Lawan Bandit Jalanan'), findsOneWidget);
    expect(find.byType(ArenaGuildSection), findsOneWidget);
    expect(find.text('BALAI SERIKAT'), findsOneWidget);
    expect(find.textContaining('Aldmere · IELTS Academic'), findsWidgets);
    expect(find.text('Panggung Tutur'), findsOneWidget);
    expect(find.text('Balai Dengar'), findsOneWidget);
    expect(find.text('Balai Baca'), findsOneWidget);
    expect(find.text('Balai Tulis'), findsOneWidget);

    // Verify all 4 painted Guild wing icons are rendered in Arena
    final artNames = tester.widgetList<Art>(find.byType(Art)).map((a) => a.name).toSet();
    expect(artNames, containsAll(['guild-speak', 'guild-listen', 'guild-read', 'guild-write']));

    // Verify banner & realm sync inside ArenaGuildSection
    await tester.runAsync(() => app.chooseBanner('toefl'));
    await s.beat(tester, 600);
    expect(find.textContaining('Aldmere · TOEFL iBT'), findsWidgets);

    await tester.runAsync(() => app.chooseRealm('fr'));
    await s.beat(tester, 700);
    expect(find.textContaining('Beaumarais · DELF & DALF'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Lapangan Latihan & Buronan'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Balai Ujian'), findsOneWidget);
    expect(find.text('Balai Hukum'), findsOneWidget);
    expect(find.text('Lapangan Latihan & Buronan'), findsOneWidget);

    // Open Balai Ujian -> verify StoryCover lobby
    await tester.ensureVisible(find.text('Balai Ujian'));
    await s.beat(tester, 200);
    await tester.tap(find.text('Balai Ujian'));
    await s.beat(tester, 700);
    expect(find.byType(GuildExamPage), findsOneWidget);
    expect(find.byType(StoryCover), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await s.beat(tester, 600);

    // Open Panggung Tutur -> verify StoryCover list view & rank+1 tier unlock (Knight open for Squire)
    await tester.scrollUntilVisible(
      find.text('Panggung Tutur'),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Panggung Tutur'));
    await s.beat(tester, 200);
    await tester.tap(find.text('Panggung Tutur'));
    await s.beat(tester, 700);
    expect(find.byType(GuildSpeakPage), findsOneWidget);
    expect(find.byType(StoryCover), findsOneWidget);
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await s.beat(tester, 350);
    expect(find.text('Squire'), findsWidgets);
    await tester.tap(find.text('Squire').last);
    await s.beat(tester, 300);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await s.beat(tester, 600);

    // Scroll Arena back to top and return to Shell to verify Chronicle shows Hikayat Beaumarais
    await tester.scrollUntilVisible(
      find.byIcon(Icons.arrow_back),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byIcon(Icons.arrow_back));
    await s.beat(tester, 200);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await s.beat(tester, 600);
    await tester.tap(find.text('Kronik'));
    await s.beat(tester, 700);
    await tester.scrollUntilVisible(
      find.text('Hikayat Beaumarais'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Hikayat Beaumarais'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await s.beat(tester);
  });

  test('Store.fromBackup accepts valid guild saves and rejects malformed guild rows', () {
    final valid = jsonEncode({
      'v': 2,
      'guild': {
        'u': {
          'en-s-0-1': [4.2, 1794300000000, 2, 0, 1794213600000, 1, 5.1],
        },
        '@': {'speak:0': 2},
        'doneDay': {'20261110': 2},
        'ex': [
          {
            't': 1794213600000,
            'mode': 'quick',
            'tier': 1,
            'score': 82,
            'skills': {'v': 80, 'l': 85, 'r': 90, 'w': 75, 's': 80},
          },
        ],
      },
    });
    expect(Store.fromBackup(valid), isNotNull);

    final badMemory = jsonEncode({
      'v': 2,
      'guild': {
        'u': {
          'en-s-0-1': [4.2, 'bad-timestamp'],
        },
      },
    });
    expect(Store.fromBackup(badMemory), isNull);

    final badExam = jsonEncode({
      'v': 2,
      'guild': {
        'ex': [
          {'t': 1794213600000, 'mode': 'quick', 'tier': 1, 'score': 'high'},
        ],
      },
    });
    expect(Store.fromBackup(badExam), isNull);

    final validEvent = jsonEncode({
      'v': 2,
      'set': {},
      'game': {'gd': '20261110', 'gn': 3},
      'ev': [
        {'k': 'guild_exam', 't': 1794213600000, 'r': 1, 's': 85, 'm': 'IELTS Academic'},
      ],
    });
    expect(Store.fromBackup(validEvent), isNotNull);
  });
}
