// Hukum Negeri: the grammar of each kingdom, one Decree per point of grammar, read from
// `assets/law/<kingdom>/<tier>-<title>.txt` (tier 0 Peasant … 6 King). Everything in them is self-written.
//
// A file holds Decrees one after another. A Decree starts with `@ id` and is followed by lines:
//   name|<lang>|the Decree's name                      (one per interface language; `en` at least)
//   story|a few sentences, the forms in [brackets]     (the Chronicler's tale that opens the Decree, in the kingdom's
//                                                       own language)
//   rule|<lang>|the rule, at most 40 words             (one per interface language; `en` at least)
//   link|past                                           (optional: the kind of slip in a vocabulary gap it answers)
//   ex|<kind>|<fields…>                                 (an exercise; see [ExKind] for the fields of each kind)
// Lines starting with `#` are comments.
library;

import 'package:flutter/services.dart' show AssetManifest, rootBundle;

import '../app/lang.dart' as lang;

/// The twelve kinds of exercise. Fields after `ex|<kind>|`:
///   fill    Sentence with [answer].|base form (shown in brackets after the gap)
///   choose  Sentence with [answer].|wrong,wrong,wrong
///   build   The whole sentence, in order (shuffled into tiles)
///   fix     Sentence with one {wrong} word.|the right word
///   change  Sentence to change.|what to change (past, negative, question, passive, plural, reported, formal, polite,
///           future, singular)|the changed sentence
///   match   left=right;left=right;left=right
///   sort    bin A,bin B[,bin C]|word,word;word,word[;word,word]    (the words of each bin, in the bins' order)
///   table   base form|person=form;person=form;…
///   listen  Sentence with [answer].                     (said by the phone's voice, offline; the missing word typed)
///   pair    the right sentence|the wrong one
///   why     a sentence that is right (the options are this Decree and two others of its tier)
///   write   the form required|a model sentence           (from the Knight on; checked for the form, judged by the
///                                                       learner against the model)
enum ExKind { fill, choose, build, fix, change, match, sort, table, listen, pair, why, write }

class Ex {
  final ExKind kind;
  final List<String> f;
  const Ex(this.kind, this.f);

  /// the sentence with the gap (fill, choose, listen): the part before the brackets, the answer, the part after
  (String, String, String) get gap {
    final s = f[0];
    final a = s.indexOf('['), b = s.indexOf(']');
    if (a < 0 || b < a) return (s, '', '');
    return (s.substring(0, a), s.substring(a + 1, b), s.substring(b + 1));
  }

  /// the sentence as it reads when complete
  String get plain => f[0].replaceAll('[', '').replaceAll(']', '').replaceAll('{', '').replaceAll('}', '');
}

class Decree {
  final String id;
  final int tier;
  final Map<String, String> names, rules;
  final String story;
  final List<String> links;
  final List<Ex> exs;
  const Decree(this.id, this.tier, this.names, this.rules, this.story, this.links, this.exs);

  String get name => names[lang.code] ?? names['en'] ?? id;
  String get rule => rules[lang.code] ?? rules['en'] ?? '';

  /// the kinds of exercise it has
  Set<ExKind> get kinds => {for (final e in exs) e.kind};
}

class LawBook {
  final String kingdom;
  final List<Decree> decrees;
  const LawBook(this.kingdom, this.decrees);

  static const empty = LawBook('', []);

  List<Decree> tier(int t) => [
    for (final d in decrees)
      if (d.tier == t) d,
  ];

  Decree? byId(String id) {
    for (final d in decrees) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// the Decree that answers a kind of slip in a vocabulary gap ("past", "plural", …), lowest tier first
  Decree? forSlip(String kind) {
    for (final d in decrees) {
      if (d.links.contains(kind)) return d;
    }
    return null;
  }

  /// Reads one file of one tier. Lines that do not parse are skipped (check_law.py refuses them before a build).
  static List<Decree> parse(String text, int tier) {
    final out = <Decree>[];
    String? id;
    var names = <String, String>{}, rules = <String, String>{};
    var story = '';
    var links = <String>[];
    var exs = <Ex>[];
    void close() {
      if (id != null && exs.isNotEmpty) out.add(Decree(id, tier, names, rules, story, links, exs));
    }

    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      if (line.startsWith('@')) {
        close();
        id = line.substring(1).trim();
        names = {};
        rules = {};
        story = '';
        links = [];
        exs = [];
        continue;
      }
      final p = line.split('|');
      switch (p[0]) {
        case 'name' when p.length >= 3:
          names[p[1]] = p.sublist(2).join('|');
        case 'rule' when p.length >= 3:
          rules[p[1]] = p.sublist(2).join('|');
        case 'story' when p.length >= 2:
          story = p.sublist(1).join('|');
        case 'link' when p.length >= 2:
          links.add(p[1]);
        case 'ex' when p.length >= 3:
          final kind = ExKind.values.where((k) => k.name == p[1]);
          if (kind.isNotEmpty) exs.add(Ex(kind.first, p.sublist(2)));
      }
    }
    close();
    return out;
  }

  static final Map<String, LawBook> _cache = {};

  /// every Decree of a kingdom ('en' Aldmere, 'de', 'es', 'fr', 'pt'), in the order of the tiers and of the files
  static Future<LawBook> load(String kingdom) async {
    final hit = _cache[kingdom];
    if (hit != null) return hit;
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final files =
        manifest.listAssets().where((a) => a.startsWith('assets/law/$kingdom/') && a.endsWith('.txt')).toList()..sort();
    final decrees = <Decree>[];
    for (final f in files) {
      final name = f.split('/').last;
      final tier = int.tryParse(name.split('-').first);
      if (tier == null) continue;
      decrees.addAll(parse(await rootBundle.loadString(f), tier));
    }
    return _cache[kingdom] = LawBook(kingdom, decrees);
  }
}
