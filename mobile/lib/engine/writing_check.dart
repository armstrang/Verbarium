/// Offline two-layer evaluator for Balai Tulis (`write` wing):
///   Layer 1 (live & blocking before good score): word count range [minWords..maxWords], required inflected
///   keyword groups (`must|kw=...`), and anti-prompt-copy guard (<65% token overlap when prompt is long).
///   Layer 2 (manual rubric): 3-item localized checklist paired with the curated model answer.
library;

import '../data/guild_model.dart';
import 'fsrs.dart';

class KeywordStatus {
  final List<String> forms;
  final bool met;

  const KeywordStatus(this.forms, this.met);

  String get label => forms.first;
}

class WriteLayer1 {
  final int words;
  final bool lengthOk;
  final bool tooShort;
  final bool tooLong;
  final bool antiCopyOk;
  final List<KeywordStatus> keywords;

  const WriteLayer1({
    required this.words,
    required this.lengthOk,
    required this.tooShort,
    required this.tooLong,
    required this.antiCopyOk,
    required this.keywords,
  });

  bool get passed => lengthOk && antiCopyOk && keywords.every((k) => k.met);
}

class WriteGrade {
  final int fsrsGrade;
  final int xp;

  const WriteGrade(this.fsrsGrade, this.xp);
}

class WritingCheck {
  static final _wordRe = RegExp(r"[A-Za-zÀ-ÖØ-öø-ÿŒœß0-9]+(?:[’'\-][A-Za-zÀ-ÖØ-öø-ÿŒœß0-9]+)*");

  static const _foldMap = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ñ': 'n', 'ç': 'c', 'ß': 'ss', 'œ': 'oe',
  };

  static String fold(String s) {
    final buf = StringBuffer();
    for (final rune in s.toLowerCase().replaceAll('’', "'").runes) {
      final ch = String.fromCharCode(rune);
      buf.write(_foldMap[ch] ?? ch);
    }
    return buf.toString();
  }

  static List<String> tokenize(String text) => [
    for (final m in _wordRe.allMatches(text)) m.group(0)!,
  ];

  static int wordCount(String text) => _wordRe.allMatches(text).length;

  static bool _hasKeywordGroup(String foldedText, List<String> rawTokensFolded, List<String> forms) {
    for (final form in forms) {
      final f = fold(form);
      if (f.isEmpty) continue;
      if (f.contains(' ')) {
        if (foldedText.contains(f)) return true;
      } else {
        for (final tok in rawTokensFolded) {
          if (tok == f || (f.length >= 4 && tok.startsWith(f))) return true;
        }
        if (foldedText.contains(f)) return true;
      }
    }
    return false;
  }

  static bool _passesAntiCopy(List<String> foldedInputTokens, String prompt) {
    if (prompt.trim().isEmpty || foldedInputTokens.length < 8) return true;
    final pTokens = tokenize(prompt).map(fold).where((t) => t.length >= 4).toSet();
    if (pTokens.length < 6) return true;
    final uniqueInput = foldedInputTokens.where((t) => t.length >= 4).toSet();
    if (uniqueInput.isEmpty) return true;
    final overlap = uniqueInput.where(pTokens.contains).length / uniqueInput.length;
    return overlap <= 0.65;
  }

  static WriteLayer1 checkLayer1(String text, WriteRule rule, {String prompt = ''}) {
    final rawTokens = tokenize(text);
    final words = rawTokens.length;
    final foldedText = fold(text);
    final foldedTokens = [for (final t in rawTokens) fold(t)];

    final kwStatuses = [
      for (final grp in rule.keywords) KeywordStatus(grp, _hasKeywordGroup(foldedText, foldedTokens, grp)),
    ];

    final tooShort = words < rule.minWords;
    final tooLong = words > rule.maxWords;
    return WriteLayer1(
      words: words,
      lengthOk: !tooShort && !tooLong,
      tooShort: tooShort,
      tooLong: tooLong,
      antiCopyOk: _passesAntiCopy(foldedTokens, prompt),
      keywords: kwStatuses,
    );
  }

  static WriteGrade gradeLayer2(WriteLayer1 l1, List<bool> rubricChecks) {
    if (!l1.passed) return const WriteGrade(Fsrs.again, 2);
    final checked = rubricChecks.where((c) => c).length;
    if (checked >= 3) return const WriteGrade(Fsrs.good, 12);
    if (checked == 2) return const WriteGrade(Fsrs.hard, 8);
    return const WriteGrade(Fsrs.again, 4);
  }

  static const _connectors = <String, List<String>>{
    'en': [
      'however', 'although', 'because', 'therefore', 'moreover', 'while', 'whereas',
      'consequently', 'nevertheless', 'furthermore', 'since', 'despite', 'unless',
      'instead', 'finally', 'first', 'second', 'so', 'but', 'yet',
    ],
    'fr': [
      'cependant', 'pourtant', 'parce que', 'donc', 'bien que', 'tandis que', 'ainsi',
      'neanmoins', 'de plus', 'en effet', 'car', 'malgre', 'puisque', 'alors', 'enfin', 'mais',
    ],
    'de': [
      'jedoch', 'obwohl', 'weil', 'deshalb', 'ausserdem', 'wahrend', 'allerdings',
      'dennoch', 'daher', 'trotzdem', 'sodass', 'denn', 'stattdessen', 'schliesslich', 'aber',
    ],
    'es': [
      'sin embargo', 'aunque', 'porque', 'por lo tanto', 'ademas', 'mientras',
      'no obstante', 'asi que', 'ya que', 'a pesar de', 'por eso', 'finalmente', 'pero',
    ],
    'pt': [
      'no entanto', 'embora', 'porque', 'portanto', 'alem disso', 'enquanto',
      'contudo', 'assim', 'ja que', 'apesar de', 'por isso', 'finalmente', 'mas', 'porem',
    ],
  };

  static const _diacriticFixes = <String, Map<String, String>>{
    'fr': {'etre': 'être', 'tres': 'très', 'apres': 'après', 'ecole': 'école', 'francais': 'français', 'deja': 'déjà'},
    'de': {'fuer': 'für', 'koennen': 'können', 'muessen': 'müssen', 'ueber': 'über', 'moechte': 'möchte'},
    'es': {'tambien': 'también', 'despues': 'después', 'espanol': 'español', 'asi': 'así', 'ademas': 'además'},
    'pt': {'nao': 'não', 'tambem': 'também', 'voce': 'você', 'entao': 'então', 'portugues': 'português', 'alem': 'além'},
  };

  /// Offline grammar, mechanics, discourse-connector, and orthography coach (pure Dart, zero network).
  static WriteDiagnostics diagnose(String text, {required String kingdom, required int tier}) {
    final trimmed = text.trim();
    final tokens = tokenize(trimmed);
    final words = tokens.length;
    if (words == 0) {
      return const WriteDiagnostics(
        sentenceCount: 0,
        lexicalDiversity: 0,
        hasConnector: false,
        styleScore: 0,
        hints: [],
      );
    }

    final hints = <WriteHint>[];
    var score = 100;

    // 1. Capitalization at start
    final firstChar = trimmed.substring(0, 1);
    if (firstChar == firstChar.toLowerCase() && firstChar != firstChar.toUpperCase()) {
      hints.add(const WriteHint('cap_start', ''));
      score -= 10;
    }

    // 2. Terminal punctuation
    final lastChar = trimmed.substring(trimmed.length - 1);
    if (lastChar != '.' && lastChar != '!' && lastChar != '?') {
      hints.add(const WriteHint('end_punct', ''));
      score -= 10;
    }

    // 3. Consecutive duplicate words
    for (var i = 1; i < tokens.length; i++) {
      if (tokens[i].toLowerCase() == tokens[i - 1].toLowerCase()) {
        hints.add(WriteHint('dup_word', tokens[i]));
        score -= 10;
        break;
      }
    }

    // 4. Sentence count & lexical diversity
    final sentences = trimmed.split(RegExp(r'[.!?]+')).where((s) => s.trim().isNotEmpty).length;
    final uniqueLower = {for (final t in tokens) fold(t)};
    final diversity = uniqueLower.length / words;
    if (words >= 20 && diversity < 0.52) {
      hints.add(const WriteHint('low_variety', ''));
      score -= 10;
    }

    // 5. Discourse connectors (especially important at Knight/B1 and above)
    final folded = ' ${fold(trimmed)} ';
    final connList = _connectors[kingdom] ?? _connectors['en']!;
    final hasConnector = connList.any((c) => folded.contains(' $c '));
    if (tier >= 2 && words >= 18 && !hasConnector) {
      hints.add(WriteHint('add_connector', connList.take(3).join(' / ')));
      score -= 12;
    }

    // 6. Language-specific grammar & orthography checks
    if (kingdom == 'en') {
      if (RegExp(r'\bi\b').hasMatch(trimmed)) {
        hints.add(const WriteHint('en_cap_i', 'I'));
        score -= 8;
      }
      if (RegExp(r"\b(he|she|it)\s+don['’]t\b", caseSensitive: false).hasMatch(trimmed)) {
        hints.add(const WriteHint('en_sv_agree', "doesn't"));
        score -= 12;
      } else if (RegExp(r'\b(they|we)\s+was\b', caseSensitive: false).hasMatch(trimmed)) {
        hints.add(const WriteHint('en_sv_agree', 'were'));
        score -= 12;
      }
    } else {
      final fixes = _diacriticFixes[kingdom];
      if (fixes != null) {
        for (final t in tokens) {
          final low = t.toLowerCase();
          if (fixes.containsKey(low)) {
            hints.add(WriteHint('diacritic', '$t → ${fixes[low]}'));
            score -= 8;
            break;
          }
        }
      }
      if (kingdom == 'de' && words >= 10) {
        final internalCaps = tokens.skip(1).where((t) {
          final c = t.substring(0, 1);
          return c == c.toUpperCase() && c != c.toLowerCase();
        }).length;
        if (internalCaps == 0) {
          hints.add(const WriteHint('de_nouns', ''));
          score -= 10;
        }
      }
    }

    return WriteDiagnostics(
      sentenceCount: sentences,
      lexicalDiversity: diversity,
      hasConnector: hasConnector,
      styleScore: score.clamp(0, 100),
      hints: hints,
    );
  }
}

class WriteHint {
  final String code;
  final String detail;
  const WriteHint(this.code, this.detail);
}

class WriteDiagnostics {
  final int sentenceCount;
  final double lexicalDiversity;
  final bool hasConnector;
  final int styleScore;
  final List<WriteHint> hints;

  const WriteDiagnostics({
    required this.sentenceCount,
    required this.lexicalDiversity,
    required this.hasConnector,
    required this.styleScore,
    required this.hints,
  });
}
