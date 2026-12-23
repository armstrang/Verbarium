import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:verbarium/ui/hikayat.dart';

void main() {
  test('all 5 kingdoms have 7 Hikayat tales covering ranks 0..6', () {
    for (final realm in ['en', 'fr', 'de', 'es', 'pt']) {
      final file = File('assets/hikayat/$realm.txt');
      expect(file.existsSync(), isTrue, reason: 'Missing assets/hikayat/$realm.txt');
      final tales = Tale.parse(file.readAsStringSync());
      expect(tales, hasLength(7), reason: '$realm should have 7 tales');
      expect([for (final t in tales) t.rank], [0, 1, 2, 3, 4, 5, 6], reason: '$realm ranks');
      for (final t in tales) {
        expect(t.title.trim(), isNotEmpty, reason: '$realm rank ${t.rank} title');
        expect(t.paragraphs.length, greaterThanOrEqualTo(4), reason: '$realm rank ${t.rank} paragraphs');
        final words = t.paragraphs.join(' ').split(RegExp(r'\s+')).length;
        expect(words, greaterThanOrEqualTo(75), reason: '$realm rank ${t.rank} word depth');
      }
    }
  });
}
