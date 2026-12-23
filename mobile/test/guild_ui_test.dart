import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/app/app.dart';
import 'package:verbarium/app/native.dart';
import 'package:verbarium/data/store.dart';
import 'package:verbarium/ui/guild.dart';
import 'package:verbarium/ui/guild_speak.dart';
import 'package:verbarium/ui/root.dart';

import 'screens_test.dart' as s;

void main() {
  setUpAll(() async {
    App.phoneLanguage = () => 'id';
    Native.off = true;
    splashOn = false;
    await s.fonts();
  });

  testWidgets('Today keeps the 5-slot dock and GuildCard opens GuildHub with 3 sub-tabs', (tester) async {
    s.phone(tester);
    final app = await s.learner(tester, rank: 1, stage: 0, share: 0.2, banner: 'ielts');
    await tester.pumpWidget(const VerbariumApp());
    await s.beat(tester, 900);

    // Symmetric 5-slot dock stays intact
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Negeri'), findsOneWidget);
    expect(find.text('Arena'), findsOneWidget);
    expect(find.text('Karakter'), findsOneWidget);
    expect(find.text('Kronik'), findsOneWidget);
    expect(find.text('Guild'), findsNothing);

    // Scroll to GuildCard on Today and open GuildHub
    final guildCard = find.byType(GuildCard);
    await tester.scrollUntilVisible(guildCard, 250, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(guildCard);
    await s.beat(tester, 300);
    expect(find.text('Balai Serikat'), findsOneWidget);
    await tester.tap(guildCard);
    await s.beat(tester, 700);

    expect(find.byType(GuildHub), findsOneWidget);
    expect(find.textContaining('Aldmere · English'), findsOneWidget);
    expect(find.textContaining('IELTS Academic'), findsOneWidget);
    expect(find.text('Latihan'), findsOneWidget);
    expect(find.text('Hukum'), findsOneWidget);
    expect(find.text('Ujian'), findsOneWidget);

    await tester.tap(find.text('Ujian'));
    await s.beat(tester, 400);
    expect(find.textContaining('Buka Balai Ujian (IELTS Academic)'), findsOneWidget);

    await tester.runAsync(() => app.chooseBanner('toefl'));
    await s.beat(tester, 600);
    expect(find.textContaining('Buka Balai Ujian (TOEFL iBT)'), findsOneWidget);

    await tester.runAsync(() => app.chooseRealm('fr'));
    await s.beat(tester, 700);
    expect(find.textContaining('Beaumarais · Français'), findsOneWidget);
    expect(find.textContaining('Buka Balai Ujian (DELF & DALF)'), findsOneWidget);

    // Return to Shell and verify Chronicle shows Hikayat for the active kingdom (Beaumarais)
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

  testWidgets('Arena mounts ArenaGuildSection below FightCard and opens Panggung Tutur', (tester) async {
    s.phone(tester);
    await s.learner(tester, rank: 1, stage: 0, share: 0.3, banner: 'ielts');
    await tester.pumpWidget(const VerbariumApp());
    await s.beat(tester, 900);

    await tester.tap(find.text('Arena'));
    await s.beat(tester, 700);

    expect(find.text('Lawan Bandit Jalanan'), findsOneWidget);
    expect(find.byType(ArenaGuildSection), findsOneWidget);
    expect(find.text('BALAI SERIKAT'), findsOneWidget);
    expect(find.text('Panggung Tutur'), findsOneWidget);
    expect(find.text('Balai Dengar'), findsOneWidget);
    expect(find.text('Balai Baca'), findsOneWidget);
    expect(find.text('Balai Tulis'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Lapangan Latihan & Buronan'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Balai Ujian'), findsOneWidget);
    expect(find.text('Balai Hukum'), findsOneWidget);
    expect(find.text('Lapangan Latihan & Buronan'), findsOneWidget);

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
