/// The game layer on top of the engine: experience and levels, combo, the four figures of the character, quests made
/// from the learner's own data, feats, gear, the enemies, and the daily advice. It never changes what the engine
/// knows about memory or rank: a title is still won only in a trial.
///
/// Everything is kept under the store key `game`:
///   xp, n (answers), cr (fast answers), bc (best combo), acc (last 100 answers), ms (average gap time),
///   wk {kind: [right, wrong]}, gear [ids], eq {slot: id}, feats [ids], title, dq/wq (daily and weekly quests),
///   jobs [job id per title held], hid {title: hidden job id}, bp (the build of the title being won: p, s, i, e and
///   what the hidden jobs look at), bt (the build of the whole journey), ld (day of the last answer)
library;

import 'dart:math';

import '../app/lang.dart';
import '../data/deck.dart';
import '../data/store.dart';
import 'engine.dart';
import 'jobs.dart';

class Gear {
  final String id, slot, _id, _en, _fromId, _fromEn;
  final int tone; // which colour the sprite takes (see ui/pixel.dart)
  const Gear(this.id, this.slot, this._id, this._en, this._fromId, this._fromEn, this.tone);
  String get name => tr(_id, _en);
  String get from => _fromId.isEmpty
      ? tr(
          'Bekal awal',
          'What you set out with',
          'Con lo que partiste',
          'Ce avec quoi tu es parti',
          'Womit du aufgebrochen bist',
          'Com o que você partiu',
        )
      : tr(
          'Rampasan dari $_fromId',
          'Taken from the $_fromEn',
          'Botín: ${tx(_fromEn)}',
          'Butin : ${tx(_fromEn)}',
          'Erbeutet von: $_fromEn',
          'Tomado de: $_fromEn',
        );
}

class Feat {
  final String id, _nameId, _nameEn, _textId, _textEn;
  final String? _titleId, _titleEn;
  const Feat(this.id, this._nameId, this._nameEn, this._textId, this._textEn, [this._titleId, this._titleEn]);
  String get name => tr(_nameId, _nameEn);
  String get text => tr(_textId, _textEn);
  String? get title => _titleId == null ? null : tr(_titleId, _titleEn!);
  bool named(String s) => s == id || s == _titleId || s == _titleEn;
}

class Enemy {
  final String _id, _en, sprite;
  final int tone;
  final bool boss;
  final String _threatId, _threatEn;
  const Enemy(this._id, this._en, this.sprite, this.tone, this.boss, [this._threatId = '', this._threatEn = '']);
  String get name => tr(_id, _en);

  /// one line of menace under the name
  String get threat => tr(_threatId, _threatEn);
}

class Quest {
  final String id;
  final int goal, xp;
  int prog;
  bool claimed;
  Quest(this.id, this.goal, this.xp, [this.prog = 0, this.claimed = false]);
  bool get done => prog >= goal;

  /// said in the language that is on now, so a quest made yesterday in another language still reads right
  String get text => switch (id) {
    'rev' => tr(
      'Ulang $goal kata',
      'Review $goal words',
      'Repasa $goal palabras',
      'Révise $goal mots',
      'Wiederhole $goal Wörter',
      'Revise $goal palavras',
    ),
    'new' => tr(
      'Pelajari $goal kata baru',
      'Learn $goal new words',
      'Aprende $goal palabras nuevas',
      'Apprends $goal nouveaux mots',
      'Lerne $goal neue Wörter',
      'Aprenda $goal palavras novas',
    ),
    'weak' => tr(
      'Rebut kembali $goal kata yang pernah kamu lupa',
      'Win back $goal words you once forgot',
      'Recupera $goal palabras que olvidaste',
      'Reconquiers $goal mots oubliés',
      'Hol $goal Wörter zurück, die du einmal vergessen hast',
      'Recupere $goal palavras que você esqueceu',
    ),
    'clean' => tr(
      'Isi $goal celah tanpa bantuan',
      'Fill $goal gaps without help',
      'Completa $goal huecos sin ayuda',
      'Remplis $goal trous sans aide',
      'Fülle $goal Lücken ohne Hilfe',
      'Preencha $goal lacunas sem ajuda',
    ),
    'combo' => tr(
      'Raih combo $goal',
      'Reach a combo of $goal',
      'Llega a un combo de $goal',
      'Atteins un combo de $goal',
      'Erreiche eine Kombo von $goal',
      'Chegue a um combo de $goal',
    ),
    'fast' => tr(
      'Jawab $goal celah di bawah enam detik',
      'Answer $goal gaps in under six seconds',
      'Responde $goal huecos en menos de seis segundos',
      'Réponds à $goal trous en moins de six secondes',
      'Beantworte $goal Lücken in unter sechs Sekunden',
      'Responda $goal lacunas em menos de seis segundos',
    ),
    'days5' => tr(
      'Belajar $goal hari dalam minggu ini',
      'Study on $goal days this week',
      'Estudia $goal días esta semana',
      'Étudie $goal jours cette semaine',
      'Lerne diese Woche an $goal Tagen',
      'Estude em $goal dias nesta semana',
    ),
    _ => tr(
      'Jawab $goal pertanyaan',
      'Answer $goal questions',
      'Responde $goal preguntas',
      'Réponds à $goal questions',
      'Beantworte $goal Fragen',
      'Responda $goal perguntas',
    ),
  };
  Map<String, dynamic> toJson() => {'id': id, 'g': goal, 'x': xp, 'p': prog, 'c': claimed ? 1 : 0};
  static Quest from(Map<String, dynamic> m) =>
      Quest(m['id'] as String, (m['g'] as num).toInt(), (m['x'] as num).toInt(), (m['p'] as num).toInt(), m['c'] == 1);
}

/// what one answer earned, for the screen to show
/// a week in figures, for the ledger on Monday
class Ledger {
  final int fresh, reviews, accuracy, days, harvest;
  final String? weak;
  const Ledger(this.fresh, this.reviews, this.accuracy, this.days, this.harvest, this.weak);
}

class Reward {
  final int xp, combo;
  final bool crit, levelUp;
  final List<String> news;

  /// this answer made the word solid for the first time: the harvest of the days in between
  final bool harvest;
  const Reward(this.xp, this.combo, this.crit, this.levelUp, this.news, {this.harvest = false});
}

class Game {
  static const gear = [
    Gear('w0', 'weapon', 'Tongkat kayu', 'Wooden stick', '', '', 0),
    Gear('w1', 'weapon', 'Senjata besi', 'Iron arms', 'Kepala Bandit', 'Bandit Chief', 1),
    Gear('w2', 'weapon', 'Senjata kesatria', 'Knightly arms', 'Ksatria Hitam', 'Black Knight', 2),
    Gear('w3', 'weapon', 'Senjata perak', 'Silver arms', 'Baron Tiran', 'Tyrant Baron', 3),
    Gear('w4', 'weapon', 'Senjata adipati', 'Ducal arms', 'Adipati Pengkhianat', 'Traitor Duke', 4),
    Gear('w5', 'weapon', 'Senjata raja', 'Royal arms', 'Naga Tua', 'Old Dragon', 5),
    Gear('w6', 'weapon', 'Senjata terkutuk', 'Cursed arms', 'Count Terkutuk', 'Cursed Count', 6),
    Gear('s1', 'shield', 'Perisai kayu', 'Wooden shield', 'Serigala Hutan', 'Forest Wolf', 0),
    Gear('s2', 'shield', 'Perisai besi', 'Iron shield', 'Bandit Jalanan', 'Highwayman', 1),
    Gear('s3', 'shield', 'Perisai baja', 'Steel shield', 'Tengkorak Penjaga', 'Skeleton Guard', 2),
    Gear('s4', 'shield', 'Perisai perak', 'Silver shield', 'Gargoyle', 'Gargoyle', 3),
    Gear('s5', 'shield', 'Perisai emas', 'Golden shield', 'Penjaga Takhta', 'Throne Guard', 5),
    Gear('s6', 'shield', 'Perisai tulang', 'Bone shield', 'Serigala Kelam', 'Dire Wolf', 6),
    Gear('c1', 'cloak', 'Jubah cokelat', 'Brown cloak', 'Babi Hutan', 'Wild Boar', 0),
    Gear('c2', 'cloak', 'Jubah hijau', 'Green cloak', 'Pemanah Liar', 'Wild Archer', 1),
    Gear('c3', 'cloak', 'Jubah merah', 'Red cloak', 'Penyihir Menara', 'Tower Sorcerer', 2),
    Gear('c4', 'cloak', 'Jubah biru', 'Blue cloak', 'Ksatria Bayangan', 'Shadow Knight', 3),
    Gear('c5', 'cloak', 'Jubah ungu', 'Purple cloak', 'Raja Bayangan', 'Shadow King', 4),
    Gear('c6', 'cloak', 'Jubah malam', 'Night cloak', 'Kelelawar Raksasa', 'Giant Bat', 6),
  ];

  /// per rank held (0..5): sub-boss I, sub-boss II, the boss of the coronation
  static const enemies = [
    [
      Enemy('Serigala Hutan', 'Forest Wolf', 'wolf', 0, false, 'Memburu yang ragu.', 'Hunts what hesitates.'),
      Enemy('Babi Hutan', 'Wild Boar', 'boar', 0, false, 'Menerjang setiap celah.', 'Charges through every gap.'),
      Enemy(
        'Kepala Bandit',
        'Bandit Chief',
        'bandit',
        0,
        true,
        'Merampas kata dari yang lengah.',
        'Robs the careless of their words.',
      ),
    ],
    [
      Enemy(
        'Bandit Jalanan',
        'Highwayman',
        'bandit',
        1,
        false,
        'Menunggu di tikungan jalan.',
        'Waits at the bend of the road.',
      ),
      Enemy('Pemanah Liar', 'Wild Archer', 'bandit', 2, false, 'Tak pernah meleset dua kali.', 'Never misses twice.'),
      Enemy(
        'Ksatria Hitam',
        'Black Knight',
        'knight',
        0,
        true,
        'Belum pernah mundur selangkah pun.',
        'Has never yielded a single step.',
      ),
    ],
    [
      Enemy(
        'Tengkorak Penjaga',
        'Skeleton Guard',
        'skeleton',
        0,
        false,
        'Masih berjaga setelah mati.',
        'Still on watch after death.',
      ),
      Enemy(
        'Penyihir Menara',
        'Tower Sorcerer',
        'mage',
        0,
        false,
        'Mengutuk setiap ejaan yang salah.',
        'Curses every wrong spelling.',
      ),
      Enemy(
        'Baron Tiran',
        'Tyrant Baron',
        'knight',
        1,
        true,
        'Menagih upeti dalam kata.',
        'Takes his tribute in words.',
      ),
    ],
    [
      Enemy('Serigala Kelam', 'Dire Wolf', 'wolf', 1, false, 'Lebih besar dari kudamu.', 'Larger than your horse.'),
      Enemy('Kelelawar Raksasa', 'Giant Bat', 'bat', 0, false, 'Datang bersama gelap.', 'Comes with the dark.'),
      Enemy(
        'Count Terkutuk',
        'Cursed Count',
        'count',
        0,
        true,
        'Tak tidur sejak seabad lalu.',
        'Has not slept for a century.',
      ),
    ],
    [
      Enemy(
        'Gargoyle',
        'Gargoyle',
        'gargoyle',
        0,
        false,
        'Batu yang menunggu kamu lengah.',
        'Stone that waits for you to slip.',
      ),
      Enemy(
        'Ksatria Bayangan',
        'Shadow Knight',
        'knight',
        2,
        false,
        'Meniru setiap gerakmu.',
        'Mirrors every move you make.',
      ),
      Enemy(
        'Adipati Pengkhianat',
        'Traitor Duke',
        'mage',
        1,
        true,
        'Bersumpah setia, lalu menikam.',
        'Swears loyalty, then strikes.',
      ),
    ],
    [
      Enemy(
        'Penjaga Takhta',
        'Throne Guard',
        'knight',
        3,
        false,
        'Pernah menjaga raja yang lebih hebat.',
        'Has guarded greater kings.',
      ),
      Enemy(
        'Raja Bayangan',
        'Shadow King',
        'skeleton',
        1,
        false,
        'Duduk di takhta yang kau incar.',
        'Sits on the throne you seek.',
      ),
      Enemy(
        'Naga Tua',
        'Old Dragon',
        'dragon',
        0,
        true,
        'Lebih tua dari bahasa itu sendiri.',
        'Older than language itself.',
      ),
    ],
  ];
  // what each fight leaves behind, rank by rank (the Count's road was added later, hence the sixes)
  static const _subDrops = ['s1', 'c1', 's2', 'c2', 's3', 'c3', 's6', 'c6', 's4', 'c4', 's5', 'c5'];
  static const _bossDrops = ['w1', 'w2', 'w3', 'w6', 'w4', 'w5'];

  static const feats = [
    Feat('first', 'Langkah pertama', 'The first step', 'Menjawab kata pertamamu', 'Answered your first word'),
    Feat(
      'n1000',
      'Seribu jawaban',
      'A thousand answers',
      'Menjawab 1.000 kali',
      'Answered 1,000 times',
      'Si Rajin',
      'the Diligent',
    ),
    Feat(
      's100',
      'Seratus kata kukuh',
      'A hundred solid words',
      '100 kata kukuh',
      '100 solid words',
      'Si Tekun',
      'the Steady',
    ),
    Feat(
      's500',
      'Lima ratus kata kukuh',
      'Five hundred solid words',
      '500 kata kukuh',
      '500 solid words',
      'Penjaga Kata',
      'Keeper of Words',
    ),
    Feat(
      's1000',
      'Seribu kata kukuh',
      'A thousand solid words',
      '1.000 kata kukuh',
      '1,000 solid words',
      'Empu Kata',
      'Master of Words',
    ),
    Feat(
      'streak7',
      'Tujuh hari',
      'Seven days',
      'Belajar 7 hari beruntun',
      'Studied 7 days in a row',
      'Si Setia',
      'the Faithful',
    ),
    Feat(
      'streak30',
      'Tiga puluh hari',
      'Thirty days',
      'Belajar 30 hari beruntun',
      'Studied 30 days in a row',
      'Yang Tak Tergoyahkan',
      'the Unshaken',
    ),
    Feat(
      'combo20',
      'Dua puluh beruntun',
      'Twenty in a row',
      'Combo 20 jawaban benar',
      'A combo of 20 right answers',
      'Si Teliti',
      'the Careful',
    ),
    Feat('crit50', 'Tangan cepat', 'Quick hand', '50 jawaban kritis', '50 critical answers', 'Si Cepat', 'the Swift'),
    Feat(
      'boss1',
      'Penakluk pertama',
      'First conquest',
      'Mengalahkan boss pertamamu',
      'Beat your first boss',
      'Penakluk',
      'the Conqueror',
    ),
    Feat(
      'perfect',
      'Tanpa cela',
      'Flawless',
      'Mengalahkan boss tanpa satu pun salah',
      'Beat a boss without a single miss',
      'Tanpa Cela',
      'the Flawless',
    ),
    Feat(
      'jobs3',
      'Tiga jalan',
      'Three paths',
      'Memegang tiga job berturut-turut',
      'Held three jobs in turn',
      'Sang Pengelana',
      'the Wayfarer',
    ),
    Feat(
      'secret',
      'Jalan tersembunyi',
      'A hidden path',
      'Menemukan satu job tersembunyi',
      'Found a hidden job',
      'Sang Penemu',
      'the Finder',
    ),
  ];

  static const critMs = 6000;

  final Store store;
  final Engine e;
  int combo = 0;

  Game(this.store, this.e) {
    // the harvest starts now: words already solid when it began count as harvested, so an update pours out no XP
    // for old work
    _g['hv'] ??= [
      for (final w in e.deck.words)
        if (e.solid(w)) w.id,
    ];
  }

  Map<String, dynamic> get _g => store.map('game');
  int _int(String k) => (_g[k] as num?)?.toInt() ?? 0;

  // ---------------------------------------------------------------- level

  int get xp => _int('xp');
  static int xpFor(int level) => 30 * (level - 1) * level;
  int get level {
    var l = 1;
    while (xpFor(l + 1) <= xp) {
      l++;
    }
    return l;
  }

  double get levelShare => (xp - xpFor(level)) / (xpFor(level + 1) - xpFor(level));
  int get toNext => xpFor(level + 1) - xp;

  bool _gain(int n) {
    final before = level;
    _g['xp'] = xp + n;
    store.touch();
    // every tenth level earns a stanza in the Chronicle
    for (var l = before + 1; l <= level; l++) {
      if (l % 10 == 0) e.note('level', e.rank, extra: {'l': l});
    }
    return level > before;
  }

  // ---------------------------------------------------------------- answers

  void _wk(String kind, bool right) {
    final wk = (_g['wk'] ??= <String, dynamic>{}) as Map<String, dynamic>;
    final l = (wk[kind] as List?)?.map((x) => (x as num).toInt()).toList() ?? [0, 0];
    l[right ? 0 : 1]++;
    if (l[0] + l[1] > 60) {
      l[0] = (l[0] * 0.8).round();
      l[1] = (l[1] * 0.8).round();
    }
    wk[kind] = l;
  }

  /// Call once per graded answer. [err]: '' none, 's' a spelling slip, 'f' the wrong form, 'm' meaning not known,
  /// 'o' wrong order. [ms] = time taken. Returns what to show.
  Reward onAnswer(
    Word w,
    Quiz quiz,
    Grade g,
    int ms, {
    String err = '',
    bool fresh = false,
    bool hadLapses = false,
    double stab = 0,
    bool hinted = false,
    double recall = -1,
    bool counted = false,
    bool repeat = false,
    bool honest = false,
    int firstKey = 0,
    int edits = 0,
  }) {
    final right = g != Grade.wrong;
    final news = <String>[];
    _g['n'] = _int('n') + 1;
    final today = Engine.studyDay(e.now());
    final firstToday = _g['ld'] != today;
    _g['ld'] = today;
    final hour = DateTime.fromMillisecondsSinceEpoch(e.now()).hour;
    final night = hour >= 22 || hour < 5;
    final acc = (_g['acc'] ??= <dynamic>[]) as List;
    acc.add(right ? 1 : 0);
    if (acc.length > 100) acc.removeRange(0, acc.length - 100);

    if (quiz == Quiz.cloze) {
      _wk('s', err != 's');
      if (w.inflected) _wk('f', err != 'f');
      _wk('m', err != 'm' && right);
      if (right && ms > 0) _g['ms'] = _int('ms') == 0 ? ms : (_int('ms') * 0.9 + ms * 0.1).round();
    } else if (quiz == Quiz.build) {
      _wk('o', right);
    } else {
      _wk('m', right);
    }
    final er = store.map('er');
    if (err.isEmpty && g == Grade.clean) {
      er.remove(w.id);
    } else if (err.isNotEmpty) {
      er[w.id] = err;
    }

    // an honest "I don't know" holds the combo where it was; only a wrong answer breaks it
    combo = right ? combo + 1 : (honest ? combo : 0);
    if (combo > _int('bc')) _g['bc'] = combo;
    final crit = right && quiz == Quiz.cloze && g == Grade.clean && ms > 0 && ms < critMs + 1000 * perk('critWin');
    if (crit) _g['cr'] = _int('cr') + 1;
    final cleanGap = quiz == Quiz.cloze && g == Grade.clean;
    final longHeld = right && !fresh && stab >= Engine.solidDays;

    var gain = 0;
    if (right) {
      gain = switch (quiz) {
        // 10 unaided, 7 after the hint button, 5 after a slip
        Quiz.cloze => g == Grade.clean ? 10 + perk('xpCloze') : (hinted ? 7 : 5),
        Quiz.build => 6 + perk('xpBuild'),
        Quiz.choice => 3 + perk('xpChoice'),
      };
      gain += min(5 + perk('comboCap'), combo ~/ 3);
      if (crit) gain += 3 + perk('critXp');
      if (cleanGap && w.inflected) gain += perk('formXp');
      if (longHeld) gain += perk('solidXp');
      if (hadLapses && cleanGap) gain += perk('lapseXp');
      if (night) gain += perk('nightXp');
      if (firstToday) gain += perk('dayXp');
      gain += perk('xpAll');
      // the same word again on the same day is practice: the memory has already counted it, so half the experience
      if (repeat) gain = max(1, gain ~/ 2);
    }
    // the harvest: a word solid for the first time (only time can do that, so cramming never gets here)
    var harvest = false;
    if (right && counted && e.solid(w) && !harvested.contains(w.id)) {
      harvest = true;
      ((_g['hv'] as List?) ?? (_g['hv'] = <dynamic>[])).add(w.id);
      final day = Engine.studyDay(e.now());
      final hd = (_g['hvd'] ??= <String, dynamic>{}) as Map;
      hd[day] = ((hd[day] as num?) ?? 0) + 1;
      gain += harvestXp;
      final word = w.id;
      news.add(
        tr(
          '“$word” kini kukuh. Panen +$harvestXp XP.',
          '“$word” is solid now. Harvest +$harvestXp XP.',
          '“$word” ya es firme. Cosecha +$harvestXp XP.',
          '« $word » est désormais ancré. Récolte +$harvestXp XP.',
          '„$word“ sitzt jetzt fest. Ernte +$harvestXp XP.',
          '“$word” agora é firme. Colheita +$harvestXp XP.',
        ),
      );
    }

    // the build: what kind of learner this answer shows. Each side is a running mean of how well, not how much
    // (see [side]); the counts below feed the hidden jobs only.
    _add('n', 1);
    if (night) _add('nt', 1);
    if (combo > _b('bc')) _bp['bc'] = combo;
    if (right && quiz == Quiz.cloze && ms > 0) {
      _add('cz', 1);
      _add('czms', ms);
    }
    final firstOfDay = _g['sd'] != Engine.studyDay(e.now());
    _g['sd'] = Engine.studyDay(e.now());
    if (quiz == Quiz.cloze && err != 'm' && (right || err == 's' || err == 'f')) {
      // precision: the word was known; was it written exactly, in the right form?
      _sample('p', err == 's' || err == 'f' ? 0 : 100, w.inflected ? 1.5 : 1);
    } else if (quiz == Quiz.build) {
      _sample('p', right ? 100 : 0, 0.5);
    }
    if (right && ms > 0 && quiz != Quiz.choice) {
      // swiftness: from a quick answer for its length to a slow one
      final fast = quiz == Quiz.cloze ? 2500 + 180 * w.id.length : 6000;
      _sample('s', (100 * (fast + 10000 - ms) / 10000).clamp(0.0, 100.0));
    }
    if (counted && recall >= 0 && !fresh) {
      // insight: remembering what had time to fade counts most
      _sample('i', right ? 100 : 0, 0.4 + 3 * (1 - recall).clamp(0.0, 1.0));
    }
    if (!right && quiz == Quiz.cloze) _sample('h', honest ? 100 : 0);
    if (firstOfDay) _sample('e', endurance.toDouble());
    // the fog of this title: how thick it got, and whether it was driven back under 20 after passing 100
    if (firstOfDay || _int('fq') % 10 == 0) {
      final due = e.dueCount;
      if (due > _b('fogmax')) _bp['fogmax'] = due;
      if (_b('fogmax') > Engine.gateShut && due < 20) _bp['fogclear'] = 1;
    }
    _g['fq'] = _int('fq') + 1;
    _signals(w, quiz, right, err, ms, firstKey, edits, honest);

    // quests
    for (final q in [...daily, ...weekly]) {
      if (q.done) continue;
      final before = q.prog;
      switch (q.id) {
        case 'rev':
          if (!fresh) q.prog++;
        case 'new':
          if (fresh) q.prog++;
        case 'combo':
          q.prog = max(q.prog, min(q.goal, combo));
        case 'clean':
          if (quiz == Quiz.cloze && g == Grade.clean) q.prog++;
        case 'weak':
          if (hadLapses && g == Grade.clean && quiz == Quiz.cloze) q.prog++;
        case 'fast':
          if (crit) q.prog++;
        case 'ans150':
          q.prog++;
      }
      if (q.prog != before && q.done) {
        news.add(
          tr(
            'Quest selesai: ${q.text}',
            'Quest done: ${q.text}',
            'Misión cumplida: ${q.text}',
            'Quête accomplie : ${q.text}',
            'Aufgabe erfüllt: ${q.text}',
            'Missão cumprida: ${q.text}',
          ),
        );
      }
    }
    _saveQuests();

    news.addAll(_bounty(w, quiz, g, counted));
    // rested: after days away, the experience of the way back counts twice until the pool is spent
    if (firstOfDay) _rest();
    final pool = _int('rx');
    if (gain > 0 && pool > 0) {
      final extra = min(gain, pool);
      _g['rx'] = pool - extra;
      gain += extra;
    }

    final up = gain > 0 && _gain(gain);
    if (up) news.add(_levelNews);
    news.addAll(_checkFeats());
    store.touch();
    return Reward(gain, combo, crit, up, news, harvest: harvest);
  }

  /// experience for a word becoming solid for the first time
  static const harvestXp = 15;

  /// words that have become solid at least once
  Set<String> get harvested => {...((_g['hv'] as List?) ?? const []).cast<String>()};

  /// how many more words are held than at the start of this week (the first look of the week is the mark)
  int vocabWeekGain(int size) {
    final m = (_g['vw'] ??= <String, dynamic>{}) as Map;
    final k = _weekKey;
    if (m[k] == null) {
      m
        ..clear()
        ..[k] = size;
      store.touch();
    }
    return size - (m[k] as num).toInt();
  }

  /// harvests on a day (yyyymmdd)
  int harvestOn(String day) => (((_g['hvd'] as Map?)?[day]) as num?)?.toInt() ?? 0;

  /// harvests in the seven days up to and including today
  int get harvestWeek {
    var n = 0;
    final d = DateTime.fromMillisecondsSinceEpoch(e.now() - Engine.dayTurn);
    for (var i = 0; i < 7; i++) {
      n += harvestOn(Engine.dayKey(d.subtract(Duration(days: i)).millisecondsSinceEpoch));
    }
    return n;
  }

  // ---------------------------------------------------------------- the bounty board and rest

  /// the Nemesis words of this kingdom: forgotten five times or more and not beaten yet
  List<Word> get nemeses => [
    for (final w in e.deck.words)
      if (e.hard(w) && !beaten.contains(w.id)) w,
  ];

  /// Nemesis words beaten: two clean gaps on two days in a row of reviews, after becoming one
  Set<String> get beaten => {...((_g['nmx'] as List?) ?? const []).cast<String>()};

  bool isNemesis(Word w) => e.hard(w) && !beaten.contains(w.id);

  List<String> _bounty(Word w, Quiz quiz, Grade g, bool counted) {
    if (!isNemesis(w) || !counted) return const [];
    final nm = (_g['nm'] ??= <String, dynamic>{}) as Map<String, dynamic>;
    if (g == Grade.wrong) {
      nm[w.id] = 0;
      return const [];
    }
    if (quiz != Quiz.cloze || g != Grade.clean) return const [];
    final n = ((nm[w.id] as num?)?.toInt() ?? 0) + 1;
    if (n < 2) {
      nm[w.id] = n;
      return const [];
    }
    nm.remove(w.id);
    final x = (_g['nmx'] ??= <dynamic>[]) as List;
    x.add(w.id);
    _gain(25);
    e.note('nemesis', e.rank, extra: {'w': w.id});
    final word = w.answer(false);
    return [
      tr(
        'Nemesis kalah: $word (+25 XP)',
        'Nemesis beaten: $word (+25 XP)',
        'Némesis vencido: $word (+25 XP)',
        'Némésis vaincu : $word (+25 XP)',
        'Nemesis besiegt: $word (+25 XP)',
        'Nêmesis vencido: $word (+25 XP)',
      ),
    ];
  }

  /// experience still counted twice after a time away (shown on Today)
  int get rested => _int('rx');

  /// the first answer of a study day: days away fill the pool, 60 XP for each day missed after the first, 300 at most
  void _rest() {
    final last = _g['rd'] as String?;
    final today = Engine.studyDay(e.now());
    _g['rd'] = today;
    if (last == null) return;
    final then = DateTime.tryParse('${last.substring(0, 4)}-${last.substring(4, 6)}-${last.substring(6)}');
    final now = DateTime.tryParse('${today.substring(0, 4)}-${today.substring(4, 6)}-${today.substring(6)}');
    if (then == null || now == null) return;
    final away = now.difference(then).inDays - 1;
    if (away >= 1) _g['rx'] = min(300, _int('rx') + 60 * away);
  }

  /// a flat reward outside the table: a gap got right after one miss (5), the answer typed once it was shown (1),
  /// the widget on the home screen (1-5). Touches nothing but experience.
  Reward bonus(int n) {
    if (n <= 0) return Reward(0, combo, false, false, const []);
    final up = _gain(n);
    store.touch();
    return Reward(n, combo, false, up, up ? [_levelNews] : const []);
  }

  /// a collocation card: counts for experience and the collocation figure only
  Reward onColloc(bool right) {
    _wk('c', right);
    combo = right ? combo + 1 : 0;
    final gain = right ? 4 + perk('xpColloc') + perk('xpAll') : 0;
    _sample('p', right ? 100 : 0, 0.5);
    _add('n', 1);
    final up = right && _gain(gain);
    store.touch();
    return Reward(gain, combo, false, up, up ? [_levelNews] : const []);
  }

  /// Guild wing completion (capped at 6 Build signals per study day so vocabulary stays primary).
  Reward recordGuild(
    String wing, {
    required double score,
    required int xp,
    double? speed,
    bool examDone = false,
    String? examLabel,
  }) {
    final s = score.clamp(0.0, 100.0);
    final day = Engine.studyDay(e.now());
    final gDay = _g['gd'] as String?;
    var gN = gDay == day ? (_g['gn'] as num?)?.toInt() ?? 0 : 0;
    if (gN < 6) {
      gN++;
      _g['gd'] = day;
      _g['gn'] = gN;
      switch (wing) {
        case 'law':
          _sample('p', s, 0.7);
        case 'write':
          _sample('p', s, 0.7);
          _sample('i', s, 0.6);
        case 'speak':
          _sample('p', s, 0.5);
          _sample('s', (speed ?? s).clamp(0.0, 100.0), 0.7);
        case 'listen':
          _sample('s', (speed ?? s).clamp(0.0, 100.0), 0.6);
          _sample('i', s, 0.6);
        case 'read':
          _sample('i', s, 0.8);
        case 'exam':
          _sample('e', s, 0.9);
      }
    }
    if (examDone) {
      e.note('guild_exam', e.rank, extra: {'s': s.round(), 'm': examLabel ?? 'exam'});
    }
    final bonus = (xp * (100 + perk('xpAll')) ~/ 100).clamp(0, 100);
    final up = bonus > 0 && _gain(bonus);
    store.touch();
    return Reward(bonus, combo, false, up, up ? [_levelNews] : const []);
  }

  String get _levelNews => tr(
    'Naik ke level $level',
    'Level $level reached',
    'Nivel $level alcanzado',
    'Niveau $level atteint',
    'Stufe $level erreicht',
    'Nível $level alcançado',
  );

  // ---------------------------------------------------------------- figures (0..100)

  int get accuracy {
    final acc = (_g['acc'] as List?) ?? const [];
    if (acc.isEmpty) return 0;
    return (100 * acc.where((x) => x == 1).length / acc.length).round();
  }

  int get memory {
    var total = 0;
    for (var t = 1; t <= e.learning; t++) {
      total += e.deck.tier(t).length;
    }
    return total == 0 ? 0 : min(100, (100 * e.solidTotal / total).round());
  }

  int get speed {
    final ms = _int('ms');
    if (ms == 0) return 0;
    return ((16000 - ms) / 120).round().clamp(0, 100);
  }

  int get activeDays14 {
    var n = 0;
    for (var i = 0; i < 14; i++) {
      final l = e.dayLog(Engine.studyDay(e.now() - i * Engine.day));
      if (l[0] + l[1] > 0) n++;
    }
    return n;
  }

  int get diligence => (100 * activeDays14 / 14).round();
  int get answers => _int('n');
  int get bestCombo => _int('bc');

  // ---------------------------------------------------------------- gear

  List<String> get owned => ['w0', ...((_g['gear'] as List?) ?? const []).cast<String>()];
  String equipped(String slot) => ((_g['eq'] as Map?)?[slot] as String?) ?? (slot == 'weapon' ? 'w0' : '');
  Gear? gearOf(String id) {
    for (final x in gear) {
      if (x.id == id) return x;
    }
    return null;
  }

  int tone(String slot) => gearOf(equipped(slot))?.tone ?? -1;

  void equip(String slot, String id) {
    ((_g['eq'] ??= <String, dynamic>{}) as Map)[slot] = id;
    store.touch();
  }

  Gear? _grant(String id) {
    final l = (_g['gear'] ??= <dynamic>[]) as List;
    if (l.contains(id)) return null;
    l.add(id);
    final it = gearOf(id)!;
    equip(it.slot, id);
    return it;
  }

  // ---------------------------------------------------------------- enemies and fights

  /// the enemy now standing in the way (sub-boss of the stage, or the boss), null at the top
  Enemy? get enemy => e.rank >= Engine.maxRank ? null : enemies[e.rank][e.stage < 2 && !_bossNext ? e.stage : 2];
  bool get _bossNext => e.stage >= 2;
  bool get enemyIsBoss => e.stage >= 2;
  bool get fightOpen => enemyIsBoss ? e.trialOpen : e.subOpen;

  /// share of solid words the next fight needs
  double get fightNeeds => enemyIsBoss ? Engine.openShare : Engine.stageShare[e.stage];

  /// Extra lives also grant enough cards to land the last required blow.
  int get subCards => Engine.subSize + perk('subHp');

  /// rough chance to win the next fight from recent accuracy (binomial)
  int winChance() {
    final p = max(0.05, min(0.99, accuracy / 100));
    final n = enemyIsBoss ? Engine.trialSize : subCards;
    final need = enemyIsBoss ? Engine.trialPass : Engine.subPass;
    double c(int n, int k) {
      var r = 1.0;
      for (var i = 1; i <= k; i++) {
        r = r * (n - k + i) / i;
      }
      return r;
    }

    var sum = 0.0;
    for (var k = need; k <= n; k++) {
      sum += c(n, k) * pow(p, k) * pow(1 - p, n - k);
    }
    return (sum * 100).round().clamp(1, 99);
  }

  /// after a fight is won: experience, loot, feats. [rankBefore]/[stageBefore] = where the learner stood.
  List<String> onVictory(int rankBefore, int stageBefore, bool boss, bool flawless) {
    final news = <String>[];
    if (_gain((boss ? 120 : 50) * (100 + perk('winXp')) ~/ 100)) news.add(_levelNews);
    final id = boss
        ? _bossDrops[min(_bossDrops.length - 1, rankBefore)]
        : _subDrops[min(_subDrops.length - 1, rankBefore * 2 + stageBefore)];
    final it = _grant(id);
    if (it != null) {
      news.add(
        tr(
          'Rampasan: ${it.name}',
          'Loot: ${it.name}',
          'Botín: ${it.name}',
          'Butin : ${it.name}',
          'Beute: ${it.name}',
          'Espólio: ${it.name}',
        ),
      );
    }
    if (boss) news.addAll(_feat('boss1'));
    if (boss && flawless) news.addAll(_feat('perfect'));
    store.touch();
    return news;
  }

  List<String> _feat(String id) {
    final f = (_g['feats'] ??= <dynamic>[]) as List;
    if (f.contains(id)) return const [];
    f.add(id);
    final name = feats.firstWhere((x) => x.id == id).name;
    return [tr('Pencapaian: $name', 'Feat: $name', 'Hazaña: $name', 'Exploit : $name', 'Tat: $name', 'Feito: $name')];
  }

  // ---------------------------------------------------------------- the learner's profile (all on the phone)

  Map<String, dynamic> get _pf => (_g['pf'] ??= <String, dynamic>{}) as Map<String, dynamic>;

  /// the families a word belongs to: its kind, its ending, and "form" when the gap asks for another form of it
  static List<String> families(Word w) => [
    'pos:${w.pos}',
    if (w.inflected) 'form',
    for (final end in endings)
      if (w.id.length > end.length + 2 && w.id.endsWith(end)) '-$end',
  ];

  static const endings = [
    'tion',
    'sion',
    'ment',
    'ness',
    'ity',
    'ance',
    'ence',
    'ous',
    'ive',
    'able',
    'ize',
    'ise',
    'ly',
  ];

  void _ema(String k, num x, [double a = 0.05]) {
    final v = (_pf[k] as num?)?.toDouble();
    _pf[k] = v == null ? x.toDouble() : v + (x - v) * a;
  }

  void _signals(Word w, Quiz quiz, bool right, String err, int ms, int firstKey, int edits, bool honest) {
    final hr = ((_pf['hr'] as List?) ?? List<dynamic>.filled(24, 0)).cast<dynamic>().toList();
    final h = DateTime.fromMillisecondsSinceEpoch(e.now()).hour;
    hr[h] = (hr[h] as num) + 1;
    _pf['hr'] = hr;
    if (quiz != Quiz.cloze) return;
    if (firstKey > 0) _ema('fk', firstKey);
    _ema('ed', edits);
    final fam = (_pf['fam'] ??= <String, dynamic>{}) as Map<String, dynamic>;
    for (final f in families(w)) {
      final l = (fam[f] as List?)?.map((x) => (x as num).toInt()).toList() ?? [0, 0];
      l[right && err.isEmpty ? 0 : 1]++;
      if (l[0] + l[1] > 80) {
        l[0] = (l[0] * 0.75).round();
        l[1] = (l[1] * 0.75).round();
      }
      fam[f] = l;
    }
  }

  /// the family of words that goes wrong most, compared with the learner's other answers; null when nothing stands
  /// out (at least 12 answers in it and a miss rate half again the overall one)
  String? get weakFamily {
    final fam = (_pf['fam'] as Map?) ?? const {};
    var ok = 0, bad = 0;
    for (final k in fam.keys) {
      if (!'$k'.startsWith('pos:')) continue;
      final l = fam[k] as List;
      ok += (l[0] as num).toInt();
      bad += (l[1] as num).toInt();
    }
    if (ok + bad < 30) return null;
    final rate = bad / (ok + bad);
    String? worst;
    var worstRate = max(0.12, rate * 1.5);
    for (final e in fam.entries) {
      final l = e.value as List;
      final n = (l[0] as num) + (l[1] as num);
      if (n < 12) continue;
      final r = (l[1] as num) / n;
      if (r > worstRate) {
        worst = e.key;
        worstRate = r;
      }
    }
    return worst;
  }

  /// A sitting ended: [done] cards of [total]. Keeps how long this learner's sittings run, so the next one can fit.
  void onSitting(int done, int total) {
    if (done <= 0) return;
    _ema('sl', done, 0.2);
    _ema('sq', done < total ? 1 : 0, 0.2);
    store.touch();
  }

  /// the usual length of a sitting (cards), null before the first one
  int? get sittingLength => (_pf['sl'] as num?)?.round();

  /// how often sittings are left before the end, 0–1
  double get quitRate => (_pf['sq'] as num?)?.toDouble() ?? 0;

  /// the hour most answers are given at (null before 50 answers)
  int? get favouriteHour {
    final hr = (_pf['hr'] as List?)?.map((x) => (x as num).toInt()).toList();
    if (hr == null || hr.fold<int>(0, (a, b) => a + b) < 50) return null;
    var best = 0;
    for (var i = 1; i < 24; i++) {
      if (hr[i] > hr[best]) best = i;
    }
    return best;
  }

  /// The week's focus: one weakness at a time, kept for seven days so the learner sees what is being trained.
  /// 'p' precision, 's' swiftness, 'i' insight, 'e' endurance; '' before there is enough to go on.
  String get focus {
    final week = (Engine.studyStart(e.now()) ~/ (7 * Engine.day)).toString();
    final f = _g['fw'];
    if (f is Map && f['w'] == week) return '${f['f']}';
    final n = ['p', 's', 'i', 'e'].map((k) => (_bp['${k}c'] as num?)?.toDouble() ?? 0).fold<double>(0, (a, b) => a + b);
    if (n < 40 && career.total == 0) return '';
    final b = build.total > 0 ? build : career;
    final pick = ['p', 's', 'i', 'e'][b.order.last];
    _g['fw'] = {'w': week, 'f': pick};
    e.note('week', e.rank, extra: {'f': pick, 'fam': weakFamily ?? ''});
    store.touch();
    return pick;
  }

  // ---------------------------------------------------------------- the build and the jobs

  Map<String, dynamic> get _bp => (_g['bp'] ??= <String, dynamic>{}) as Map<String, dynamic>;
  int _b(String k) => (_bp[k] as num?)?.toInt() ?? 0;
  void _add(String k, int n) => _bp[k] = _b(k) + n;

  /// one sample of a side for the title being won: a weighted running mean (`bp.<k>s` sum, `bp.<k>c` weight)
  void _sample(String k, double x, [double weight = 1]) {
    _bp['${k}s'] = ((_bp['${k}s'] as num?)?.toDouble() ?? 0) + x * weight;
    _bp['${k}c'] = ((_bp['${k}c'] as num?)?.toDouble() ?? 0) + weight;
  }

  double? _mean(String k) {
    final c = (_bp['${k}c'] as num?)?.toDouble() ?? 0;
    return c <= 0 ? null : ((_bp['${k}s'] as num?)?.toDouble() ?? 0) / c;
  }

  /// what an ordinary learner scores on each side: a side counts from there up, so that being exact (which most
  /// answers are) weighs no more than being quick or remembering long
  static const sideBase = {'p': 80.0, 's': 25.0, 'i': 55.0, 'e': 40.0};

  /// a side of the build for the title being won, 0–100 (0 before there is anything to go on)
  int side(String k) {
    final m = _mean(k);
    if (m == null) return 0;
    final b = sideBase[k]!;
    return (100 * (m - b) / (100 - b)).clamp(0.0, 100.0).round();
  }

  /// how honest the misses are: "I don't know" rather than a guess, 0–100 (null before any miss)
  int? get honesty => _mean('h')?.round();

  /// endurance now: days active in the last two weeks, and the fog kept thin
  int get endurance => (0.6 * diligence + 0.4 * 100 * (1 - min(1.0, e.dueCount / Engine.gateShut))).round();

  /// the build of the title being won now: the four sides, by quality
  Build get build => Build([side('p'), side('s'), side('i'), side('e')]);

  /// the build of the whole journey
  Build get career {
    final t = (_g['bt'] as List?)?.map((x) => (x as num).toInt()).toList();
    return build + Build(t != null && t.length == 4 ? t : const [0, 0, 0, 0]);
  }

  /// what decides a job when no build has been gathered (a title won before jobs existed, or by placement
  /// before the first answer): the four figures of the character
  Build get _basis {
    final b = build;
    return b.total >= 20 ? b : Build([accuracy + 1, speed, memory, diligence]);
  }

  List<dynamic> get _jobs {
    final l = (_g['jobs'] ??= <dynamic>['peasant']) as List;
    if (l.isEmpty) l.add('peasant');
    return l;
  }

  void _fill(int upTo) {
    final l = _jobs;
    while (l.length <= upTo) {
      l.add(Jobs.natural(l.length, Jobs.byId(l.last as String), _basis, career).id);
      store.touch();
    }
  }

  /// the job held at title [t]: the hidden one when one was earned there, otherwise the tree's
  Job jobAt(int t) {
    _fill(t);
    final h = (_g['hid'] as Map?)?['$t'] as String?;
    return Jobs.byId(h ?? _jobs[t] as String);
  }

  Job get job => jobAt(e.rank);

  /// the tree's own job at the title held (a hidden job keeps the branch underneath it)
  Job get branch {
    _fill(e.rank);
    return Jobs.byId(_jobs[e.rank] as String);
  }

  /// the jobs of the path so far, Peasant first
  List<Job> get path => [for (var t = 0; t <= e.rank; t++) jobAt(t)];

  /// every job ever held, for the map (a title lost keeps what was seen)
  Set<String> get known => {...((_g['seen'] as List?) ?? const []).cast<String>(), for (final j in path) j.id};

  /// the perks of the whole path add up
  int perk(String kind) {
    var n = 0;
    for (var t = 1; t <= e.rank; t++) {
      final p = jobAt(t).perk;
      if (p.kind == kind) n += p.v;
    }
    return n;
  }

  /// the branches open at the next title, and the one the build points to now (null before any answer)
  List<Job> get nextJobs => e.rank >= Engine.maxRank ? const [] : Jobs.children(branch);
  Job? get heading =>
      e.rank >= Engine.maxRank || build.total < 20 ? null : Jobs.natural(e.rank + 1, branch, build, career);

  bool _letterHeld(int tier) {
    final by = <String, List<Word>>{};
    for (final w in e.deck.tier(tier)) {
      by.putIfAbsent(w.id[0], () => []).add(w);
    }
    return by.values.any((l) => l.length >= 12 && l.every((w) => e.solid(w) && (e.mem(w)?.lapses ?? 1) == 0));
  }

  /// Right after a coronation: the build of the title just won decides the job. Returns it, with news lines.
  (Job, List<String>) onPromotion(int tier, bool flawless) {
    final l = _jobs;
    _fill(tier - 1);
    if (l.length > tier) l.removeRange(tier, l.length);
    final hid = (_g['hid'] ??= <String, dynamic>{}) as Map;
    hid.removeWhere((k, _) => (int.tryParse('$k') ?? 0) >= tier);
    final b = _basis, c = career;
    final natural = Jobs.natural(tier, Jobs.byId(l.last as String), b, c);
    l.add(natural.id);
    final secret = Jobs.hiddenFor(tier, build, c, {
      'n': _b('n'),
      'nt': _b('nt'),
      'bc': _b('bc'),
      'cz': _b('cz'),
      'czms': _b('czms'),
      'letter': tier == 3 && _letterHeld(tier) ? 1 : 0,
      'fogmax': _b('fogmax'),
      'fogclear': _b('fogclear'),
      'hc': ((_bp['hc'] as num?) ?? 0).round(),
      'hm': _mean('h')?.round() ?? 0,
      'flawless': flawless ? 1 : 0,
    });
    if (secret != null) hid['$tier'] = secret.id;
    final got = secret ?? natural;
    final seen = (_g['seen'] ??= <dynamic>[]) as List;
    for (final j in path) {
      if (!seen.contains(j.id)) seen.add(j.id);
    }
    // the build starts again for the next title; the journey keeps the sum
    _g['bt'] = c.v;
    _g['bp'] = <String, dynamic>{};
    e.note('job', tier, extra: {'j': got.id});
    final news = <String>[
      tr(
        'Jalan baru: ${got.name}',
        'A new path: ${got.name}',
        'Un nuevo camino: ${got.name}',
        'Une nouvelle voie : ${got.name}',
        'Ein neuer Weg: ${got.name}',
        'Um novo caminho: ${got.name}',
      ),
      got.perk.text,
    ];
    if (tier >= 3) news.addAll(_feat('jobs3'));
    if (secret != null) news.addAll(_feat('secret'));
    store.touch();
    return (got, news);
  }

  // ---------------------------------------------------------------- feats and titles

  List<String> get earned => ((_g['feats'] as List?) ?? const []).cast<String>();

  /// the honorary title worn, in the language that is on (kept as the feat's id; older saves hold the words)
  String get title => titleFeat?.title ?? '';
  Feat? get titleFeat {
    final t = _g['title'] as String? ?? '';
    if (t.isEmpty) return null;
    for (final f in feats) {
      if (f.title != null && f.named(t)) return f;
    }
    return null;
  }

  void setTitle(String featId) {
    _g['title'] = featId;
    store.touch();
  }

  List<String> _checkFeats() {
    final f = (_g['feats'] ??= <dynamic>[]) as List;
    final solid = e.solidTotal, streak = e.streak;
    final want = <String, bool>{
      'first': answers >= 1,
      'n1000': answers >= 1000,
      's100': solid >= 100,
      's500': solid >= 500,
      's1000': solid >= 1000,
      'streak7': streak >= 7,
      'streak30': streak >= 30,
      'combo20': bestCombo >= 20,
      'crit50': _int('cr') >= 50,
    };
    final news = <String>[];
    want.forEach((id, ok) {
      if (ok && !f.contains(id)) {
        f.add(id);
        final name = feats.firstWhere((x) => x.id == id).name;
        news.add(
          tr('Pencapaian: $name', 'Feat: $name', 'Hazaña: $name', 'Exploit : $name', 'Tat: $name', 'Feito: $name'),
        );
      }
    });
    return news;
  }

  // ---------------------------------------------------------------- quests

  List<Quest>? _daily, _weekly;

  /// Last week's ledger, shown once on Today until it is closed: what was done, not what was missed.
  /// Null when it has been closed this week, or when nothing was studied last week.
  Ledger? get ledger {
    final key = _weekKey;
    if (_g['lg'] == key) return null;
    final studyNow = DateTime.fromMillisecondsSinceEpoch(e.now() - Engine.dayTurn);
    final monday = studyNow.subtract(Duration(days: studyNow.weekday - 1));
    var fresh = 0, reviews = 0, right = 0, answers = 0, days = 0, harvest = 0;
    for (var i = 1; i <= 7; i++) {
      final day = Engine.dayKey(monday.subtract(Duration(days: i)).millisecondsSinceEpoch);
      final l = e.dayLog(day);
      fresh += l[0];
      reviews += l[1];
      right += l[2];
      answers += l[2] + l[3];
      if (l[0] + l[1] > 0) days++;
      harvest += harvestOn(day);
    }
    if (days == 0) return null;
    return Ledger(fresh, reviews, answers == 0 ? 0 : (100 * right / answers).round(), days, harvest, weakFamily);
  }

  void closeLedger() {
    _g['lg'] = _weekKey;
    store.touch();
  }

  String get _weekKey {
    final d = DateTime.fromMillisecondsSinceEpoch(e.now() - Engine.dayTurn);
    return Engine.dayKey(d.subtract(Duration(days: d.weekday - 1)).millisecondsSinceEpoch);
  }

  List<Quest> _load(String key, String stamp, List<Quest> Function() make) {
    final m = _g[key];
    if (m is Map<String, dynamic> && m['k'] == stamp && m['q'] is List) {
      return [for (final x in m['q'] as List) Quest.from(x as Map<String, dynamic>)];
    }
    final l = make();
    _g[key] = {
      'k': stamp,
      'q': [for (final q in l) q.toJson()],
    };
    store.touch();
    return l;
  }

  /// three quests a day, made from what the learner has in front of them today
  List<Quest> get daily {
    final key = Engine.studyDay(e.now());
    if (_daily != null && (_g['dq'] as Map?)?['k'] == key) return _daily!;
    return _daily = _load('dq', key, () {
      final due = e.dueWords().length, fresh = e.plan().fresh;
      var lapsed = 0;
      for (final w in e.deck.words) {
        if ((e.mem(w)?.lapses ?? 0) > 0) lapsed++;
      }
      final pool = <Quest>[
        if (due >= 5) Quest('rev', due.clamp(5, 20), 30),
        if (fresh > 0) Quest('new', fresh, 40),
        if (lapsed >= 5) Quest('weak', 5, 45),
        Quest('clean', 10, 35),
        Quest('combo', 8, 30),
        Quest('fast', 5, 35),
      ];
      final r = Random(int.parse(key));
      final head = pool.take(pool.length - 3).toList();
      final tail = pool.skip(pool.length - 3).toList()..shuffle(r);
      return [...head, ...tail].take(3).toList();
    });
  }

  List<Quest> get weekly {
    final key = _weekKey;
    if (_weekly != null && (_g['wq'] as Map?)?['k'] == key) return _weekly!;
    return _weekly = _load('wq', key, () => [Quest('days5', 5, 150), Quest('ans150', 150, 120)]);
  }

  void _saveQuests() {
    if (_daily != null) (_g['dq'] as Map)['q'] = [for (final q in _daily!) q.toJson()];
    if (_weekly != null) {
      // days this week with at least one answer
      final days = _weekly!.where((q) => q.id == 'days5');
      if (days.isNotEmpty) {
        final d = DateTime.fromMillisecondsSinceEpoch(e.now() - Engine.dayTurn);
        var n = 0;
        for (var i = 0; i < d.weekday; i++) {
          final l = e.dayLog(Engine.dayKey(d.subtract(Duration(days: i)).millisecondsSinceEpoch));
          if (l[0] + l[1] > 0) n++;
        }
        days.first.prog = max(days.first.prog, min(5, n));
      }
      (_g['wq'] as Map)['q'] = [for (final q in _weekly!) q.toJson()];
    }
  }

  /// what a quest pays, with the perks of the path
  int questXp(Quest q) => q.xp * (100 + perk('questXp')) ~/ 100;

  /// takes a finished quest's reward; returns news (level up)
  List<String> claim(Quest q) {
    if (!q.done || q.claimed) return const [];
    q.claimed = true;
    final up = _gain(questXp(q));
    _saveQuests();
    store.touch();
    return [if (up) _levelNews];
  }

  // ---------------------------------------------------------------- advice

  List<int> _w(String k) => (((_g['wk'] as Map?)?[k]) as List?)?.map((x) => (x as num).toInt()).toList() ?? [0, 0];

  /// the weakest side of the learner right now, as a sentence; null when nothing stands out
  String? weakness() {
    final text = {
      's': tr(
        'Ejaanmu sering meleset satu huruf. Pelan sedikit saat mengetik kata panjang.',
        'Your spelling is often one letter off. Slow down a little on long words.',
        'A menudo fallas por una letra. Ve un poco más despacio con las palabras largas.',
        'Ton orthographe dérape souvent d’une lettre. Ralentis un peu sur les mots longs.',
        'Deine Schreibung liegt oft um einen Buchstaben daneben. Nimm dir bei langen Wörtern etwas mehr Zeit.',
        'Sua grafia costuma errar por uma letra. Vá um pouco mais devagar nas palavras longas.',
      ),
      'f': tr(
        'Artinya sudah kamu pegang, bentuk katanya yang sering meleset. Perhatikan kata sebelum celah.',
        'You have the meaning; it is the form of the word that slips. Look at the words before the gap.',
        'Ya sabes el significado; lo que se escapa es la forma. Mira las palabras antes del hueco.',
        'Tu connais le sens ; c’est la forme du mot qui t’échappe. Regarde les mots avant le trou.',
        'Die Bedeutung sitzt, die Form des Wortes rutscht. Sieh dir die Wörter vor der Lücke an.',
        'O sentido você tem; é a forma da palavra que escapa. Olhe as palavras antes da lacuna.',
      ),
      'm': tr(
        'Banyak arti yang belum melekat. Ulangi dulu sebelum menambah kata baru.',
        'Many meanings have not settled yet. Review before taking on new words.',
        'Muchos significados aún no se han asentado. Repasa antes de aprender palabras nuevas.',
        'Beaucoup de sens ne sont pas encore ancrés. Révise avant d’aborder de nouveaux mots.',
        'Viele Bedeutungen sitzen noch nicht. Wiederhole, bevor du neue Wörter angehst.',
        'Muitos sentidos ainda não se firmaram. Revise antes de pegar palavras novas.',
      ),
      'o': tr(
        'Susunan kalimatmu masih goyah. Kalimat pendek akan lebih sering muncul untuk disusun.',
        'Your word order still wavers. Short sentences will come up more often to be built.',
        'El orden de las palabras aún vacila. Aparecerán más frases cortas para construir.',
        'L’ordre des mots hésite encore. Des phrases courtes à construire reviendront plus souvent.',
        'Deine Wortstellung schwankt noch. Kurze Sätze kommen öfter zum Bauen.',
        'Sua ordem das palavras ainda vacila. Frases curtas vão aparecer mais vezes para montar.',
      ),
      'c': tr(
        'Pasangan kata (kolokasi) perlu diasah. Kartu kolokasi akan lebih sering muncul.',
        'Partner words (collocations) need work. Collocation cards will come up more often.',
        'Las palabras compañeras (colocaciones) necesitan trabajo. Aparecerán más a menudo.',
        'Les mots compagnons (collocations) demandent du travail. Ils reviendront plus souvent.',
        'Partnerwörter (Kollokationen) brauchen Übung. Kollokationskarten kommen öfter.',
        'As palavras parceiras (colocações) precisam de treino. Os cartões de colocação vão aparecer mais vezes.',
      ),
    };
    String? worst;
    var rate = 0.25;
    for (final k in text.keys) {
      final l = _w(k);
      final n = l[0] + l[1];
      if (n >= 8 && l[1] / n > rate) {
        rate = l[1] / n;
        worst = k;
      }
    }
    return worst == null ? null : text[worst];
  }

  /// how often a collocation card is slipped into a sitting: more when collocations are weak
  int get collocEvery {
    final l = _w('c');
    final n = l[0] + l[1];
    return n >= 6 && l[1] / n > 0.3 ? 6 : 10;
  }

  /// today's advice: what to do first, and why
  List<String> advice() {
    final p = e.plan();
    final out = <String>[];
    final en = enemy;
    if (e.shaky) {
      out.add(
        tr(
          'Gelarmu goyah. Pertahankan dulu sebelum hal lain.',
          'Your title wavers. Defend it before anything else.',
          'Tu título se tambalea. Defiéndelo antes que nada.',
          'Ton titre vacille. Défends-le avant toute chose.',
          'Dein Titel wankt. Verteidige ihn vor allem anderen.',
          'Seu título vacila. Defenda-o antes de qualquer coisa.',
        ),
      );
    } else if (en != null && fightOpen) {
      out.add(
        tr(
          '${en.name} bisa dilawan sekarang. Peluang menangmu sekitar ${winChance()}%.',
          'The ${en.name} can be fought now. Your chance of winning is about ${winChance()}%.',
          'Ya puedes enfrentarte a ${en.name}. Tu probabilidad de ganar ronda el ${winChance()} %.',
          'Tu peux affronter ${en.name}. Tes chances de victoire sont d’environ ${winChance()} %.',
          'Gegen ${en.name} kannst du jetzt kämpfen. Deine Siegchance liegt bei etwa ${winChance()} %.',
          'Já dá para lutar contra ${en.name}. Sua chance de vencer é de cerca de ${winChance()}%.',
        ),
      );
    }
    if (p.reviews > 0 && p.fresh > 0) {
      out.add(
        tr(
          'Mulai dari ${p.reviews} ulangan, lalu ${p.fresh} kata baru.',
          'Start with ${p.reviews} reviews, then ${p.fresh} new words.',
          'Empieza con ${p.reviews} repasos y luego ${p.fresh} palabras nuevas.',
          'Commence par ${p.reviews} révisions, puis ${p.fresh} nouveaux mots.',
          'Beginne mit ${p.reviews} Wiederholungen, dann ${p.fresh} neue Wörter.',
          'Comece com ${p.reviews} revisões, depois ${p.fresh} palavras novas.',
        ),
      );
    } else if (p.reviews > 0) {
      out.add(
        tr(
          '${p.reviews} kata menunggu diulang.',
          '${p.reviews} words are waiting for review.',
          '${p.reviews} palabras esperan repaso.',
          '${p.reviews} mots attendent une révision.',
          '${p.reviews} Wörter warten auf Wiederholung.',
          '${p.reviews} palavras esperam revisão.',
        ),
      );
    } else if (p.fresh > 0) {
      out.add(
        tr(
          'Tidak ada ulangan. Waktu yang baik untuk ${p.fresh} kata baru.',
          'Nothing to review. A good time for ${p.fresh} new words.',
          'Nada que repasar. Buen momento para ${p.fresh} palabras nuevas.',
          'Rien à réviser. Bon moment pour ${p.fresh} nouveaux mots.',
          'Nichts zu wiederholen. Eine gute Zeit für ${p.fresh} neue Wörter.',
          'Nada para revisar. Boa hora para ${p.fresh} palavras novas.',
        ),
      );
    }
    final w = weakness();
    if (w != null) out.add(w);
    final h = heading;
    if (h != null && e.rank >= 1) {
      final s = build.shares, o = build.order;
      out.add(
        tr(
          'Build-mu condong ke ${statNames[o[0]]} (${(s[o[0]] * 100).round()}%), lalu ${statNames[o[1]]}.',
          'Your build leans to ${statNames[o[0]]} (${(s[o[0]] * 100).round()}%), then ${statNames[o[1]]}.',
          'Tu estilo se inclina hacia ${statNames[o[0]]} (${(s[o[0]] * 100).round()} %), luego ${statNames[o[1]]}.',
          'Ton style penche vers ${statNames[o[0]]} (${(s[o[0]] * 100).round()} %), puis ${statNames[o[1]]}.',
          'Dein Build neigt zu ${statNames[o[0]]} (${(s[o[0]] * 100).round()} %), dann ${statNames[o[1]]}.',
          'Seu build pende para ${statNames[o[0]]} (${(s[o[0]] * 100).round()}%), depois ${statNames[o[1]]}.',
        ),
      );
    }
    if (out.isEmpty) {
      out.add(
        tr(
          'Semua tugas hari ini selesai. Kembalilah besok.',
          'All of today\'s tasks are done. Come back tomorrow.',
          'Todas las tareas de hoy están hechas. Vuelve mañana.',
          'Toutes les tâches du jour sont faites. Reviens demain.',
          'Alle Aufgaben für heute sind erledigt. Komm morgen wieder.',
          'Todas as tarefas de hoje estão feitas. Volte amanhã.',
        ),
      );
    }
    return out;
  }
}
