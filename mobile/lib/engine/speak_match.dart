/// Offline speaking transcript matcher (pure Dart, zero network).
/// Normalizes punctuation, typographic apostrophes, English/French contractions & elisions, and aligns STT
/// candidate transcripts against target phrases via Longest Common Subsequence to compute Good/Hard/Again grades.
library;

import 'dart:math';

import 'fsrs.dart';

enum SpeakTokenState { exact, close, missed }

class SpeakTokenDiff {
  final String word;
  final bool matched;
  final SpeakTokenState state;
  final String? heard;
  final double similarity;

  const SpeakTokenDiff(
    this.word,
    this.matched, {
    SpeakTokenState? state,
    this.heard,
    double? similarity,
  })  : state = state ?? (matched ? SpeakTokenState.exact : SpeakTokenState.missed),
        similarity = similarity ?? (matched ? 1.0 : 0.0);
}

class SpeakMatchResult {
  final double ratio;
  final int fsrsGrade;
  final int xp;
  final List<SpeakTokenDiff> diff;
  final String bestTranscript;

  const SpeakMatchResult({
    required this.ratio,
    required this.fsrsGrade,
    required this.xp,
    required this.diff,
    required this.bestTranscript,
  });

  /// Unique target words that were missed or only closely approximated, for targeted re-drilling.
  List<String> get weakWords {
    final seen = <String>{};
    final out = <String>[];
    for (final d in diff) {
      if (d.state != SpeakTokenState.exact && seen.add(d.word.toLowerCase())) {
        out.add(d.word);
      }
    }
    return out;
  }

  int get exactCount => diff.where((d) => d.state == SpeakTokenState.exact).length;
  int get closeCount => diff.where((d) => d.state == SpeakTokenState.close).length;
  int get missedCount => diff.where((d) => d.state == SpeakTokenState.missed).length;
}

class SpeakMatch {
  static const _foldMap = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ñ': 'n', 'ç': 'c', 'ß': 'ss', 'œ': 'oe',
  };

  static const _contractions = {
    "don't": 'do not',
    "doesn't": 'does not',
    "didn't": 'did not',
    "can't": 'cannot',
    "won't": 'will not',
    "wouldn't": 'would not',
    "couldn't": 'could not',
    "shouldn't": 'should not',
    "haven't": 'have not',
    "hasn't": 'has not',
    "hadn't": 'had not',
    "isn't": 'is not',
    "aren't": 'are not',
    "wasn't": 'was not',
    "weren't": 'were not',
    "i'm": 'i am',
    "you're": 'you are',
    "we're": 'we are',
    "they're": 'they are',
    "it's": 'it is',
    "that's": 'that is',
    "there's": 'there is',
    "what's": 'what is',
    "who's": 'who is',
    "let's": 'let us',
    "i've": 'i have',
    "you've": 'you have',
    "we've": 'we have',
    "they've": 'they have',
    "i'll": 'i will',
    "you'll": 'you will',
    "we'll": 'we will',
    "they'll": 'they will',
    "i'd": 'i would',
    "you'd": 'you would',
    "we'd": 'we would',
    "they'd": 'they would',
    "s'il": 's il',
  };

  static String foldAccents(String s) {
    final buf = StringBuffer();
    for (final rune in s.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      buf.write(_foldMap[ch] ?? ch);
    }
    return buf.toString();
  }

  static List<String> tokenize(String raw, {bool stripAccents = false}) {
    var s = raw.toLowerCase().replaceAll('’', "'");
    if (stripAccents) s = foldAccents(s);
    // expand common contractions
    for (final e in _contractions.entries) {
      s = s.replaceAll(RegExp('\\b${RegExp.escape(e.key)}\\b'), e.value);
    }
    // detach French/Romance leading elisions (l', d', j', m', t', s', n', c', qu')
    s = s.replaceAllMapped(RegExp(r"\b(l|d|j|m|t|s|n|c|qu)'([a-zà-öø-ÿœ])"), (m) => '${m[1]} ${m[2]}');
    // join non-elision intra-word apostrophes (e.g. aujourd'hui -> aujourdhui)
    s = s.replaceAll(RegExp(r"(?<=[a-z0-9à-öø-ÿœß])'(?=[a-z0-9à-öø-ÿœß])"), '');
    s = s.replaceAll(RegExp(r'[^a-z0-9à-öø-ÿœß]+'), ' ').trim();
    if (s.isEmpty) return const [];
    return s.split(RegExp(r'\s+'));
  }

  static Set<int> _lcsMatchedTargetIndices(List<String> target, List<String> spoken) {
    final m = target.length;
    final n = spoken.length;
    if (m == 0 || n == 0) return const {};
    final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));
    for (var i = 1; i <= m; i++) {
      for (var j = 1; j <= n; j++) {
        if (target[i - 1] == spoken[j - 1]) {
          dp[i][j] = dp[i - 1][j - 1] + 1;
        } else {
          dp[i][j] = max(dp[i - 1][j], dp[i][j - 1]);
        }
      }
    }
    final matched = <int>{};
    var i = m, j = n;
    while (i > 0 && j > 0) {
      if (target[i - 1] == spoken[j - 1]) {
        matched.add(i - 1);
        i--;
        j--;
      } else if (dp[i - 1][j] >= dp[i][j - 1]) {
        i--;
      } else {
        j--;
      }
    }
    return matched;
  }

  static double _levenshteinSimilarity(String a, String b) {
    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;
    final m = a.length;
    final n = b.length;
    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);
    for (var i = 1; i <= m; i++) {
      curr[0] = i;
      for (var j = 1; j <= n; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = min(min(prev[j] + 1, curr[j - 1] + 1), prev[j - 1] + cost);
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    final dist = prev[n];
    return 1.0 - dist / max(m, n);
  }

  static SpeakMatchResult evaluate(
    List<String> candidates,
    String primaryTarget, {
    List<String> accept = const [],
  }) {
    final targets = [primaryTarget, ...accept.where((a) => a.trim().isNotEmpty)];
    if (candidates.isEmpty) {
      final rawTokens = tokenize(primaryTarget);
      return SpeakMatchResult(
        ratio: 0,
        fsrsGrade: Fsrs.again,
        xp: 2,
        diff: [for (final t in rawTokens) SpeakTokenDiff(t, false, state: SpeakTokenState.missed, similarity: 0.0)],
        bestTranscript: '',
      );
    }

    var bestRatio = -1.0;
    var bestTranscript = candidates.first;
    var bestDiff = const <SpeakTokenDiff>[];

    for (final cand in candidates) {
      for (final tgt in targets) {
        final origTarget = tokenize(tgt);
        final foldedTarget = tokenize(tgt, stripAccents: true);
        final origCand = tokenize(cand);
        final foldedCand = tokenize(cand, stripAccents: true);
        if (foldedTarget.isEmpty) continue;

        final exactHits = _lcsMatchedTargetIndices(origTarget, origCand);
        final fuzzyHits = _lcsMatchedTargetIndices(foldedTarget, foldedCand);
        // Track matched spoken words so near-match alignment only considers unmatched spoken tokens
        final usedSpoken = <int>{};
        for (var i = 0; i < foldedTarget.length; i++) {
          if (exactHits.contains(i) || fuzzyHits.contains(i)) {
            final idx = foldedCand.indexWhere((s) => s == foldedTarget[i]);
            if (idx >= 0) usedSpoken.add(idx);
          }
        }

        // full weight for exact diacritics, 0.92 credit when only accent differed, 0.45 for phonetic near-miss
        var scoreSum = 0.0;
        final diff = <SpeakTokenDiff>[];
        for (var i = 0; i < origTarget.length; i++) {
          final isExact = exactHits.contains(i);
          final isFuzzy = fuzzyHits.contains(i);
          if (isExact) {
            scoreSum += 1.0;
            diff.add(SpeakTokenDiff(origTarget[i], true, state: SpeakTokenState.exact, similarity: 1.0));
          } else if (isFuzzy) {
            scoreSum += 0.92;
            diff.add(SpeakTokenDiff(origTarget[i], true, state: SpeakTokenState.close, similarity: 0.92));
          } else {
            // Look for a phonetically/orthographically close spoken word (>= 0.62 similarity, min len 3)
            var bestSim = 0.0;
            var bestIdx = -1;
            if (foldedTarget[i].length >= 3) {
              for (var j = 0; j < foldedCand.length; j++) {
                if (usedSpoken.contains(j) || foldedCand[j].length < 3) continue;
                final sim = _levenshteinSimilarity(foldedTarget[i], foldedCand[j]);
                if (sim > bestSim) {
                  bestSim = sim;
                  bestIdx = j;
                }
              }
            }
            if (bestIdx >= 0 && bestSim >= 0.62) {
              usedSpoken.add(bestIdx);
              scoreSum += 0.45 * bestSim;
              diff.add(
                SpeakTokenDiff(
                  origTarget[i],
                  false,
                  state: SpeakTokenState.close,
                  heard: origCand[bestIdx],
                  similarity: bestSim,
                ),
              );
            } else {
              diff.add(SpeakTokenDiff(origTarget[i], false, state: SpeakTokenState.missed, similarity: 0.0));
            }
          }
        }
        final r = scoreSum / origTarget.length;
        if (r > bestRatio) {
          bestRatio = r;
          bestTranscript = cand;
          bestDiff = diff;
        }
      }
    }

    final ratio = bestRatio.clamp(0.0, 1.0);
    final grade = ratio >= 0.85 ? Fsrs.good : (ratio >= 0.65 ? Fsrs.hard : Fsrs.again);
    final xp = grade == Fsrs.good ? 10 : (grade == Fsrs.hard ? 6 : 2);
    return SpeakMatchResult(
      ratio: ratio,
      fsrsGrade: grade,
      xp: xp,
      diff: bestDiff,
      bestTranscript: bestTranscript,
    );
  }

  /// Honest self-grading mapping for Shadowing fallback (never fabricates automatic voice score).
  static SpeakMatchResult fromShadowSelfGrade(int grade, String target) {
    final xp = grade == Fsrs.good ? 10 : (grade == Fsrs.hard ? 6 : 2);
    final ratio = grade == Fsrs.good ? 1.0 : (grade == Fsrs.hard ? 0.75 : 0.4);
    final tokens = tokenize(target);
    return SpeakMatchResult(
      ratio: ratio,
      fsrsGrade: grade,
      xp: xp,
      diff: [for (final t in tokens) SpeakTokenDiff(t, grade != Fsrs.again)],
      bestTranscript: '',
    );
  }
}
