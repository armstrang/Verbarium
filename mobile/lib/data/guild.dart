/// Asset loader & deterministic drill generator for Guild (Flutter rootBundle + Deck/LawBook synthesis).
library;

import 'dart:math';

import 'package:flutter/services.dart' show AssetManifest, rootBundle;

import 'deck.dart';
import 'guild_model.dart';
import 'law.dart';

export 'guild_model.dart';

class GuildLoader {
  static final Map<String, GuildBook> _cache = {};

  static Future<GuildBook> load(String kingdom) async {
    final hit = _cache[kingdom];
    if (hit != null) return hit;

    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets();

    Future<List<T>> loadWing<T>(String wing, List<T> Function(String text, int tier) parser) async {
      final prefix = 'assets/guild/$wing/$kingdom/';
      final files = assets.where((a) => a.startsWith(prefix) && a.endsWith('.txt')).toList()..sort();
      final items = <T>[];
      for (final f in files) {
        final base = f.split('/').last;
        final tier = int.tryParse(base.split('-').first);
        if (tier == null) continue;
        items.addAll(parser(await rootBundle.loadString(f), tier));
      }
      return items;
    }

    final speak = await loadWing('speak', GuildBook.parseSpeak);
    final listen = await loadWing('listen', GuildBook.parseListen);
    final read = await loadWing('read', GuildBook.parseRead);
    final write = await loadWing('write', GuildBook.parseWrite);

    final examPath = 'assets/guild/exam/$kingdom.txt';
    final exams = assets.contains(examPath)
        ? GuildBook.parseExam(await rootBundle.loadString(examPath), kingdom)
        : const <ExamBlueprint>[];

    return _cache[kingdom] = GuildBook(
      kingdom: kingdom,
      speak: speak,
      listen: listen,
      read: read,
      write: write,
      exams: exams,
    );
  }
}

/// Deterministic dynamic item synthesis from Deck (words + sentences) and LawBook (decrees) for quick drills & exams.
class GuildDrillGenerator {
  static List<Word> pickVocabCloze(Deck deck, int maxTier, int count, int seed, {bool british = false}) {
    final pool = [
      for (var t = 1; t <= max(1, maxTier); t++) ...deck.tier(t),
    ]..shuffle(Random(seed));
    return pool.take(count).toList();
  }

  static List<(Decree, Ex)> pickLawItems(LawBook law, int maxTier, int count, int seed) {
    final pool = <(Decree, Ex)>[];
    for (final d in law.decrees) {
      if (d.tier > maxTier) continue;
      for (final ex in d.exs) {
        if (ex.kind == ExKind.fill || ex.kind == ExKind.choose || ex.kind == ExKind.fix || ex.kind == ExKind.listen) {
          pool.add((d, ex));
        }
      }
    }
    pool.shuffle(Random(seed));
    return pool.take(count).toList();
  }

  /// Generates a fast dictation prompt directly from a Deck sentence around target rank tier.
  static List<Word> pickDictationWords(Deck deck, int maxTier, int count, int seed) {
    final pool = [
      for (var t = 1; t <= max(1, maxTier); t++)
        for (final w in deck.tier(t))
          if (w.sentence.contains('___')) w,
    ]..shuffle(Random(seed + 17));
    return pool.take(count).toList();
  }
}
