/// Pure-Dart Guild domain models & flat-file parsers (zero Flutter imports).
/// Covers Speak, Listen, Read, Write curated units and official Exam blueprints across 5 kingdoms x 6 languages.
library;

import '../app/lang.dart' as lang;

enum GuildWing { law, speak, listen, read, write, exam, practice }

String _trMap(Map<String, String> m, [String fallback = '']) => m[lang.code] ?? m['en'] ?? fallback;

bool _matchesBanner(String unitBanner, String activeBanner) {
  if (unitBanner.isEmpty || unitBanner == 'both' || unitBanner == 'all') return true;
  return unitBanner == activeBanner;
}

class SpeakUnit {
  final String id;
  final int tier;
  final String mode; // 'read_aloud' | 'respond'
  final String banner; // 'both' | 'toefl' | 'ielts'
  final Map<String, String> titles;
  final Map<String, String> prompts;
  final String say;
  final List<String> accept;
  final Map<String, String> tips;

  const SpeakUnit({
    required this.id,
    required this.tier,
    required this.mode,
    required this.banner,
    required this.titles,
    required this.prompts,
    required this.say,
    required this.accept,
    required this.tips,
  });

  String get title => _trMap(titles, id);
  String get prompt => _trMap(prompts, say);
  String get tip => _trMap(tips);
  bool matchesBanner(String b) => _matchesBanner(banner, b);
}

enum ListenExKind { fill, choose }

class ListenEx {
  final ListenExKind kind;
  final String prompt; // fill: Sentence with [answer].  choose: Question?
  final String answer;
  final String hint; // fill hint
  final List<String> wrongs; // choose distractors

  const ListenEx.fill(this.prompt, this.answer, this.hint) : kind = ListenExKind.fill, wrongs = const [];
  const ListenEx.choose(this.prompt, this.answer, this.wrongs) : kind = ListenExKind.choose, hint = '';

  (String, String, String) get gap {
    final a = prompt.indexOf('[');
    final b = prompt.indexOf(']');
    if (a < 0 || b < a) return (prompt, answer, '');
    return (prompt.substring(0, a), prompt.substring(a + 1, b), prompt.substring(b + 1));
  }
}

class ListenUnit {
  final String id;
  final int tier;
  final String banner;
  final double slowRate;
  final double normalRate;
  final Map<String, String> titles;
  final String audio;
  final List<ListenEx> exs;
  final Map<String, String> notes;

  const ListenUnit({
    required this.id,
    required this.tier,
    required this.banner,
    required this.slowRate,
    required this.normalRate,
    required this.titles,
    required this.audio,
    required this.exs,
    required this.notes,
  });

  String get title => _trMap(titles, id);
  String get note => _trMap(notes);
  bool matchesBanner(String b) => _matchesBanner(banner, b);
}

class ReadGloss {
  final String word;
  final Map<String, String> meanings;

  const ReadGloss(this.word, this.meanings);

  /// Respects clash/via automatically through [lang.meaning].
  String get meaning => meanings[lang.meaning] ?? meanings['en'] ?? (meanings.isEmpty ? '' : meanings.values.first);
}

class ReadQuestion {
  final Map<String, String> stems;
  final String answer;
  final List<String> wrongs;

  const ReadQuestion({required this.stems, required this.answer, required this.wrongs});

  String get stem => _trMap(stems);
}

class ReadUnit {
  final String id;
  final int tier;
  final String banner;
  final Map<String, String> titles;
  final String passage;
  final Map<String, ReadGloss> glosses;
  final List<ReadQuestion> questions;

  const ReadUnit({
    required this.id,
    required this.tier,
    required this.banner,
    required this.titles,
    required this.passage,
    required this.glosses,
    required this.questions,
  });

  String get title => _trMap(titles, id);
  String get plainPassage => passage.replaceAll('[', '').replaceAll(']', '');
  ReadGloss? glossOf(String token) => glosses[token];
  bool matchesBanner(String b) => _matchesBanner(banner, b);
}

class WriteRule {
  final int minWords;
  final int maxWords;
  final List<List<String>> keywords; // each item is a list of acceptable forms/stems

  const WriteRule({required this.minWords, required this.maxWords, required this.keywords});
}

class WriteUnit {
  final String id;
  final int tier;
  final String kind; // 'structured' | 'guided'
  final String banner;
  final Map<String, String> titles;
  final Map<String, String> prompts;
  final WriteRule rule;
  final String model;
  final Map<String, List<String>> rubrics;

  const WriteUnit({
    required this.id,
    required this.tier,
    required this.kind,
    required this.banner,
    required this.titles,
    required this.prompts,
    required this.rule,
    required this.model,
    required this.rubrics,
  });

  String get title => _trMap(titles, id);
  String get prompt => _trMap(prompts);
  List<String> get rubric => rubrics[lang.code] ?? rubrics['en'] ?? const [];
  bool matchesBanner(String b) => _matchesBanner(banner, b);
}

class ExamSection {
  final String wing; // 'read' | 'listen' | 'vocab' | 'law' | 'write' | 'speak'
  final int count;
  final String label;

  const ExamSection({required this.wing, required this.count, required this.label});
}

class ExamBlueprint {
  final String id;
  final String kingdom;
  final String mode; // 'quick' | 'full'
  final String banner; // 'all' | 'toefl' | 'ielts'
  final int minutes;
  final Map<String, String> names;
  final Map<String, String> descs;
  final Map<String, String> disclaimers;
  final List<ExamSection> sections;

  const ExamBlueprint({
    required this.id,
    required this.kingdom,
    required this.mode,
    required this.banner,
    required this.minutes,
    required this.names,
    required this.descs,
    required this.disclaimers,
    required this.sections,
  });

  String get name => _trMap(names, id);
  String get desc => _trMap(descs);
  String get disclaimer => _trMap(disclaimers);
  bool matchesBanner(String b) => _matchesBanner(banner, b);
  int get totalItems => sections.fold<int>(0, (s, x) => s + x.count);
}

class GuildBook {
  final String kingdom;
  final List<SpeakUnit> speak;
  final List<ListenUnit> listen;
  final List<ReadUnit> read;
  final List<WriteUnit> write;
  final List<ExamBlueprint> exams;

  const GuildBook({
    required this.kingdom,
    this.speak = const [],
    this.listen = const [],
    this.read = const [],
    this.write = const [],
    this.exams = const [],
  });

  static const empty = GuildBook(kingdom: '');

  List<SpeakUnit> speakFor(int tier, {String banner = 'toefl'}) => [
    for (final u in speak)
      if (u.tier == tier && u.matchesBanner(banner)) u,
  ];

  List<ListenUnit> listenFor(int tier, {String banner = 'toefl'}) => [
    for (final u in listen)
      if (u.tier == tier && u.matchesBanner(banner)) u,
  ];

  List<ReadUnit> readFor(int tier, {String banner = 'toefl'}) => [
    for (final u in read)
      if (u.tier == tier && u.matchesBanner(banner)) u,
  ];

  List<WriteUnit> writeFor(int tier, {String banner = 'toefl'}) => [
    for (final u in write)
      if (u.tier == tier && u.matchesBanner(banner)) u,
  ];

  List<ExamBlueprint> examsFor({String banner = 'toefl'}) => [
    for (final e in exams)
      if (e.matchesBanner(banner)) e,
  ];

  List<(String id, int tier)> unitsIn(GuildWing wing, {String banner = 'toefl'}) => switch (wing) {
    GuildWing.speak => [
      for (final u in speak)
        if (u.matchesBanner(banner)) (u.id, u.tier),
    ],
    GuildWing.listen => [
      for (final u in listen)
        if (u.matchesBanner(banner)) (u.id, u.tier),
    ],
    GuildWing.read => [
      for (final u in read)
        if (u.matchesBanner(banner)) (u.id, u.tier),
    ],
    GuildWing.write => [
      for (final u in write)
        if (u.matchesBanner(banner)) (u.id, u.tier),
    ],
    _ => const [],
  };

  Object? findUnit(GuildWing wing, String id) {
    switch (wing) {
      case GuildWing.speak:
        for (final u in speak) {
          if (u.id == id) return u;
        }
      case GuildWing.listen:
        for (final u in listen) {
          if (u.id == id) return u;
        }
      case GuildWing.read:
        for (final u in read) {
          if (u.id == id) return u;
        }
      case GuildWing.write:
        for (final u in write) {
          if (u.id == id) return u;
        }
      case GuildWing.law:
      case GuildWing.exam:
      case GuildWing.practice:
        return null;
    }
    return null;
  }

  static List<List<String>> _blocks(String text) {
    final blocks = <List<String>>[];
    var cur = <String>[];
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      if (line.startsWith('@')) {
        if (cur.isNotEmpty) blocks.add(cur);
        cur = [line];
      } else if (cur.isNotEmpty) {
        cur.add(line);
      }
    }
    if (cur.isNotEmpty) blocks.add(cur);
    return blocks;
  }

  static List<SpeakUnit> parseSpeak(String text, int tier) {
    final out = <SpeakUnit>[];
    for (final b in _blocks(text)) {
      final id = b.first.substring(1).trim();
      var banner = 'both';
      var mode = 'read_aloud';
      var say = '';
      var accept = <String>[];
      final titles = <String, String>{};
      final prompts = <String, String>{};
      final tips = <String, String>{};
      for (final line in b.skip(1)) {
        final p = line.split('|');
        switch (p[0]) {
          case 'banner' when p.length >= 2:
            banner = p[1].trim();
          case 'mode' when p.length >= 2:
            mode = p[1].trim();
          case 'title' when p.length >= 3:
            titles[p[1]] = p.sublist(2).join('|');
          case 'prompt' when p.length >= 3:
            prompts[p[1]] = p.sublist(2).join('|');
          case 'tip' when p.length >= 3:
            tips[p[1]] = p.sublist(2).join('|');
          case 'say' when p.length >= 2:
            say = p.sublist(1).join('|');
          case 'accept' when p.length >= 2:
            accept = [
              for (final a in p.sublist(1))
                if (a.trim().isNotEmpty) a.trim(),
            ];
        }
      }
      if (id.isNotEmpty && say.isNotEmpty) {
        out.add(
          SpeakUnit(
            id: id,
            tier: tier,
            mode: mode,
            banner: banner,
            titles: titles,
            prompts: prompts,
            say: say,
            accept: accept.isEmpty ? [say] : accept,
            tips: tips,
          ),
        );
      }
    }
    return out;
  }

  static List<ListenUnit> parseListen(String text, int tier) {
    final out = <ListenUnit>[];
    for (final b in _blocks(text)) {
      final id = b.first.substring(1).trim();
      var banner = 'both';
      var slow = 0.85;
      var norm = 1.0;
      var audio = '';
      final titles = <String, String>{};
      final notes = <String, String>{};
      final exs = <ListenEx>[];
      for (final line in b.skip(1)) {
        final p = line.split('|');
        switch (p[0]) {
          case 'banner' when p.length >= 2:
            banner = p[1].trim();
          case 'rate' when p.length >= 3:
            slow = double.tryParse(p[1]) ?? 0.85;
            norm = double.tryParse(p[2]) ?? 1.0;
          case 'title' when p.length >= 3:
            titles[p[1]] = p.sublist(2).join('|');
          case 'audio' when p.length >= 2:
            audio = p.sublist(1).join('|');
          case 'note' when p.length >= 3:
            notes[p[1]] = p.sublist(2).join('|');
          case 'ex' when p.length >= 4 && p[1] == 'fill':
            final raw = p[2];
            final m = RegExp(r'\[([^\[\]]+)\]').firstMatch(raw);
            final ans = m?.group(1) ?? '';
            exs.add(ListenEx.fill(raw, ans, p.sublist(3).join('|')));
          case 'ex' when p.length >= 5 && p[1] == 'choose':
            final wrongs = [
              for (final w in p[4].split(','))
                if (w.trim().isNotEmpty) w.trim(),
            ];
            exs.add(ListenEx.choose(p[2], p[3].trim(), wrongs));
        }
      }
      if (id.isNotEmpty && audio.isNotEmpty && exs.isNotEmpty) {
        out.add(
          ListenUnit(
            id: id,
            tier: tier,
            banner: banner,
            slowRate: slow,
            normalRate: norm,
            titles: titles,
            audio: audio,
            exs: exs,
            notes: notes,
          ),
        );
      }
    }
    return out;
  }

  static List<ReadUnit> parseRead(String text, int tier) {
    final out = <ReadUnit>[];
    for (final b in _blocks(text)) {
      final id = b.first.substring(1).trim();
      var banner = 'both';
      var passage = '';
      final titles = <String, String>{};
      final glosses = <String, ReadGloss>{};
      final questions = <ReadQuestion>[];
      for (final line in b.skip(1)) {
        final p = line.split('|');
        switch (p[0]) {
          case 'banner' when p.length >= 2:
            banner = p[1].trim();
          case 'title' when p.length >= 3:
            titles[p[1]] = p.sublist(2).join('|');
          case 'passage' when p.length >= 2:
            passage = p.sublist(1).join('|');
          case 'gloss' when p.length >= 4:
            final word = p[1].trim();
            final m = <String, String>{};
            for (final kv in p.sublist(2)) {
              final idx = kv.indexOf('=');
              if (idx > 0) m[kv.substring(0, idx).trim()] = kv.substring(idx + 1).trim();
            }
            glosses[word] = ReadGloss(word, m);
          case 'q' when p.length >= 15:
            final stems = <String, String>{};
            for (var i = 1; i <= 11; i += 2) {
              stems[p[i].trim()] = p[i + 1].trim();
            }
            final right = p[13].trim();
            final wrongs = [
              for (final w in p[14].split(','))
                if (w.trim().isNotEmpty) w.trim(),
            ];
            questions.add(ReadQuestion(stems: stems, answer: right, wrongs: wrongs));
        }
      }
      if (id.isNotEmpty && passage.isNotEmpty && questions.isNotEmpty) {
        out.add(
          ReadUnit(
            id: id,
            tier: tier,
            banner: banner,
            titles: titles,
            passage: passage,
            glosses: glosses,
            questions: questions,
          ),
        );
      }
    }
    return out;
  }

  static List<WriteUnit> parseWrite(String text, int tier) {
    final out = <WriteUnit>[];
    for (final b in _blocks(text)) {
      final id = b.first.substring(1).trim();
      var banner = 'both';
      var kind = tier <= 1 ? 'structured' : 'guided';
      var model = '';
      var minW = 16;
      var maxW = 140;
      final kws = <List<String>>[];
      final titles = <String, String>{};
      final prompts = <String, String>{};
      final rubrics = <String, List<String>>{};
      for (final line in b.skip(1)) {
        final p = line.split('|');
        switch (p[0]) {
          case 'banner' when p.length >= 2:
            banner = p[1].trim();
          case 'kind' when p.length >= 2:
            kind = p[1].trim();
          case 'title' when p.length >= 3:
            titles[p[1]] = p.sublist(2).join('|');
          case 'prompt' when p.length >= 3:
            prompts[p[1]] = p.sublist(2).join('|');
          case 'model' when p.length >= 2:
            model = p.sublist(1).join('|');
          case 'must' when p.length >= 2:
            for (final seg in p.sublist(1)) {
              if (seg.startsWith('min=')) {
                minW = int.tryParse(seg.substring(4)) ?? minW;
              } else if (seg.startsWith('max=')) {
                maxW = int.tryParse(seg.substring(4)) ?? maxW;
              } else if (seg.startsWith('kw=')) {
                final forms = [
                  for (final f in seg.substring(3).split(','))
                    if (f.trim().isNotEmpty) f.trim(),
                ];
                if (forms.isNotEmpty) kws.add(forms);
              }
            }
          case 'rubric' when p.length >= 3:
            rubrics[p[1]] = [
              for (final item in p.sublist(2).join('|').split(';'))
                if (item.trim().isNotEmpty) item.trim(),
            ];
        }
      }
      if (id.isNotEmpty && model.isNotEmpty) {
        out.add(
          WriteUnit(
            id: id,
            tier: tier,
            kind: kind,
            banner: banner,
            titles: titles,
            prompts: prompts,
            rule: WriteRule(minWords: minW, maxWords: maxW, keywords: kws),
            model: model,
            rubrics: rubrics,
          ),
        );
      }
    }
    return out;
  }

  static List<ExamBlueprint> parseExam(String text, String kingdom) {
    final out = <ExamBlueprint>[];
    for (final b in _blocks(text)) {
      final id = b.first.substring(1).trim();
      var mode = 'quick';
      var banner = 'all';
      var minutes = 10;
      final names = <String, String>{};
      final descs = <String, String>{};
      final discs = <String, String>{};
      final sections = <ExamSection>[];
      for (final line in b.skip(1)) {
        final p = line.split('|');
        switch (p[0]) {
          case 'mode' when p.length >= 2:
            mode = p[1].trim();
          case 'banner' when p.length >= 2:
            banner = p[1].trim();
          case 'minutes' when p.length >= 2:
            minutes = int.tryParse(p[1].trim()) ?? 10;
          case 'name' when p.length >= 3:
            names[p[1]] = p.sublist(2).join('|');
          case 'desc' when p.length >= 3:
            descs[p[1]] = p.sublist(2).join('|');
          case 'disclaimer' when p.length >= 3:
            discs[p[1]] = p.sublist(2).join('|');
          case 'section' when p.length >= 4:
            sections.add(
              ExamSection(wing: p[1].trim(), count: int.tryParse(p[2].trim()) ?? 1, label: p.sublist(3).join('|')),
            );
        }
      }
      if (id.isNotEmpty && sections.isNotEmpty) {
        out.add(
          ExamBlueprint(
            id: id,
            kingdom: kingdom,
            mode: mode,
            banner: banner,
            minutes: minutes,
            names: names,
            descs: descs,
            disclaimers: discs,
            sections: sections,
          ),
        );
      }
    }
    return out;
  }
}
