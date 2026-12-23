/// The app's frame: MaterialApp, the opening, the first-run choices, the four tabs and arena and Today.
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app.dart';
import '../app/lang.dart';
import '../app/native.dart';
import '../engine/engine.dart';
import '../data/deck.dart';
import '../engine/game.dart';
import '../engine/lore.dart';
import 'banner.dart' show examOf;
import 'chronicle.dart';
import 'crest.dart' show KingdomArms;
import 'hero.dart';
import 'law.dart' show LawCard;
import 'world.dart';
import 'pixel.dart';
import 'run.dart';
import 'settings.dart';
import 'motion.dart';
import 'fx.dart';
import 'art.dart';
import 'guild.dart' show ArenaGuildSection, GuildDue;
import 'avatar_picker.dart';
import 'theme.dart';
import 'widgets.dart';

/// set to false in tests: no opening animation
bool splashOn = true;

String bannerName(String b) => b == 'ielts' ? 'IELTS' : 'TOEFL';

/// what a rank's vocabulary is on a par with, in the words of the chosen test
String scoreLine(int rank, String banner) {
  final r = Engine.ranks[rank];
  // a kingdom of another language, or the Peasant: CEFR alone
  if (banner.isEmpty || r.ielts == '–') return 'CEFR ${r.cefr}';
  return banner == 'ielts' ? 'IELTS ${below(r.ielts)}' : 'TOEFL iBT ${below(r.toefl)}';
}

/// "<4.0" as words
String below(String s) => s.startsWith('<')
    ? tr(
        'di bawah ${s.substring(1)}',
        'below ${s.substring(1)}',
        'por debajo de ${s.substring(1)}',
        'en dessous de ${s.substring(1)}',
        'unter ${s.substring(1)}',
        'abaixo de ${s.substring(1)}',
      )
    : s;

class VerbariumApp extends StatelessWidget {
  const VerbariumApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) => MaterialApp(
        title: 'Verbarium',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(fontFamily: T.sans, useMaterial3: true, splashFactory: NoSplash.splashFactory),
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          return MediaQuery(
            // text follows the phone's size, within limits the layouts were drawn for
            data: mq.copyWith(textScaler: mq.textScaler.clamp(minScaleFactor: 0.85, maxScaleFactor: 1.35)),
            child: LookHost(
              child: Builder(
                builder: (context) {
                  final pal = Look.of(context).pal;
                  return AnnotatedRegion<SystemUiOverlayStyle>(
                    value: SystemUiOverlayStyle(
                      statusBarColor: Colors.transparent,
                      systemNavigationBarColor: Colors.transparent,
                      statusBarIconBrightness: pal.dark ? Brightness.light : Brightness.dark,
                      systemNavigationBarIconBrightness: pal.dark ? Brightness.light : Brightness.dark,
                    ),
                    child: ColoredBox(
                      color: pal.bg,
                      child: ValueListenableBuilder<bool>(
                        valueListenable: App.I.root.saveFailed,
                        child: child,
                        builder: (context, failed, navigator) => Column(
                          children: [
                            Expanded(child: navigator!),
                            if (failed)
                              Material(
                                color: pal.field,
                                child: SafeArea(
                                  top: false,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            tr(
                                              'Kemajuan belum tersimpan.',
                                              'Progress not saved.',
                                              'Progreso sin guardar.',
                                              'Progression non enregistrée.',
                                              'Fortschritt nicht gespeichert.',
                                              'Progresso não salvo.',
                                            ),
                                            style: T.body(14, pal.ink),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: App.I.root.flush,
                                          child: Text(
                                            tr(
                                              'Coba lagi',
                                              'Retry',
                                              'Reintentar',
                                              'Réessayer',
                                              'Erneut versuchen',
                                              'Tentar de novo',
                                            ),
                                            style: T.body(14, pal.ink),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          );
        },
        home: const Root(),
      ),
    );
  }
}

class Root extends StatefulWidget {
  const Root({super.key});

  @override
  State<Root> createState() => _RootState();
}

class _RootState extends State<Root> with WidgetsBindingObserver {
  bool _opening = splashOn;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Native.ready();
      if (!_opening) App.I.syncMusic();
      App.I.syncWidget();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) App.I.store.flush();
    if (state == AppLifecycleState.paused) PaintingBinding.instance.imageCache.clear();
    if (state == AppLifecycleState.resumed && App.I.engine.checkDemotion()) App.I.changed();
    // the home-screen widget: what it answered comes in, the latest questions go out
    if (state == AppLifecycleState.resumed || state == AppLifecycleState.paused) App.I.syncWidget();
  }

  @override
  Widget build(BuildContext context) {
    final calm = Look.of(context).calm;
    final Widget page = _opening
        ? Splash(
            key: const ValueKey('splash'),
            onDone: () {
              App.I.syncMusic();
              setState(() => _opening = false);
            },
          )
        : (App.I.onboarded ? const Shell(key: ValueKey('shell')) : const Onboarding(key: ValueKey('onb')));
    return AnimatedSwitcher(duration: Dur.of(Dur.slow, calm), reverseDuration: Dur.of(Dur.out, calm), child: page);
  }
}

// ---------------------------------------------------------------------------- the opening

/// About 1.9 s: a line is ruled, the name is written letter by letter, the seal comes down.
class Splash extends StatefulWidget {
  final VoidCallback onDone;
  const Splash({super.key, required this.onDone});

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Dur.opening);
  bool _sealed = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (!_sealed && _c.value > 0.72) {
        _sealed = true;
        App.I.sfx('seal', 0.9);
        App.I.haptic(Buzz.medium);
      }
    });
    _c.forward().whenComplete(() => Future.delayed(Dur.openingHold, _finish));
  }

  void _finish() {
    if (_done || !mounted) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _span(double a, double b, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((_c.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    const name = 'Verbarium';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: Leaf(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final calm = look.calm;
            final seal = calm ? 1.0 : _span(0.7, 0.86, Curves.easeOutBack);
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < name.length; i++)
                      Builder(
                        builder: (context) {
                          final t = calm ? 1.0 : _span(0.08 + i * 0.05, 0.3 + i * 0.05);
                          return Opacity(
                            opacity: t,
                            child: Transform.translate(
                              offset: Offset(0, 10 * (1 - t)),
                              child: Text(name[i], style: T.display(52, pal.ink)),
                            ),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                FractionallySizedBox(
                  widthFactor: 0.42 * (calm ? 1.0 : _span(0.0, 0.3)),
                  child: Container(height: 2, color: pal.ink),
                ),
                const SizedBox(height: 14),
                Opacity(
                  opacity: calm ? 1 : _span(0.5, 0.72),
                  // the tagline stays English in every language, like the names of titles
                  child: const Label('Vocabulary Quest'),
                ),
                const SizedBox(height: 44),
                Opacity(
                  opacity: calm ? 1 : _span(0.68, 0.76, Curves.linear),
                  child: Transform.rotate(
                    angle: -0.12 * (1 - seal),
                    child: Transform.scale(scale: 1.9 - 0.9 * seal, child: const Seal(size: 66)),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------- first run

/// The first run, in four steps: the language the app speaks, the kingdom (the language learned), then the banner
/// (Aldmere), an exam to aim for (another kingdom) or the language of meanings (a kingdom whose language is the one
/// the app speaks), and where to start.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key});

  @override
  State<Onboarding> createState() => _OnboardingState();
}

const _langNames = [
  ('id', 'Bahasa Indonesia'),
  ('en', 'English'),
  ('es', 'Español'),
  ('fr', 'Français'),
  ('de', 'Deutsch'),
  ('pt', 'Português'),
];

/// words each kingdom teaches, for the card that offers it
const _kingdomWords = {'en': 6912, 'de': 8236, 'es': 8008, 'fr': 8055, 'pt': 8069};

String _langName(String c) => _langNames.firstWhere((l) => l.$1 == c, orElse: () => _langNames[1]).$2;

class _OnboardingState extends State<Onboarding> {
  int _step = 0;
  String _k = App.I.realm;
  String _banner = '';
  String _via = 'en';
  bool _test = false;
  bool _busy = false;

  Future<void> _go(Future<void> Function() work, int next) async {
    if (_busy) return;
    setState(() => _busy = true);
    await work();
    if (mounted) {
      setState(() {
        _busy = false;
        _step = next;
      });
    }
  }

  Future<void> _start() async {
    if (_test) {
      await Navigator.of(context).push(runRoute(const RunScreen(kind: RunKind.placement)));
    }
    App.I.finishOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final app = App.I;
    final Kingdom k = Kingdom.of(_k);
    final (Widget content, String button, VoidCallback? onTap) = switch (_step) {
      0 => (
        _language(context),
        tr('Lanjut', 'Continue', 'Continuar', 'Continuer', 'Weiter', 'Continuar'),
        () => setState(() => _step = 1),
      ),
      1 => (
        _kingdom(context),
        tr(
          'Masuk ke ${k.name}',
          'Enter ${k.name}',
          'Entrar en ${k.name}',
          'Entrer à ${k.name}',
          '${k.name} betreten',
          'Entrar em ${k.name}',
        ),
        () => _go(() async {
          await app.chooseRealm(_k);
          if (app.clash) _via = app.viaChosen ? app.via : 'en';
        }, 2),
      ),
      2 => (
        _k == 'en' ? _bannerStep(context) : _examStep(context),
        tr('Lanjut', 'Continue', 'Continuar', 'Continuer', 'Weiter', 'Continuar'),
        _k == 'en' && _banner.isEmpty
            ? null
            : () => _go(() async {
                if (_k == 'en') await app.chooseBanner(_banner);
                if (app.clash) app.chooseVia(_via);
              }, 3),
      ),
      _ => (_startStep(context), tr('Mulai', 'Start', 'Empezar', 'Commencer', 'Starten', 'Começar'), _start),
    };
    final calm = Look.of(context).calm;
    final compact = MediaQuery.sizeOf(context).height < 710;
    return Leaf(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          StoryCover(
            day: 'dawn',
            night: 'dusk',
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xcd06251f), Color(0x240b2118), Color(0xb30a221e)],
                  stops: [0, .63, 1],
                ),
              ),
              padding: EdgeInsets.fromLTRB(12, 4, 18, compact ? 6 : 34),
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    if (_step > 0)
                      Press(
                        onTap: () => setState(() => _step--),
                        label: tr('Kembali', 'Back', 'Atrás', 'Retour', 'Zurück', 'Voltar'),
                        child: const SizedBox(width: 48, height: 48, child: Icon(Icons.arrow_back, color: Gilt.paper)),
                      )
                    else
                      const Seal(size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'VERBARIUM',
                          style: T.label(Gilt.paper).copyWith(letterSpacing: 3, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    Semantics(
                      label: tr(
                        'Langkah ${_step + 1} dari 4',
                        'Step ${_step + 1} of 4',
                        'Paso ${_step + 1} de 4',
                        'Étape ${_step + 1} sur 4',
                        'Schritt ${_step + 1} von 4',
                        'Passo ${_step + 1} de 4',
                      ),
                      child: ExcludeSemantics(
                        child: Row(
                          children: [
                            for (var i = 0; i < 4; i++)
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 5),
                                child: Transform.rotate(
                                  angle: pi / 4,
                                  child: AnimatedScale(
                                    scale: i == _step ? 1.3 : .85,
                                    duration: Dur.of(Dur.enter, calm),
                                    curve: Ease.enter,
                                    child: AnimatedContainer(
                                      duration: Dur.of(Dur.enter, calm),
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                        color: i <= _step ? Gilt.amber : Gilt.pine,
                                        border: Border.all(color: i == _step ? Gilt.paper : Gilt.amber),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: Dur.of(Dur.enter, calm),
              reverseDuration: Dur.of(Dur.out, calm),
              switchInCurve: Ease.enter,
              switchOutCurve: Ease.out,
              layoutBuilder: (current, previous) =>
                  Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
              child: SingleChildScrollView(
                key: ValueKey('$_step$_k'),
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                child: content,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: InkButton(button, onTap: _busy ? null : onTap),
          ),
        ],
      ),
    );
  }

  Widget _title(BuildContext context, String title, String sub) {
    final pal = Look.of(context).pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: T.display(32, pal.ink, height: 1.15)),
        const SizedBox(height: 8),
        Text(sub, style: T.body(16.5, pal.muted, height: 1.45)),
        const SizedBox(height: 18),
      ],
    );
  }

  Widget _row(
    BuildContext context, {
    required bool on,
    required VoidCallback onTap,
    required Widget child,
    String? label,
  }) {
    final pal = Look.of(context).pal;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Press(
        onTap: onTap,
        label: label,
        child: Semantics(
          selected: on,
          child: AnimatedContainer(
            duration: Dur.of(Dur.out, Look.of(context).calm),
            constraints: const BoxConstraints(minHeight: 56),
            padding: EdgeInsets.symmetric(horizontal: on ? 13 : 14, vertical: on ? 9 : 10),
            decoration: BoxDecoration(
              color: on ? Color.lerp(pal.field, pal.good, .095) : pal.field,
              border: Border.all(color: on ? pal.good : pal.line, width: on ? 2 : 1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(child: child),
                if (on) Icon(Icons.check_circle, size: 24, color: pal.good),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // -- 1: the language the app speaks

  Widget _language(BuildContext context) {
    final pal = Look.of(context).pal;
    final phone = App.phoneLanguage();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(
          context,
          tr(
            'Aplikasi bicara dalam bahasa apa?',
            'Which language should the app speak?',
            '¿En qué idioma te habla la app?',
            'Dans quelle langue l’app te parle-t-elle ?',
            'In welcher Sprache soll die App sprechen?',
            'Em que idioma o app fala com você?',
          ),
          tr(
            'Menu, arti kata, dan terjemahan kalimat memakai bahasa ini, di semua kerajaan. Bisa diganti kapan saja di Pengaturan.',
            'Menus, meanings and sentence translations use this language in every kingdom. You can change it any time in Settings.',
            'Los menús, los significados y las traducciones usan este idioma en todos los reinos. Puedes cambiarlo cuando quieras en Ajustes.',
            'Les menus, les sens et les traductions utilisent cette langue dans tous les royaumes. Tu peux la changer à tout moment dans Réglages.',
            'Menüs, Bedeutungen und Übersetzungen erscheinen in jedem Königreich in dieser Sprache. Du kannst sie jederzeit in den Einstellungen ändern.',
            'Menus, sentidos e traduções usam este idioma em todos os reinos. Dá para mudar a qualquer momento nas Configurações.',
          ),
        ),
        for (final (code, name) in _langNames)
          _row(
            context,
            on: App.I.langCode == code,
            onTap: () => App.I.put('lang', code),
            label: name,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: T.body(18, pal.ink, w: FontWeight.w700)),
                if (code == phone)
                  Text(
                    tr(
                      'Mengikuti bahasa ponselmu',
                      'Matches your phone',
                      'El idioma de tu teléfono',
                      'La langue de ton téléphone',
                      'Die Sprache deines Handys',
                      'O idioma do seu celular',
                    ),
                    style: T.body(14, pal.muted),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  // -- 2: the kingdom, the language learned

  Widget _kingdom(BuildContext context) {
    final pal = Look.of(context).pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(
          context,
          tr(
            'Bahasa apa yang ingin kamu pelajari?',
            'Which language do you want to learn?',
            '¿Qué idioma quieres aprender?',
            'Quelle langue veux-tu apprendre ?',
            'Welche Sprache möchtest du lernen?',
            'Que idioma você quer aprender?',
          ),
          tr(
            'Setiap bahasa adalah satu kerajaan dengan jalan, gelar, dan karakternya sendiri. Kerajaan lain bisa dibuka nanti lewat peta Negeri.',
            'Each language is a kingdom with its own road, titles and character. The others can be opened later from the map.',
            'Cada idioma es un reino con su propio camino, sus títulos y su personaje. Los demás se pueden abrir luego desde el mapa.',
            'Chaque langue est un royaume avec sa route, ses titres et son personnage. Les autres s’ouvrent plus tard depuis la carte.',
            'Jede Sprache ist ein Königreich mit eigenem Weg, eigenen Titeln und eigener Figur. Die anderen kannst du später über die Karte öffnen.',
            'Cada idioma é um reino com sua própria estrada, títulos e personagem. Os outros podem ser abertos depois pelo mapa.',
          ),
        ),
        for (final k in Kingdom.all)
          _row(
            context,
            on: _k == k.code,
            onTap: () => setState(() => _k = k.code),
            label: '${k.name}, ${k.language}',
            child: Row(
              children: [
                KingdomArms(k.code, height: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(k.name, style: T.display(21, pal.ink)),
                          const SizedBox(width: 8),
                          Text(k.language, style: T.body(14.5, pal.muted)),
                        ],
                      ),
                      Text(
                        '${tr('${_kingdomWords[k.code]} kata', '${_kingdomWords[k.code]} words', '${_kingdomWords[k.code]} palabras', '${_kingdomWords[k.code]} mots', '${_kingdomWords[k.code]} Wörter', '${_kingdomWords[k.code]} palavras')} · '
                        '${k.code == 'en' ? 'TOEFL · IELTS' : k.letters.take(4).join(' ')}',
                        style: T.body(14, pal.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // -- 3: Aldmere's banner

  Widget _bannerStep(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(
          context,
          tr(
            'Pilih panjimu',
            'Choose your banner',
            'Elige tu estandarte',
            'Choisis ta bannière',
            'Wähle dein Banner',
            'Escolha seu estandarte',
          ),
          tr(
            'Kata dan ejaan mengikuti ujian yang kamu tuju. Kedua ejaan tetap diterima, dan panji bisa diganti kapan saja.',
            'Words and spelling follow the test you are heading for. Both spellings are accepted, and you can change it at any time.',
            'Las palabras y la ortografía siguen el examen al que te diriges. Se aceptan ambas ortografías y puedes cambiarlo cuando quieras.',
            'Les mots et l’orthographe suivent le test que tu vises. Les deux orthographes sont acceptées, et tu peux le changer quand tu veux.',
            'Wörter und Schreibung folgen der Prüfung, die du anstrebst. Beide Schreibungen gelten, und du kannst es jederzeit ändern.',
            'As palavras e a grafia seguem a prova que você vai fazer. As duas grafias são aceitas, e dá para mudar a qualquer momento.',
          ),
        ),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _BannerCard(
                  'toefl',
                  'TOEFL',
                  tr(
                    'Kata kampus dan kuliah. Ejaan Amerika.',
                    'Words of campus and lectures. American spelling.',
                    'Palabras del campus y de las clases. Ortografía estadounidense.',
                    'Mots du campus et des cours. Orthographe américaine.',
                    'Wörter aus Campus und Vorlesung. Amerikanische Schreibung.',
                    'Palavras de campus e aulas. Grafia americana.',
                  ),
                  _banner == 'toefl',
                  () => setState(() => _banner = 'toefl'),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _BannerCard(
                  'ielts',
                  'IELTS',
                  tr(
                    'Kata topik esai dan grafik. Ejaan Inggris.',
                    'Words of essay topics and charts. British spelling.',
                    'Palabras de redacciones y gráficos. Ortografía británica.',
                    'Mots des rédactions et des graphiques. Orthographe britannique.',
                    'Wörter aus Aufsatzthemen und Diagrammen. Britische Schreibung.',
                    'Palavras de temas de redação e gráficos. Grafia britânica.',
                  ),
                  _banner == 'ielts',
                  () => setState(() => _banner = 'ielts'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // -- 3: another kingdom: an exam to aim for, and the language of meanings where it must be chosen

  Widget _examStep(BuildContext context) {
    final pal = Look.of(context).pal;
    final k = Kingdom.of(_k);
    final clash = App.I.clash;
    final exam = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pal.field,
        border: Border.all(color: pal.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr(
              'UJIAN YANG BISA JADI TUJUAN',
              'AN EXAM TO AIM FOR',
              'UN EXAMEN COMO META',
              'UN EXAMEN POUR CIBLE',
              'EINE PRÜFUNG ALS ZIEL',
              'UMA PROVA COMO META',
            ),
            style: T.label(pal.muted),
          ),
          const SizedBox(height: 6),
          Text(examOf(k.code), style: T.body(16.5, pal.ink, height: 1.45)),
          const SizedBox(height: 6),
          Text(
            tr(
              'Ini hanya saran. Gelar di sini mengukur kosakata, bukan nilai ujian.',
              'This is only a suggestion. A title here measures vocabulary, not an exam score.',
              'Es solo una sugerencia. Aquí un título mide vocabulario, no la nota de un examen.',
              'Ce n’est qu’une suggestion. Ici, un titre mesure le vocabulaire, pas une note d’examen.',
              'Das ist nur ein Vorschlag. Ein Titel misst hier den Wortschatz, kein Prüfungsergebnis.',
              'É só uma sugestão. Aqui um título mede vocabulário, não a nota de uma prova.',
            ),
            style: T.body(14.5, pal.muted, height: 1.4),
          ),
        ],
      ),
    );
    if (clash) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _title(
            context,
            tr(
              'Arti ditampilkan dalam bahasa apa?',
              'Which language for the meanings?',
              '¿En qué idioma ves los significados?',
              'Dans quelle langue vois-tu les sens ?',
              'In welcher Sprache stehen die Bedeutungen?',
              'Em que idioma aparecem os sentidos?',
            ),
            tr(
              'Kamu belajar ${k.language} lewat ${k.language}, jadi arti kata dan terjemahan kalimat ditampilkan dalam bahasa lain. Bisa diganti lewat panji ${k.name}.',
              'You learn ${k.language} through ${k.language}, so meanings and translations are shown in another language. You can change it on the banner of ${k.name}.',
              'Aprendes ${k.language.toLowerCase()} a través del ${k.language.toLowerCase()}, así que los significados y las traducciones se muestran en otro idioma. Puedes cambiarlo en el estandarte de ${k.name}.',
              'Tu apprends le ${k.language.toLowerCase()} en ${k.language.toLowerCase()} : les sens et les traductions s’affichent donc dans une autre langue. Tu peux la changer sur la bannière de ${k.name}.',
              'Du lernst ${k.language} über ${k.language}, darum erscheinen Bedeutungen und Übersetzungen in einer anderen Sprache. Du kannst sie am Banner von ${k.name} ändern.',
              'Você aprende ${k.language.toLowerCase()} por meio do ${k.language.toLowerCase()}, então os sentidos e as traduções aparecem em outro idioma. Dá para mudar no estandarte de ${k.name}.',
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (code, name) in _langNames)
                if (code != k.code)
                  Press(
                    onTap: () => setState(() => _via = code),
                    label: name,
                    child: Semantics(
                      selected: _via == code,
                      child: ExcludeSemantics(
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 44),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: _via == code ? pal.ink : Colors.transparent,
                            border: Border.all(color: pal.ink, width: 1.5),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(name, style: T.body(15, _via == code ? pal.bg : pal.ink, w: FontWeight.w700)),
                        ),
                      ),
                    ),
                  ),
            ],
          ),
          const SizedBox(height: 18),
          exam,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Center(child: KingdomArms(k.code, height: 120)),
        const SizedBox(height: 10),
        Center(child: Text(k.name, style: T.display(34, pal.ink))),
        Center(child: Text(k.language, style: T.body(16, pal.muted))),
        const SizedBox(height: 20),
        exam,
        const SizedBox(height: 18),
        Text(
          tr(
            'Yang kamu dapat',
            'What you get',
            'Lo que obtienes',
            'Ce que tu as',
            'Was du bekommst',
            'O que você recebe',
          ),
          style: T.body(16, pal.ink, w: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          tr(
            'Kalimat dengan celah, terjemahan kalimatnya, dan tombol huruf ${k.letters.take(4).join(' ')} di bawah celah.',
            'Sentences with a gap, their translation, and keys for ${k.letters.take(4).join(' ')} under the gap.',
            'Frases con un hueco, su traducción y teclas para ${k.letters.take(4).join(' ')} bajo el hueco.',
            'Des phrases à trou, leur traduction et des touches pour ${k.letters.take(4).join(' ')} sous le trou.',
            'Sätze mit einer Lücke, ihre Übersetzung und Tasten für ${k.letters.take(4).join(' ')} unter der Lücke.',
            'Frases com uma lacuna, a tradução delas e teclas para ${k.letters.take(4).join(' ')} embaixo da lacuna.',
          ),
          style: T.body(16, pal.muted, height: 1.45),
        ),
      ],
    );
  }

  // -- 4: where to start

  Widget _startStep(BuildContext context) {
    final pal = Look.of(context).pal;
    final app = App.I;
    final k = Kingdom.of(_k);
    final explained = app.clash ? app.via : app.langCode;
    Widget option(bool test, Widget icon, String title, String note) => _row(
      context,
      on: _test == test,
      onTap: () => setState(() => _test = test),
      label: title,
      child: Row(
        children: [
          SizedBox(width: 30, child: Center(child: icon)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: T.body(17, pal.ink, w: FontWeight.w700)),
                Text(note, style: T.body(14, pal.muted)),
              ],
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(AvatarPicker.title, textAlign: TextAlign.center, style: T.display(32, pal.ink)),
        const SizedBox(height: 14),
        const AvatarPicker(job: 'peasant'),
        const SizedBox(height: 22),
        Text(
          tr(
            'Dari mana kamu mulai?',
            'Where do you start?',
            '¿Por dónde empiezas?',
            'Par où commences-tu ?',
            'Wo fängst du an?',
            'Por onde você começa?',
          ),

          style: T.display(25, pal.ink),
        ),
        const SizedBox(height: 6),
        Text(
          tr(
            'Mulai dari dasar atau ikuti ujian untuk langsung naik hingga Baron.',
            'Start from the basics or take the placement test to begin as high as Baron.',
            'Empieza desde cero o haz la prueba para empezar hasta como Baron.',
            'Pars de zéro ou passe le test pour commencer au rang de Baron au maximum.',
            'Beginne mit den Grundlagen oder starte nach dem Test bis zum Rang Baron.',
            'Comece do básico ou faça o teste para começar até como Baron.',
          ),
          style: T.body(16, pal.muted),
        ),
        const SizedBox(height: 12),
        option(
          false,
          const Art('books', size: 30),
          tr(
            'Mulai sebagai Peasant',
            'Start as a Peasant',
            'Empezar como Peasant',
            'Commencer en Peasant',
            'Als Peasant beginnen',
            'Começar como Peasant',
          ),
          tr(
            'Dari kata dasar · CEFR A1',
            'From the basics · CEFR A1',
            'Desde lo básico · MCER A1',
            'Depuis les bases · CECRL A1',
            'Von den Grundlagen · GER A1',
            'Do básico · QECR A1',
          ),
        ),
        option(
          true,
          const Art('compass', size: 30),
          tr(
            'Ikut ujian penempatan',
            'Take the placement test',
            'Hacer la prueba de nivel',
            'Passer le test de niveau',
            'Einstufungstest machen',
            'Fazer o teste de nivelamento',
          ),
          tr(
            'Sampai 24 kata, sekitar lima menit',
            'Up to 24 words, about five minutes',
            'Hasta 24 palabras, unos cinco minutos',
            'Jusqu’à 24 mots, environ cinq minutes',
            'Bis zu 24 Wörter, etwa fünf Minuten',
            'Até 24 palavras, uns cinco minutos',
          ),
        ),
        const SizedBox(height: 12),
        const Rule(),
        const SizedBox(height: 12),
        Row(
          children: [
            KingdomArms(k.code, height: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${k.name} · ${k.language}${k.code == 'en' && app.banner.isNotEmpty ? ' · ${bannerName(app.banner)}' : ''}',
                    style: T.body(16, pal.ink, w: FontWeight.w700),
                  ),
                  Text(
                    tr(
                      'Dijelaskan dalam ${_langName(explained)}',
                      'Explained in ${_langName(explained)}',
                      'Explicado en ${_langName(explained)}',
                      'Expliqué en ${_langName(explained)}',
                      'Erklärt auf ${_langName(explained)}',
                      'Explicado em ${_langName(explained)}',
                    ),
                    style: T.body(14, pal.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
      ],
    );
  }
}

class _BannerCard extends StatelessWidget {
  final String id, title, note;
  final bool chosen;
  final VoidCallback onTap;
  const _BannerCard(this.id, this.title, this.note, this.chosen, this.onTap);

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final tint = pal.tincture(id == 'toefl' ? 3 : 2);
    return Press(
      onTap: onTap,
      label: tr(
        'Panji $title',
        'Banner $title',
        'Estandarte $title',
        'Bannière $title',
        'Banner $title',
        'Estandarte $title',
      ),
      child: Semantics(
        selected: chosen,
        child: AnimatedContainer(
          duration: Dur.of(Dur.out, Look.of(context).calm),
          clipBehavior: Clip.antiAlias,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
          decoration: BoxDecoration(
            color: chosen ? Color.lerp(pal.field, tint, .10) : pal.field,
            border: Border.all(color: chosen ? tint : pal.line, width: chosen ? 2 : 1.5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                alignment: Alignment.centerLeft,
                children: [
                  CustomPaint(size: const Size(58, 88), painter: _PennantPainter(tint)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 0, 14),
                    child: Art(id == 'toefl' ? 'books' : 'compass', size: 42),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text(title, style: T.display(28, pal.ink))),
                  if (chosen) Icon(Icons.check, size: 22, color: pal.ink),
                ],
              ),
              const SizedBox(height: 4),
              Text(note, style: T.body(15.5, pal.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PennantPainter extends CustomPainter {
  final Color color;
  _PennantPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height * 0.78)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PennantPainter old) => old.color != color;
}

// ---------------------------------------------------------------------------- the tabs

class Shell extends StatefulWidget {
  const Shell({super.key});

  /// the tab shown; anything may move it (the kingdom's name on Today opens Negeri)
  static final tab = ValueNotifier<int>(0);

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int get _tab => Shell.tab.value;
  String _guildKey = '';

  void _moved() {
    if (mounted) setState(() {});
  }

  String _guildKeyOf(App app) =>
      '${app.realm}:${app.banner}:${app.engine.rank}:${app.root.data['widgetEpoch'] ?? ''}';

  void _syncGuildDue() {
    final nextKey = _guildKeyOf(App.I);
    if (nextKey == _guildKey) return;
    _guildKey = nextKey;
    GuildDue.refresh();
  }

  @override
  void initState() {
    super.initState();
    Shell.tab.value = 0; // a new shell (a new start) opens on Today
    Shell.tab.addListener(_moved);
    GuildDue.count.addListener(_moved);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncGuildDue());
  }

  @override
  void dispose() {
    Shell.tab.removeListener(_moved);
    GuildDue.count.removeListener(_moved);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = App.I;
    final nextKey = _guildKeyOf(app);
    if (nextKey != _guildKey) {
      _guildKey = nextKey;
      WidgetsBinding.instance.addPostFrameCallback((_) => GuildDue.refresh());
    }
    final look = Look.of(context);
    final names = [
      tr('Hari ini', 'Today', 'Hoy', 'Aujourd’hui', 'Heute', 'Hoje'),
      tr('Negeri', 'Realm', 'Reino', 'Royaume', 'Reich', 'Reino'),
      tr('Karakter', 'Character', 'Personaje', 'Personnage', 'Figur', 'Personagem'),
      tr('Kronik', 'Chronicle', 'Crónica', 'Chronique', 'Chronik', 'Crônica'),
    ];
    final arena = tr('Arena', 'Arena', 'Arena', 'Arène', 'Arena', 'Arena');
    final arenaDot = GuildDue.count.value > 0 || app.game.fightOpen;
    final icons = [
      KingdomArms(app.realm, height: 30),
      const Art('compass', size: 34),
      PortraitCoin(app.game.job.id, size: 31),
      const Art('journal', size: 36),
    ];
    const pages = [Today(), RealmWorld(), HeroTab(), ChronicleTab()];
    return Material(
      type: MaterialType.transparency,
      child: Paper(
        child: Column(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: Dur.of(Dur.enter, look.calm),
                reverseDuration: Dur.of(Dur.out, look.calm),
                switchInCurve: Ease.enter,
                switchOutCurve: Ease.out,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, .026), end: Offset.zero).animate(animation),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(key: ValueKey(_tab), child: pages[_tab]),
              ),
            ),
            DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xff204b42), Color(0xff0b2825)],
                ),
                border: Border(top: BorderSide(color: Gilt.amber, width: 2)),
                boxShadow: [BoxShadow(blurRadius: 12, color: Color(0x42081210))],
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    for (var i = 0; i < names.length; i++) ...[
                      if (i == 2)
                        _DockItem(
                          title: arena,
                          icon: const Art('swords', size: 48),
                          raised: true,
                          dot: arenaDot,
                          onTap: () => Navigator.of(context)
                              .push(paperRoute<void>(context, const _ArenaGate()))
                              .then((_) => GuildDue.refresh()),
                        ),
                      _DockItem(
                        title: names[i],
                        icon: icons[i],
                        selected: i == _tab,
                        onTap: () {
                          if (_tab == i) return;
                          App.I.sfx('page', .5);
                          Shell.tab.value = i;
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  final String title;
  final Widget icon;
  final bool selected, raised, dot;
  final VoidCallback onTap;
  const _DockItem({
    required this.title,
    required this.icon,
    required this.onTap,
    this.selected = false,
    this.raised = false,
    this.dot = false,
  });

  @override
  Widget build(BuildContext context) {
    final duration = Dur.of(Dur.enter, Look.of(context).calm);
    final medallion = Container(
      width: 57,
      height: 57,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Gilt.evergreen,
        border: Border.all(color: Gilt.amber, width: 2),
        boxShadow: const [BoxShadow(color: Gilt.rule, spreadRadius: 1)],
      ),
      child: icon,
    );
    return Expanded(
      child: Press(
        label: title,
        onTap: onTap,
        sound: false,
        child: Semantics(
          selected: selected,
          child: ExcludeSemantics(
            child: SizedBox(
              height: 68,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: duration,
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: selected ? Gilt.amber : Colors.transparent, width: 3)),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [selected ? const Color(0x45ffd67f) : Colors.transparent, Colors.transparent],
                      ),
                    ),
                  ),
                  Positioned(
                    top: raised ? -11 : 8,
                    child: AnimatedScale(
                      duration: duration,
                      curve: Ease.seal,
                      scale: selected ? 1.1 : 1,
                      child: raised
                          ? Stack(
                              clipBehavior: Clip.none,
                              children: [
                                medallion,
                                if (dot)
                                  Positioned(
                                    top: 1,
                                    right: 1,
                                    child: Container(
                                      key: const Key('arena-dock-dot'),
                                      width: 11,
                                      height: 11,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Gilt.amber,
                                        border: Border.all(color: const Color(0xff0b2825), width: 2),
                                      ),
                                    ),
                                  ),
                              ],
                            )
                          : icon,
                    ),
                  ),
                  Positioned(
                    left: 3,
                    right: 3,
                    bottom: 5,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        title,
                        style: T.body(
                          14,
                          selected ? Gilt.amber : Gilt.paper,
                          w: selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ArenaGate extends StatelessWidget {
  const _ArenaGate();
  @override
  Widget build(BuildContext context) {
    final g = App.I.game;
    final foe = g.enemy;
    final arena = tr('Arena', 'Arena', 'Arena', 'Arène', 'Arena', 'Arena');
    return Leaf(
      padding: EdgeInsets.zero,
      child: ListView(
        children: [
          StoryCover(
            day: 'court',
            night: 'hall',
            jewel: garbTint(g.job.garb),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                  child: Row(
                    children: [
                      Press(
                        onTap: () => Navigator.of(context).pop(),
                        label: tr('Kembali', 'Back', 'Volver', 'Retour', 'Zurück', 'Voltar'),
                        child: const SizedBox.square(dimension: 48, child: Icon(Icons.arrow_back, color: Gilt.paper)),
                      ),
                      Expanded(
                        child: Text(arena, textAlign: TextAlign.center, style: T.display(30, Gilt.paper)),
                      ),
                      const SizedBox.square(dimension: 48),
                    ],
                  ),
                ),
                AspectRatio(
                  aspectRatio: 1.68,
                  child: LayoutBuilder(
                    builder: (context, box) => Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        Align(
                          alignment: foe == null ? Alignment.bottomCenter : const Alignment(-.94, 1),
                          child: Rise(
                            child: HeroSprite(
                              jobId: g.job.id,
                              garb: g.job.garb,
                              tier: g.job.tier,
                              livery: App.I.livery,
                              weapon: g.tone('weapon'),
                              shield: g.tone('shield'),
                              cloak: g.tone('cloak'),
                              size: box.maxWidth * .46,
                              battle: foe == null ? null : kAlwaysDismissedAnimation,
                            ),
                          ),
                        ),
                        if (foe != null)
                          Align(
                            alignment: const Alignment(.97, 1),
                            child: Rise(
                              delay: Dur.beat,
                              child: EnemySprite(sprite: foe.sprite, tone: foe.tone, size: box.maxWidth * .48),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Gilt.evergreen, Gilt.pine, Color(0xff512426)]),
                    border: Border(top: BorderSide(color: Gilt.rule)),
                  ),
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(g.job.name, textAlign: TextAlign.center, style: T.display(21, Gilt.paper)),
                            SpellAffinities(CombatArt.of(g.job.id), color: Gilt.paper),
                            if (foe != null)
                              Text(
                                '“${LoreBook.job(g.job.id).quote}”',
                                textAlign: TextAlign.center,
                                style: T.display(15, Gilt.paper, italic: true),
                              ),
                          ],
                        ),
                      ),
                      if (foe != null) ...[
                        const Art('swords', size: 46),
                        Expanded(
                          child: Text(foe.name, textAlign: TextAlign.center, style: T.display(21, Gilt.paper)),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Padding(padding: EdgeInsets.fromLTRB(18, 26, 18, 20), child: FightCard(inArena: true)),
          const Padding(padding: EdgeInsets.fromLTRB(18, 2, 18, 28), child: ArenaGuildSection()),
        ],
      ),
    );
  }
}

/// A tab's content: safe area on top, centred column, scrolls when the screen is short.
class TabBody extends StatelessWidget {
  final List<Widget> children;

  /// candlelight wavering over the page at night (Today)
  final bool candle;
  final Widget? cover;
  const TabBody({super.key, this.cover, required this.children, this.candle = false});

  @override
  Widget build(BuildContext context) {
    final body = SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: EdgeInsets.only(top: cover == null ? 18 : 0, bottom: 24),
            children: [
              ?cover,
              for (final child in children) Padding(padding: const EdgeInsets.symmetric(horizontal: 17), child: child),
            ],
          ),
        ),
      ),
    );
    if (!candle) return body;
    return Stack(
      children: [
        const Positioned.fill(child: CandleLight()),
        body,
      ],
    );
  }
}

Future<void> runFrom(BuildContext context, RunScreen screen) async {
  await Navigator.of(context).push(runRoute(screen));
  App.I.changed();
  await GuildDue.refresh();
}

/// the fight that stands next, as a card with the enemy on it; shown on Today and under the map
class FightCard extends StatelessWidget {
  final bool inArena;
  const FightCard({super.key, this.inArena = false});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final e = App.I.engine, g = App.I.game;
    final rank = e.rank;
    if (e.shaky) {
      return Notice(
        title: tr(
          'Gelarmu goyah',
          'Your title wavers',
          'Tu título se tambalea',
          'Ton titre vacille',
          'Dein Titel wankt',
          'Seu título vacila',
        ),
        text: tr(
          'Kata dari ranah yang sudah kamu kuasai banyak yang lepas. Pertahankan gelar ${rankNames[rank]} dalam ${e.shakyDaysLeft} hari, atau gelar turun.',
          'Many words from the lands you already hold have slipped. Defend the title of ${rankNames[rank]} within ${e.shakyDaysLeft} days, or it is lost.',
          'Muchas palabras de las tierras que ya dominas se han escapado. Defiende el título de ${rankNames[rank]} en ${e.shakyDaysLeft} días o lo perderás.',
          'Beaucoup de mots des terres que tu tiens t’ont échappé. Défends le titre de ${rankNames[rank]} dans les ${e.shakyDaysLeft} jours, sinon il est perdu.',
          'Viele Wörter aus deinen Ländern sind dir entglitten. Verteidige den Titel ${rankNames[rank]} innerhalb von ${e.shakyDaysLeft} Tagen, sonst ist er verloren.',
          'Muitas palavras das terras que você já tem escaparam. Defenda o título de ${rankNames[rank]} em até ${e.shakyDaysLeft} dias, ou ele será perdido.',
        ),
        action: tr(
          'Pertahankan gelar',
          'Defend the title',
          'Defender el título',
          'Défendre le titre',
          'Titel verteidigen',
          'Defender o título',
        ),
        strong: true,
        onTap: () => runFrom(context, RunScreen(kind: RunKind.defence, tier: rank)),
      );
    }
    final en = g.enemy;
    if (en == null) {
      return Notice(
        title: tr(
          'Takhta di tanganmu',
          'The throne is yours',
          'El trono es tuyo',
          'Le trône est à toi',
          'Der Thron gehört dir',
          'O trono é seu',
        ),
        text: tr(
          'Tidak ada lawan di atas King. Jaga kata-katamu tetap kukuh.',
          'There is no foe above a King. Keep your words solid.',
          'No hay enemigo por encima de un King. Mantén firmes tus palabras.',
          'Aucun ennemi au-dessus d’un King. Garde tes mots bien ancrés.',
          'Über einem King gibt es keinen Gegner. Halte deine Wörter fest.',
          'Não há inimigo acima de um King. Mantenha suas palavras firmes.',
        ),
      );
    }
    final next = rank + 1;
    final st = e.stat(next);
    final need = (st.total * g.fightNeeds).ceil();
    final open = g.fightOpen;
    final cooling = g.enemyIsBoss ? e.cooling : e.subCooldown > e.now();
    return Rise(
      delay: Dur.beat,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: pal.field,
          border: Border.all(color: pal.gold),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (!inArena) ...[
                  FoeStage(sprite: en.sprite, tone: en.tone, boss: en.boss, width: en.boss ? 118 : 100),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Label(
                        en.boss
                            ? tr(
                                'Boss · menuju ${rankNames[next]}',
                                'Boss · on the way to ${rankNames[next]}',
                                'Jefe · camino a ${rankNames[next]}',
                                'Boss · en route vers ${rankNames[next]}',
                                'Boss · auf dem Weg zum ${rankNames[next]}',
                                'Boss · a caminho de ${rankNames[next]}',
                              )
                            : tr(
                                'Penjaga jalan · tingkat ${stageName(e.stage)}',
                                'Guard of the road · stage ${stageName(e.stage)}',
                                'Guardián del camino · etapa ${stageName(e.stage)}',
                                'Gardien de la route · étape ${stageName(e.stage)}',
                                'Wächter der Straße · Stufe ${stageName(e.stage)}',
                                'Guardião da estrada · etapa ${stageName(e.stage)}',
                              ),
                      ),
                      const SizedBox(height: 2),
                      if (!inArena) Text(en.name, style: T.display(25, pal.ink)),
                      if (en.threat.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(en.threat, style: T.display(inArena ? 23 : 15.5, pal.bad, italic: true)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (open) ...[
              Text(
                en.boss
                    ? tr(
                        '${Engine.trialSize} kata, ${Engine.trialSeconds} detik tiap kata, tanpa petunjuk. Tumbang pada ${Engine.trialPass} pukulan; kamu kalah pada pukulan kelima yang meleset. Setelah separuh nyawanya hilang ia murka: ${Engine.rageCut} detik lebih sedikit tiap kata.',
                        '${Engine.trialSize} words, ${Engine.trialSeconds} seconds each, no hints. It falls at ${Engine.trialPass} blows; you lose at the fifth blow that misses. Once half its life is gone it rages: ${Engine.rageCut} seconds fewer per word.',
                        '${Engine.trialSize} palabras, ${Engine.trialSeconds} segundos cada una, sin pistas. Cae con ${Engine.trialPass} golpes; pierdes al quinto golpe fallado. Cuando pierde la mitad de su vida se enfurece: ${Engine.rageCut} segundos menos por palabra.',
                        '${Engine.trialSize} mots, ${Engine.trialSeconds} secondes chacun, sans indice. Il tombe après ${Engine.trialPass} coups ; tu perds au cinquième coup manqué. Une fois la moitié de sa vie perdue, il entre en fureur : ${Engine.rageCut} secondes de moins par mot.',
                        '${Engine.trialSize} Wörter, je ${Engine.trialSeconds} Sekunden, keine Hilfen. Er fällt nach ${Engine.trialPass} Hieben; du verlierst beim fünften Fehlschlag. Ist die Hälfte seines Lebens weg, rast er: ${Engine.rageCut} Sekunden weniger pro Wort.',
                        '${Engine.trialSize} palavras, ${Engine.trialSeconds} segundos cada, sem dicas. Ele cai com ${Engine.trialPass} golpes; você perde no quinto golpe errado. Quando perde metade da vida, fica furioso: ${Engine.rageCut} segundos a menos por palavra.',
                      )
                    : tr(
                        '${g.subCards} kata, ${Engine.trialSeconds + g.perk('subTime')} detik tiap kata. Tumbang pada ${Engine.subPass} pukulan; kamu punya ${g.subCards - Engine.subPass + 1} nyawa.',
                        '${g.subCards} words, ${Engine.trialSeconds + g.perk('subTime')} seconds each. It falls at ${Engine.subPass} blows; you have ${g.subCards - Engine.subPass + 1} lives.',
                        '${g.subCards} palabras, ${Engine.trialSeconds + g.perk('subTime')} segundos cada una. Cae con ${Engine.subPass} golpes; tienes ${g.subCards - Engine.subPass + 1} vidas.',
                        '${g.subCards} mots, ${Engine.trialSeconds + g.perk('subTime')} secondes chacun. Il tombe après ${Engine.subPass} coups ; tu as ${g.subCards - Engine.subPass + 1} vies.',
                        '${g.subCards} Wörter, je ${Engine.trialSeconds + g.perk('subTime')} Sekunden. Er fällt nach ${Engine.subPass} Hieben; du hast ${g.subCards - Engine.subPass + 1} Leben.',
                        '${g.subCards} palavras, ${Engine.trialSeconds + g.perk('subTime')} segundos cada. Ele cai com ${Engine.subPass} golpes; você tem ${g.subCards - Engine.subPass + 1} vidas.',
                      ),
                style: T.body(15.5, pal.muted, height: 1.4),
              ),
              const SizedBox(height: 12),
              InkButton(
                tr(
                  'Lawan ${en.name}',
                  'Fight the ${en.name}',
                  'Enfrentar a ${en.name}',
                  'Affronter ${en.name}',
                  'Gegen ${en.name} kämpfen',
                  'Lutar contra ${en.name}',
                ),
                outline: !inArena,
                onTap: () => runFrom(context, RunScreen(kind: en.boss ? RunKind.trial : RunKind.sub, tier: next)),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      cooling
                          ? tr(
                              'Memulihkan diri',
                              'Recovering',
                              'Recuperándose',
                              'En récupération',
                              'Erholt sich',
                              'Recuperando-se',
                            )
                          : tr(
                              'Belum bisa dilawan',
                              'Cannot be fought yet',
                              'Aún no se puede enfrentar',
                              'Pas encore affrontable',
                              'Noch nicht bekämpfbar',
                              'Ainda não dá para lutar',
                            ),
                      style: T.body(16, pal.ink, w: FontWeight.w500),
                    ),
                  ),
                  Text(
                    tr(
                      '${st.solid} dari $need kata kukuh',
                      '${st.solid} of $need solid words',
                      '${st.solid} de $need palabras firmes',
                      '${st.solid} mots ancrés sur $need',
                      '${st.solid} von $need gefestigten Wörtern',
                      '${st.solid} de $need palavras firmes',
                    ),
                    style: T.body(15, pal.muted),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Bar(need == 0 ? 0 : st.solid / need, height: 6),
              const SizedBox(height: 8),
              Text(
                cooling
                    ? (en.boss
                          ? tr(
                              'Boss bisa dilawan lagi besok.',
                              'The boss can be fought again tomorrow.',
                              'Podrás volver a enfrentarte al jefe mañana.',
                              'Tu pourras affronter le boss à nouveau demain.',
                              'Gegen den Boss kannst du morgen wieder kämpfen.',
                              'Dá para lutar contra o boss de novo amanhã.',
                            )
                          : tr(
                              'Musuh ini bisa dilawan lagi dalam beberapa jam.',
                              'This foe can be fought again in a few hours.',
                              'Podrás volver a enfrentarte a este enemigo en unas horas.',
                              'Tu pourras affronter cet ennemi à nouveau dans quelques heures.',
                              'Gegen diesen Gegner kannst du in ein paar Stunden wieder kämpfen.',
                              'Dá para lutar contra este inimigo de novo em algumas horas.',
                            ))
                    : tr(
                        'Kata menjadi kukuh setelah kamu mengingatnya lebih dari seminggu lewat celah kalimat.',
                        'A word becomes solid once you have remembered it for more than a week through the gap in a sentence.',
                        'Una palabra se vuelve firme cuando la recuerdas más de una semana a través del hueco de una frase.',
                        'Un mot devient ancré quand tu t’en souviens plus d’une semaine grâce au trou d’une phrase.',
                        'Ein Wort ist gefestigt, wenn du es länger als eine Woche über die Lücke im Satz behalten hast.',
                        'Uma palavra fica firme quando você a lembra por mais de uma semana pela lacuna de uma frase.',
                      ),
                style: T.body(15, pal.muted, height: 1.4),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------- Today

/// What the realm asks of today beyond the plan: the fog of waiting reviews and the gate it closes, the exam ahead
/// (a World Boss) and its weeks of preparation, the rested bonus after days away, and the training ground.
class TodayStatus extends StatelessWidget {
  const TodayStatus({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    final e = App.I.engine, g = App.I.game;
    final due = e.dueCount;
    final days = e.examDays;
    final lines = <String>[
      if (e.gateReason == 'fog')
        tr(
          'Kabut menebal: $due kata menunggu. Gerbang kata baru tertutup sampai kurang dari ${Engine.gateShut}.',
          'The fog thickens: $due words are waiting. The gate to new words stays shut until fewer than ${Engine.gateShut}.',
          'La niebla se espesa: $due palabras esperan. La puerta de las palabras nuevas sigue cerrada hasta bajar de ${Engine.gateShut}.',
          'Le brouillard s’épaissit : $due mots attendent. La porte des nouveaux mots reste fermée sous ${Engine.gateShut}.',
          'Der Nebel wird dichter: $due Wörter warten. Das Tor zu neuen Wörtern bleibt zu, bis es weniger als ${Engine.gateShut} sind.',
          'A névoa engrossa: $due palavras esperam. O portão das palavras novas fica fechado até menos de ${Engine.gateShut}.',
        )
      else if (due > Engine.gateHalf && e.gateReason.isEmpty)
        tr(
          'Kabut mulai naik: $due kata menunggu, jadi kata baru hari ini separuh dulu.',
          'The fog is rising: $due words are waiting, so today brings half the new words.',
          'La niebla sube: $due palabras esperan, así que hoy llegan la mitad de palabras nuevas.',
          'Le brouillard monte : $due mots attendent, alors aujourd’hui ne vient que la moitié des nouveaux mots.',
          'Der Nebel steigt: $due Wörter warten, darum kommen heute nur halb so viele neue.',
          'A névoa sobe: $due palavras esperam, então hoje vêm metade das palavras novas.',
        ),
      if (days != null && e.raidPrep)
        tr(
          'Persiapan Raid: ujian $days hari lagi. Kata baru berhenti; yang diulang kata yang paling lemah.',
          'Raid preparation: the exam is in $days days. New words stop; the weakest ones are reviewed.',
          'Preparación del asalto: el examen es en $days días. Se acaban las palabras nuevas; se repasan las más débiles.',
          'Préparation du raid : l’examen est dans $days jours. Plus de nouveaux mots ; on révise les plus fragiles.',
          'Raid-Vorbereitung: die Prüfung ist in $days Tagen. Keine neuen Wörter mehr; die schwächsten werden wiederholt.',
          'Preparação do raide: a prova é em $days dias. As palavras novas param; as mais fracas são revisadas.',
        )
      else if (days != null)
        tr(
          'World Boss: ujianmu $days hari lagi. Jadwal ulangan tidak akan melewati hari itu.',
          'World Boss: your exam is $days days away. No review is set past that day.',
          'Jefe mundial: tu examen es en $days días. Ningún repaso pasa de ese día.',
          'Boss mondial : ton examen est dans $days jours. Aucune révision ne dépasse ce jour.',
          'Weltboss: deine Prüfung ist in $days Tagen. Keine Wiederholung liegt nach diesem Tag.',
          'Chefão mundial: sua prova é em $days dias. Nenhuma revisão passa desse dia.',
        ),
      if (e.restedYesterday && e.dayLog(Engine.dayKey(e.now())).every((v) => v == 0))
        tr(
          'Kemarin kamu istirahat. Lilin cadanganmu terpakai, apimu tetap menyala.',
          'You rested yesterday. Your spare candle was used; your flame is still lit.',
          'Ayer descansaste. Se usó tu vela de reserva; tu llama sigue encendida.',
          'Hier, tu t’es reposé. Ta bougie de réserve a servi ; ta flamme brûle toujours.',
          'Gestern hast du pausiert. Deine Reservekerze wurde gebraucht; deine Flamme brennt weiter.',
          'Ontem você descansou. Sua vela reserva foi usada; sua chama continua acesa.',
        ),
      if (g.rested > 0)
        tr(
          'Selamat kembali. ${g.rested} XP berikutnya dihitung dua kali.',
          'Welcome back. The next ${g.rested} XP count twice.',
          'Bienvenido de nuevo. Los próximos ${g.rested} XP cuentan doble.',
          'Bon retour. Les ${g.rested} prochains XP comptent double.',
          'Willkommen zurück. Die nächsten ${g.rested} XP zählen doppelt.',
          'Bem-vindo de volta. Os próximos ${g.rested} XP contam em dobro.',
        ),
    ];
    // the training ground opens from the Squire on, or as soon as an exam is set
    final train = days != null || (e.rank >= 1 && g.nemeses.isNotEmpty);
    if (lines.isEmpty && !train) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(l, style: T.body(15, pal.ink, height: 1.4)),
            ),
          if (train)
            Align(
              alignment: Alignment.centerLeft,
              child: Press(
                onTap: () => runFrom(context, const RunScreen(kind: RunKind.learn, practice: true)),
                label: tr(
                  'Lapangan Latihan',
                  'Training ground',
                  'Campo de entrenamiento',
                  'Terrain d’entraînement',
                  'Übungsplatz',
                  'Campo de treino',
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    tr(
                      'Lapangan Latihan: ulang kata lemah tanpa mengubah jadwal →',
                      'Training ground: go over weak words without touching the schedule →',
                      'Campo de entrenamiento: repasa palabras débiles sin tocar el calendario →',
                      'Terrain d’entraînement : repasse les mots fragiles sans toucher au calendrier →',
                      'Übungsplatz: schwache Wörter üben, ohne den Plan zu ändern →',
                      'Campo de treino: revise palavras fracas sem mexer no cronograma →',
                    ),
                    style: T.body(15, pal.ink, w: FontWeight.w600),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class Today extends StatefulWidget {
  const Today({super.key});
  @override
  State<Today> createState() => _TodayState();
}

class _TodayState extends State<Today> {
  final _meter = GlobalKey();
  (Offset, Offset)? _reward;

  void _flyToMeter(BuildContext source) {
    final meter = _meter.currentContext?.findRenderObject() as RenderBox?;
    final row = source.findRenderObject() as RenderBox?;
    final bounds = context.findRenderObject() as RenderBox?;
    if (meter == null || row == null || bounds == null || !meter.attached || !meter.hasSize) return;
    final dest = meter.localToGlobal(meter.size.center(Offset.zero), ancestor: bounds);
    if (dest.dy < 0) return;
    final start = row.localToGlobal(Offset(32, row.size.height / 2), ancestor: bounds);
    setState(() => _reward = (start, dest));
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final app = App.I;
    final e = app.engine, g = app.game;
    final rank = e.rank;
    final plan = e.plan();
    final moreFresh = e.freshWords(10).length;
    final advice = g.advice();
    final quests = g.daily;

    final next = min(rank + 1, Engine.maxRank);
    final road = e.stat(next);
    final wideText = MediaQuery.textScalerOf(context).scale(14) > 17;
    final safeHeight = MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).vertical;
    final short = safeHeight < (wideText ? 740 : 625);
    final actions = <Widget>[
      if (!plan.empty)
        InkButton(
          plan.doneToday > 0
              ? tr(
                  'Lanjut belajar',
                  'Continue learning',
                  'Seguir aprendiendo',
                  'Continuer d’apprendre',
                  'Weiterlernen',
                  'Continuar aprendendo',
                )
              : tr(
                  'Mulai belajar',
                  'Start learning',
                  'Empezar a aprender',
                  'Commencer à apprendre',
                  'Lernen beginnen',
                  'Começar a aprender',
                ),
          onTap: () => runFrom(context, const RunScreen(kind: RunKind.learn)),
        )
      else ...[
        Text(
          plan.doneToday > 0
              ? tr(
                  'Tercatat. Tugas hari ini selesai.',
                  'Noted. Today\'s tasks are done.',
                  'Anotado. Las tareas de hoy están hechas.',
                  'Noté. Les tâches du jour sont faites.',
                  'Verzeichnet. Die Aufgaben für heute sind erledigt.',
                  'Registrado. As tarefas de hoje estão feitas.',
                )
              : tr(
                  'Belum ada yang perlu diulang hari ini.',
                  'Nothing needs review today.',
                  'Hoy no hay nada que repasar.',
                  'Rien à réviser aujourd’hui.',
                  'Heute ist nichts zu wiederholen.',
                  'Nada precisa de revisão hoje.',
                ),
          style: T.display(22, pal.ink, italic: true),
        ),
        const SizedBox(height: 12),
        if (moreFresh > 0 && e.gateReason.isEmpty)
          InkButton(
            tr(
              'Tambah $moreFresh kata baru',
              'Add $moreFresh new words',
              'Añadir $moreFresh palabras nuevas',
              'Ajouter $moreFresh nouveaux mots',
              '$moreFresh neue Wörter hinzufügen',
              'Adicionar $moreFresh palavras novas',
            ),
            outline: true,
            onTap: () => runFrom(context, const RunScreen(kind: RunKind.learn, extraFresh: 10)),
          ),
      ],
    ];
    final dye = garbTint(g.job.garb);
    final streak = tr(
      'Rentetan ${e.streak} hari',
      '${e.streak}-day streak',
      'Racha de ${e.streak} días',
      'Série de ${e.streak} jours',
      '${e.streak} Tage in Folge',
      '${e.streak} dias seguidos',
    );
    final body = TabBody(
      candle: true,
      cover: StoryCover(
        day: 'dawn',
        night: 'dusk',
        alignment: const Alignment(.54, 0),
        jewel: dye,
        child: Column(
          children: [
            Stack(
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xef061f1b), Color(0xc1082720), Color(0x000d2422)],
                        stops: [0, .38, .78],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  top: 63,
                  child: Align(
                    alignment: const Alignment(1.18, 1),
                    child: FractionallySizedBox(
                      widthFactor: wideText ? .5 : .6,
                      child: Press(
                        onTap: () => Shell.tab.value = 2,
                        label: g.job.name,
                        child: Stack(
                          alignment: Alignment.bottomCenter,
                          fit: StackFit.expand,
                          children: [
                            Align(
                              alignment: Alignment.center,
                              child: SunDial(min(MediaQuery.sizeOf(context).width * .54, 228.0)),
                            ),
                            Portrait(g.job.id),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 6, 8, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(child: KingdomName(overArt: true)),
                          if (e.streak > 0)
                            Semantics(
                              label: streak,
                              excludeSemantics: true,
                              child: Tooltip(
                                message: streak,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Gilt.pine,
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(color: Gilt.rule),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.local_fire_department_rounded, color: Gilt.amber, size: 18),
                                      const SizedBox(width: 3),
                                      Text('${e.streak}', style: T.body(15, Gilt.paper, w: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          const _Medallion(child: DonateButton(color: Gilt.light)),
                          _Medallion(
                            child: Press(
                              onTap: () => Navigator.of(context).push(paperRoute<void>(context, const SettingsPage())),
                              label: tr(
                                'Pengaturan',
                                'Settings',
                                'Ajustes',
                                'Réglages',
                                'Einstellungen',
                                'Configurações',
                              ),
                              child: const SizedBox.square(
                                dimension: 48,
                                child: Icon(Icons.tune, color: Gilt.paper, size: 22),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: short ? 12 : 48),
                      FractionallySizedBox(
                        widthFactor: wideText ? .56 : .50,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (g.job.name != rankNames[rank]) ...[
                              Row(
                                children: [
                                  Art(g.gearOf(g.equipped('weapon'))?.id ?? 'w0', size: 22),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      rankNames[rank],
                                      style: T.body(17, Gilt.light, w: FontWeight.w700).copyWith(letterSpacing: 1.25),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                            ],
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                g.job.name,
                                style: T
                                    .display(43, Gilt.paper, height: 1.08)
                                    .copyWith(
                                      shadows: const [Shadow(offset: Offset(0, 2), blurRadius: 6, color: Colors.black)],
                                    ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${rank < Engine.maxRank ? '${tr('tingkat', 'stage', 'etapa', 'étape', 'Stufe', 'etapa')} ${stageName(e.stage)} · ' : ''}Level ${g.level}${g.title.isEmpty ? '' : ' · ${g.title}'}',
                              style: T.body(15, Gilt.paper, w: FontWeight.w500),
                            ),
                            SizedBox(height: short ? 10 : 18),
                            FractionallySizedBox(
                              widthFactor: .91,
                              child: Bar(
                                g.levelShare,
                                key: _meter,
                                height: 7,
                                color: Gilt.amber,
                                track: const Color(0x997b8566),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              tr(
                                '${g.toNext} XP lagi ke level ${g.level + 1}',
                                '${g.toNext} XP to level ${g.level + 1}',
                                '${g.toNext} XP para el nivel ${g.level + 1}',
                                '${g.toNext} XP avant le niveau ${g.level + 1}',
                                '${g.toNext} XP bis Stufe ${g.level + 1}',
                                '${g.toNext} XP até o nível ${g.level + 1}',
                              ),
                              style: T.body(14, Gilt.light, w: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Gilt.pine, Gilt.evergreen, Gilt.pine]),
                border: Border(top: BorderSide(color: Gilt.rule)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Row(
                children: [
                  _Tile(
                    'books',
                    plan.reviews,
                    tr('ulang', 'to review', 'por repasar', 'à réviser', 'zu wiederholen', 'para revisar'),
                  ),
                  const SizedBox(width: 1, height: 32, child: ColoredBox(color: Color(0x668db0a1))),
                  _Tile(
                    'letter',
                    plan.fresh,
                    tr('kata baru', 'new words', 'palabras nuevas', 'nouveaux mots', 'neue Wörter', 'palavras novas'),
                  ),
                  const SizedBox(width: 1, height: 32, child: ColoredBox(color: Color(0x668db0a1))),
                  _Tile('aegis', e.solidTotal, tr('kukuh', 'solid', 'firmes', 'ancrés', 'gefestigt', 'firmes')),
                ],
              ),
            ),
          ],
        ),
      ),
      children: [
        const SizedBox(height: 21),
        if (short) ...[...actions, const SizedBox(height: 13)],
        Text(rankGreeting(rank), textAlign: TextAlign.center, style: T.display(18.5, pal.muted, italic: true)),
        if (!short) ...[const SizedBox(height: 13), ...actions],
        const TodayStatus(),
        const SizedBox(height: 20),
        ChapterLabel(
          tr(
            'Quest hari ini',
            'Today\'s quests',
            'Misiones de hoy',
            'Quêtes du jour',
            'Aufgaben für heute',
            'Missões de hoje',
          ),
        ),
        const SizedBox(height: 4),
        for (final (i, q) in quests.indexed)
          Rise(
            delay: Dur.beat + Dur.step * (i + 1),
            child: QuestRow(q, onClaim: look.calm ? null : _flyToMeter),
          ),
        const SizedBox(height: 14),
        const FightCard(),
        const SizedBox(height: 12),
        Text(
          tr(
            'Kosakata setara ${scoreLine(rank, app.realm == 'en' ? app.banner : '')}',
            'Vocabulary on a par with ${scoreLine(rank, app.realm == 'en' ? app.banner : '')}',
            'Vocabulario equivalente a ${scoreLine(rank, app.realm == 'en' ? app.banner : '')}',
            'Vocabulaire équivalent à ${scoreLine(rank, app.realm == 'en' ? app.banner : '')}',
            'Wortschatz auf dem Niveau von ${scoreLine(rank, app.realm == 'en' ? app.banner : '')}',
            'Vocabulário no nível de ${scoreLine(rank, app.realm == 'en' ? app.banner : '')}',
          ),
          style: T.body(14, pal.muted),
        ),
        if (rank < Engine.maxRank) ...[
          const SizedBox(height: 14),
          Rise(
            delay: Dur.beat,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: pal.field,
                border: Border.all(color: pal.line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Shield(next, width: 18, hollow: true),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tr(
                            'Jalan ke ${rankNames[next]} · ${(road.share * 100).round()}% kata kukuh',
                            'The road to ${rankNames[next]} · ${(road.share * 100).round()}% of words solid',
                            'Camino a ${rankNames[next]} · ${(road.share * 100).round()}% de palabras firmes',
                            'Route vers ${rankNames[next]} · ${(road.share * 100).round()} % de mots ancrés',
                            'Der Weg zum ${rankNames[next]} · ${(road.share * 100).round()} % der Wörter gefestigt',
                            'O caminho até ${rankNames[next]} · ${(road.share * 100).round()}% das palavras firmes',
                          ),
                          style: T.body(14.5, pal.ink, w: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _RoadBar(road.share),
                  const SizedBox(height: 6),
                  Text(
                    tr(
                      'Ujian penobatan terbuka di ${(Engine.openShare * 100).round()}%.',
                      'The coronation trial opens at ${(Engine.openShare * 100).round()}%.',
                      'La prueba de coronación se abre al ${(Engine.openShare * 100).round()} %.',
                      'L’épreuve du couronnement s’ouvre à ${(Engine.openShare * 100).round()} %.',
                      'Die Krönungsprüfung öffnet sich bei ${(Engine.openShare * 100).round()} %.',
                      'A prova de coroação abre em ${(Engine.openShare * 100).round()}%.',
                    ),
                    style: T.body(13, pal.muted),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (g.ledger != null) LedgerCard(g.ledger!),
        const Padding(padding: EdgeInsets.only(top: 12), child: LawCard()),
        if (advice.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            decoration: BoxDecoration(color: pal.deep, borderRadius: BorderRadius.circular(12)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline, size: 20, color: pal.ink),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr(
                          'Saran hari ini',
                          'Advice for today',
                          'Consejo de hoy',
                          'Conseil du jour',
                          'Rat für heute',
                          'Conselho de hoje',
                        ),
                        style: T.body(14.5, pal.ink, w: FontWeight.w700),
                      ),
                      for (final a in advice)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(a, style: T.body(15, pal.ink, height: 1.4)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        body,
        if (_reward case (final start, final end))
          IgnorePointer(
            child: RepaintBoundary(
              child: TweenAnimationBuilder<double>(
                key: ValueKey(start),
                tween: Tween(begin: 0, end: 1),
                duration: Dur.of(Dur.float, look.calm),
                onEnd: () => setState(() => _reward = null),
                builder: (_, t, _) => CustomPaint(painter: RewardFlight(start, end, t)),
              ),
            ),
          ),
      ],
    );
  }
}

/// the bar toward the next title, with the mark where the coronation trial opens
class _RoadBar extends StatelessWidget {
  final double share;
  const _RoadBar(this.share);

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return LayoutBuilder(
      builder: (context, box) => Stack(
        clipBehavior: Clip.none,
        children: [
          Bar(share, height: 8),
          Positioned(
            left: box.maxWidth * Engine.openShare - 1,
            top: -3,
            child: Container(width: 2, height: 14, color: look.pal.gold),
          ),
        ],
      ),
    );
  }
}

/// a number in a box that counts up when it first shows
/// A 34dp coin with a full 48dp target.
class _Medallion extends StatelessWidget {
  final Widget child;
  const _Medallion({required this.child});
  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      Container(
        width: 35,
        height: 35,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Gilt.pine,
          border: Border.all(color: Gilt.rule),
        ),
      ),
      child,
    ],
  );
}

class _Tile extends StatelessWidget {
  final int n;
  final String what;
  final String icon;
  const _Tile(this.icon, this.n, this.what);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        label: '$n $what',
        child: ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (MediaQuery.textScalerOf(context).scale(14) < 17) ...[
                Art(icon, size: MediaQuery.sizeOf(context).width < 360 ? 27 : 36),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Odometer(n, from: 0, format: _grouped, style: T.display(25, Gilt.paper, height: 1.05)),
                    ),
                    Text(what, style: T.body(14, Gilt.light)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _grouped(int v) {
    final s = '$v';
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }
}

class QuestRow extends StatelessWidget {
  final Quest q;
  final ValueChanged<BuildContext>? onClaim;
  const QuestRow(this.q, {super.key, this.onClaim});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final pal = look.pal;
    final calm = look.calm;
    final ready = q.done && !q.claimed;
    final illustration = switch (q.id) {
      'rev' => 'journal',
      'new' => 'books',
      'weak' || 'clean' => 'aegis',
      'combo' || 'ans150' => 'swords',
      'fast' => 'compass',
      _ => 'letter',
    };
    final icon = q.claimed
        ? 'reward'
        : ready
        ? 'coffer'
        : illustration;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.fromLTRB(10, 11, 10, 11),
      decoration: BoxDecoration(
        color: ready ? Color.lerp(pal.field, pal.gold, .11) : pal.field,
        border: Border.all(color: ready ? pal.gold : pal.line),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          if (MediaQuery.textScalerOf(context).scale(14) < 17) ...[
            AnimatedSwitcher(
              duration: Dur.of(Dur.write, calm),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: animation.drive(CurveTween(curve: Ease.seal)),
                child: child,
              ),
              child: Art(icon, key: ValueKey(icon), size: 41),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  q.text,
                  style: T
                      .body(16.5, q.claimed ? pal.muted : pal.ink, w: FontWeight.w500)
                      .copyWith(decoration: q.claimed ? TextDecoration.lineThrough : null),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: Bar(q.goal == 0 ? 0 : q.prog / q.goal, height: 5)),
                    const SizedBox(width: 10),
                    Text('${min(q.prog, q.goal)}/${q.goal}', style: T.body(14, pal.muted)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (ready)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 102),
              child: Press(
                onTap: () {
                  if (q.claimed) return;
                  final news = App.I.game.claim(q);
                  onClaim?.call(context);
                  App.I.sfx(news.isEmpty ? 'rise' : 'levelup', 0.8);
                  App.I.changed();
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: Look.of(context).accent, borderRadius: BorderRadius.circular(9)),
                  child: Text(
                    tr(
                      'Ambil +${App.I.game.questXp(q)}',
                      'Take +${App.I.game.questXp(q)}',
                      'Cobrar +${App.I.game.questXp(q)}',
                      'Prendre +${App.I.game.questXp(q)}',
                      '+${App.I.game.questXp(q)} nehmen',
                      'Pegar +${App.I.game.questXp(q)}',
                    ),
                    textAlign: TextAlign.center,
                    style: T.body(15.5, pal.onAccent, w: FontWeight.w700),
                  ),
                ),
              ),
            )
          else
            SizedBox(
              width: 64,
              child: Text(
                q.claimed
                    ? tr('Diambil', 'Taken', 'Cobrado', 'Pris', 'Genommen', 'Pego')
                    : '+${App.I.game.questXp(q)} XP',
                textAlign: TextAlign.right,
                style: T.body(15, q.claimed ? pal.muted : look.accent, w: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

class Notice extends StatelessWidget {
  final String title, text;
  final String? action;
  final VoidCallback? onTap;
  final bool strong;
  const Notice({super.key, required this.title, required this.text, this.action, this.onTap, this.strong = false});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    return Rise(
      delay: Dur.beat,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: pal.field,
          border: Border.all(color: strong ? pal.bad : pal.ink, width: 1.5),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (strong) ...[Icon(Icons.warning_amber_rounded, color: pal.bad, size: 22), const SizedBox(width: 8)],
                Expanded(child: Text(title, style: T.display(23, pal.ink))),
              ],
            ),
            const SizedBox(height: 6),
            Text(text, style: T.body(16, pal.muted)),
            if (action != null) ...[const SizedBox(height: 14), InkButton(action!, outline: true, onTap: onTap)],
          ],
        ),
      ),
    );
  }
}

/// The ledger of last week, on the first look of a new week: four figures and one line from the Chronicler about
/// one real thing. Closed with one tap; not shown again that week.
class LedgerCard extends StatelessWidget {
  final Ledger l;
  const LedgerCard(this.l, {super.key});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    Widget figure(int n, String label) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Odometer(n, from: 0, style: T.display(26, pal.ink)),
          Text(label, style: T.body(13.5, pal.muted)),
        ],
      ),
    );
    final line = l.weak != null
        ? tr(
            'Penulis Kronik mencatat: bentuk ${familyName(l.weak!)} paling sering tergelincir. Minggu ini, perhatikan itu.',
            'The Chronicler notes: ${familyName(l.weak!)} slipped most often. This week, watch for it.',
            'El Cronista anota: ${familyName(l.weak!)} fue lo que más falló. Esta semana, vigílalo.',
            'Le Chroniqueur note : ${familyName(l.weak!)} a le plus souvent glissé. Cette semaine, surveille-le.',
            'Der Chronist vermerkt: ${familyName(l.weak!)} ist am häufigsten verrutscht. Achte diese Woche darauf.',
            'O Cronista anota: ${familyName(l.weak!)} foi o que mais escorregou. Nesta semana, preste atenção.',
          )
        : tr(
            'Penulis Kronik mencatat ${l.days} hari belajar dengan ketepatan ${l.accuracy}%.',
            'The Chronicler records ${l.days} days of study at ${l.accuracy}% accuracy.',
            'El Cronista registra ${l.days} días de estudio con un ${l.accuracy} % de acierto.',
            'Le Chroniqueur consigne ${l.days} jours d’étude à ${l.accuracy} % de justesse.',
            'Der Chronist verzeichnet ${l.days} Lerntage bei ${l.accuracy} % Treffsicherheit.',
            'O Cronista registra ${l.days} dias de estudo com ${l.accuracy}% de acerto.',
          );
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
        decoration: BoxDecoration(
          color: pal.field,
          border: Border.all(color: pal.gold, width: 1.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(
                'Buku besar minggu lalu',
                'Last week’s ledger',
                'El libro de la semana pasada',
                'Le registre de la semaine passée',
                'Das Buch der letzten Woche',
                'O livro da semana passada',
              ),
              style: T.label(pal.muted),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                figure(
                  l.fresh,
                  tr('kata baru', 'new words', 'palabras nuevas', 'nouveaux mots', 'neue Wörter', 'palavras novas'),
                ),
                figure(l.harvest, tr('dipanen', 'harvested', 'cosechadas', 'récoltés', 'geerntet', 'colhidas')),
                figure(
                  l.days,
                  tr('hari belajar', 'days studied', 'días de estudio', 'jours d’étude', 'Lerntage', 'dias de estudo'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(line, style: T.display(16, pal.ink, italic: true)),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  App.I.game.closeLedger();
                  App.I.changed();
                },
                child: Text(
                  tr('Tutup', 'Close', 'Cerrar', 'Fermer', 'Schließen', 'Fechar'),
                  style: T.body(15, pal.ink, w: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
