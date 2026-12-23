/// The app's state: the store, the deck for the chosen banner, the engine, settings, sound.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/deck.dart';
import '../data/store.dart';
import '../engine/engine.dart';
import '../engine/game.dart';
import 'lang.dart' as lang;
import '../ui/theme.dart' show Avatar, Pal;
import 'home_widget.dart';
import 'native.dart';
import 'widget_glass.dart';

/// how strongly the phone buzzes
enum Buzz { tap, light, medium, heavy }

class App extends ChangeNotifier {
  static late App I;

  /// the whole save; [store] is the part of the kingdom being played (the same object in Aldmere)
  final Store root;
  Store store;
  final int Function()? clock;
  late Deck deck;
  late Engine engine;
  late Game game;

  App._(this.root, this.clock) : store = root;

  /// counts every change; [Look] carries it, so whatever draws from the app's state is redrawn
  int stamp = 0;

  @override
  void notifyListeners() {
    stamp++;
    super.notifyListeners();
  }

  static Future<App> boot({Backend? backend, int Function()? clock}) async {
    var b = backend;
    if (b == null) {
      final dir = await Native.filesDir();
      if (dir == null && Platform.isAndroid && !Native.off) {
        throw const FileSystemException('App storage unavailable');
      }
      b = dir == null ? MemoryBackend() : FileBackend(Directory('$dir/store'));
    }
    final app = App._(Store(b), clock);
    await app._load();
    app.engine.checkDemotion();
    I = app;
    return app;
  }

  /// the phone's language; a new learner starts in it when Verbarium speaks it, otherwise in English
  static String Function() phoneLanguage = () => ui.PlatformDispatcher.instance.locale.languageCode;

  Future<void> _load({bool staging = false}) async {
    if (!onboarded && _set['lang'] == null) {
      final p = phoneLanguage();
      _set['lang'] = const ['id', 'en', 'es', 'fr', 'de', 'pt'].contains(p) ? p : 'en';
    }
    // the widget's look: a newcomer starts on glass that follows the wallpaper, a learner from before keeps paper
    _set['wg'] ??= onboarded ? 'paper' : 'auto';
    if (!staging) {
      lang.code = langCode;
      lang.via = via;
    }
    final k = realm;
    if (k == 'en') {
      store = root;
      deck = await Deck.load(banner.isEmpty ? 'toefl' : banner);
    } else {
      store = root.realm(k);
      deck = await Deck.loadRealm(k);
    }
    engine = Engine(store, deck, clock: clock);
    game = Game(store, engine);
  }

  Map<String, dynamic> get _set => root.map('set');

  String get banner => _set['banner'] as String? ?? '';
  bool get british => realm == 'en' && banner == 'ielts';

  /// the kingdom being played: 'en' Aldmere, or 'de', 'es', 'fr', 'pt'
  String get realm => Kingdom.all.any((k) => k.code == _set['realm']) ? _set['realm'] as String : 'en';
  Kingdom get kingdom => Kingdom.of(realm);

  /// the kingdom's place in Kingdom.all: the livery the hero wears there
  int get livery => Kingdom.all.indexWhere((k) => k.code == realm);

  /// where another kingdom stands without loading it: the title held and the words met
  ({int rank, int seen}) standing(String code) {
    final m = code == 'en' ? root.data : (root.map('realms')[code] as Map<String, dynamic>? ?? const {});
    final mem = m['mem'];
    return (rank: ((m['rank'] as num?)?.toInt() ?? 0).clamp(0, Engine.maxRank), seen: mem is Map ? mem.length : 0);
  }

  /// go to another kingdom: its own deck, title, character and chronicle
  Future<void> chooseRealm(String code) async {
    if (code == realm) return;
    await syncWidget(); // the widget's answers belong to the kingdom being left
    _set['realm'] = code;
    root.flush();
    await _load();
    engine.checkDemotion();
    syncMusic();
    notifyListeners();
    syncWidget();
  }

  Future<void>? _widgetSync;

  /// the home-screen widget: its answers read back, today's questions written (see HomeWidget); one at a time
  Future<void> syncWidget() {
    final running = _widgetSync;
    if (running != null) return running;
    final f = () async {
      try {
        await HomeWidget.sync(this);
        notifyListeners();
      } catch (_) {
        // the widget is a convenience: a failure here never stops the app
      } finally {
        _widgetSync = null;
      }
    }();
    return _widgetSync = f;
  }

  /// the language the learner learns through, the same in every kingdom: 'id', 'en' (monolingual in Aldmere), 'es',
  /// 'fr', 'de' or 'pt'
  String get langCode => switch (_set['lang']) {
    'en' => 'en',
    'es' => 'es',
    'fr' => 'fr',
    'de' => 'de',
    'pt' => 'pt',
    _ => 'id',
  };

  /// a kingdom whose own language is the learning language cannot explain itself: its meanings are shown in another
  /// language, chosen once per kingdom (`set.via`), English until then
  bool get clash => realm != 'en' && realm == langCode;
  bool get viaChosen => (_set['via'] as Map?)?[realm] != null;
  String get via => clash ? ((_set['via'] as Map?)?[realm] as String? ?? 'en') : '';
  void chooseVia(String c) {
    final m = Map<String, dynamic>.from(_set['via'] as Map? ?? const {});
    m[realm] = c;
    put('via', m);
  }

  bool get english => langCode == 'en';
  bool get onboarded => _set['onb'] == 1;
  int get perDay => engine.perDay;
  bool get musicOn => _set['music'] != 0;
  double get musicVol => (_set['musicVol'] as num?)?.toDouble() ?? 0.45;
  bool get sfxOn => _set['sfx'] != 0;

  /// say the answer aloud after it is found or shown (`set.say`, on unless turned off)
  bool get sayOn => _set['say'] != 0;

  /// the voice of the kingdom's language: British under the IELTS banner, American under the TOEFL
  String get voice => switch (realm) {
    'de' => 'de-DE',
    'es' => 'es-ES',
    'fr' => 'fr-FR',
    'pt' => 'pt-BR',
    _ => british ? 'en-GB' : 'en-US',
  };

  /// Normalizes bracketed glosses and punctuation so offline TTS pauses naturally without reading markup.
  static String cleanForSpeech(String raw) => raw
      .replaceAll('[', '')
      .replaceAll(']', '')
      .replaceAll('—', ', ')
      .replaceAll('…', '. ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// says a word with the phone's own voice (offline); [force] for a tap on a word, even with the setting off
  void say(String text, {bool force = false, double rate = 1.0}) {
    final cleaned = cleanForSpeech(text);
    if (cleaned.isEmpty || (!force && !sayOn)) return;
    Native.speak(cleaned, voice, rate: rate);
  }

  /// async variant returning 'ok' | 'starting' | 'nolang' | null for Guild Speaking & Listening wings
  Future<String?> speak(String text, {bool force = true, double rate = 1.0}) {
    final cleaned = cleanForSpeech(text);
    if (cleaned.isEmpty || (!force && !sayOn)) return Future.value(null);
    return Native.speak(cleaned, voice, rate: rate);
  }

  // Original saves used the male illustrations. One choice covers every kingdom.
  Avatar get avatar => _set['avatar'] == Avatar.female.name ? Avatar.female : Avatar.male;

  void chooseAvatar(Avatar choice) {
    if (choice != avatar) put('avatar', choice.name);
  }

  String get theme => _set['theme'] as String? ?? 'system';

  /// fewer and gentler animations (Settings); the phone's own setting is honoured as well
  bool get calm => _set['calm'] == 1;

  /// Dukung Verbarium: consumable products on Google Play that unlock nothing
  static const donIds = ['donasi_kecil', 'donasi_sedang', 'donasi_besar'];

  /// how many times this phone has supported Verbarium (only counted here, never sent anywhere)
  int get donations => (_set['dn'] as num?)?.toInt() ?? 0;
  void donAdd(int n) {
    if (n > 0) put('dn', donations + n);
  }

  /// the home-screen widget's look and the density of its glass (WidgetGlass)
  Glass get glass => WidgetGlass.parse(_set['wg']);
  int get glassDensity => WidgetGlass.density(glass, glassTincture, _set['wo']);
  ui.Color get glassTincture => Pal.day.tincture(engine.rank);
  Map<String, Object> get glassForWidget => WidgetGlass.forWidget(glass, glassTincture, _set['wo']);

  /// the wallpaper's main colours, asked of Android when the widget's page opens (never stored); null when unknown
  List<ui.Color>? wallColours;
  Future<void> readWallpaper() async {
    final c = await Native.wallpaperColors();
    if (c == null || c.isEmpty) return;
    wallColours = [for (final v in c) ui.Color(v)];
    notifyListeners();
  }

  void put(String key, Object value) {
    _set[key] = value;
    root.touch();
    if (key == 'wg' || key == 'wo') syncWidget();
    if (key == 'music' || key == 'musicVol') syncMusic();
    if (key == 'lang' || key == 'via') {
      lang.code = langCode;
      lang.via = via;
    }
    notifyListeners();
  }

  Future<void> chooseBanner(String b) async {
    _set['banner'] = b;
    root.touch();
    await _load();
    notifyListeners();
  }

  void finishOnboarding() {
    _set['onb'] = 1;
    root.flush();
    notifyListeners();
  }

  /// after answers, trials, anything that moves progress
  void changed() {
    syncMusic();
    notifyListeners();
  }

  void sfx(String name, [double volume = 1]) {
    if (!sfxOn) return;
    // a tap and a blow sound like the character who makes them: the Peasant on wood, then each line its own
    // family (Blade steel, Scout string and wind, Scribe ink and bells, Sentinel wood and stone), richer from tier 3
    final job = game.job;
    final line = job.tier == 0 ? 'p' : '${job.line}';
    switch (name) {
      case 'tap':
        Native.sfx('tap_$line', volume);
      case 'hit':
        Native.sfx(job.tier >= 3 ? 'hitx_$line' : 'hit_$line', volume);
      case 'crit':
        Native.sfx('crit', volume * 0.7);
        Native.sfx(line == 'p' ? 'hit_p' : 'hitx_$line', volume);
      default:
        Native.sfx(name, volume);
    }
  }

  /// the phone buzzes in the hand (`set.hp`, on unless turned off): a tick for a tap, a knock for an answer,
  /// a blow for a critical strike, and the full weight once, when a seal comes down
  bool get buzzOn => _set['hp'] != 0;

  void haptic([Buzz level = Buzz.tap]) {
    if (!buzzOn) return;
    switch (level) {
      case Buzz.tap:
        HapticFeedback.selectionClick();
      case Buzz.light:
        HapticFeedback.lightImpact();
      case Buzz.medium:
        HapticFeedback.mediumImpact();
      case Buzz.heavy:
        HapticFeedback.heavyImpact();
    }
  }

  /// in a fight the battle tune plays; otherwise the tune of the title held
  bool battle = false;

  void syncMusic() => Native.music(musicOn, musicVol, battle ? 'battle' : 'm${engine.rank}');

  void setBattle(bool on) {
    if (battle == on) return;
    battle = on;
    syncMusic();
  }

  /// a backup read back in place of everything on this phone: every kingdom, the settings and the chronicle
  Future<bool> restore(Map<String, dynamic> data) => _replace(data, erase: false);

  /// The confirmation covers every kingdom and the shared streak. Keep preferences and donations.
  Future<bool> resetProgress() =>
      _replace({'v': Store.schema, 'set': Map<String, dynamic>.of(_set)..remove('wd')}, erase: true);

  /// Keep the shared settings, widget days and the other kingdoms intact.
  Future<bool> resetRealm() async {
    final selected = realm;
    await syncWidget();
    if (realm != selected) return false;
    final realms = Map<String, dynamic>.of(root.map('realms'))..remove(realm);
    return _replace({if (realm != 'en') ...root.data, 'v': Store.schema, 'set': _set, 'realms': realms}, erase: true);
  }

  Future<bool> _replace(Map<String, dynamic> data, {required bool erase}) async {
    final Map<String, dynamic>? candidate;
    try {
      candidate = Store.fromBackup(jsonEncode(data));
    } on JsonUnsupportedObjectError {
      return false;
    }
    if (candidate == null) return false;
    final staged = App._(Store(MemoryBackend())..data = candidate, clock);
    try {
      await staged._load(staging: true);
      staged.engine.checkDemotion();
    } catch (_) {
      return false;
    } finally {
      staged.root.flush(); // cancel deferred writes from the staged engine
    }
    await _widgetSync;
    // A deck issued before this replacement must never credit the new save.
    candidate['widgetEpoch'] = DateTime.now().microsecondsSinceEpoch.toString();
    candidate.remove('widgetBatch');
    if (!root.replace(candidate, erase: erase)) return false;
    lang.code = langCode;
    lang.via = via;
    store = realm == 'en' ? root : root.realm(realm);
    deck = staged.deck;
    engine = Engine(store, deck, clock: clock);
    game = Game(store, engine);
    syncMusic();
    notifyListeners();
    await syncWidget();
    return true;
  }
}
