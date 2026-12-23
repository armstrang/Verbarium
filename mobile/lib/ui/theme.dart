/// The look: paper and ink, one heraldic tincture per rank, two typefaces (IM Fell English for the voice of the
/// chronicle, Alegreya Sans for everything you read fast). All colours come from [Pal]; `contrast_test` measures
/// every pair that carries text.
library;

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/lang.dart';

class Pal {
  final bool dark;
  final Color bg, deep, field, elevated, line, borderStrong, ink, muted, onAccent, gold, goldInk, good, bad;
  final List<Color> tinctures;
  const Pal({
    required this.dark,
    required this.bg,
    required this.deep,
    required this.field,
    required this.elevated,
    required this.line,
    required this.borderStrong,
    required this.ink,
    required this.muted,
    required this.onAccent,
    required this.gold,
    required this.goldInk,
    required this.good,
    required this.bad,
    required this.tinctures,
  });

  /// writing paper by day
  static const day = Pal(
    dark: false,
    bg: Color(0xFFF5F2EA),
    deep: Color(0xFFEADFC6),
    field: Color(0xFFFFFBF0),
    elevated: Color(0xFFFFFDF6),
    line: Color(0xFFCCB994),
    borderStrong: Color(0xFF8A7650),
    ink: Color(0xFF1C1B19),
    muted: Color(0xFF625543),
    onAccent: Color(0xFFFFFBF0),
    gold: Color(0xFF98672E),
    goldInk: Color(0xFF7A5222),
    good: Color(0xFF2F5D3A),
    bad: Color(0xFF8E1B16),
    // tanah, vert, gules, azure, murrey, purpure, sable
    tinctures: [
      Color(0xFF6B4F3A),
      Color(0xFF2F5D3A),
      Color(0xFF8E1B16),
      Color(0xFF1F3F73),
      Color(0xFF6B2440),
      Color(0xFF5A2A6B),
      Color(0xFF1C1B19),
    ],
  );

  /// the same page by candlelight
  static const night = Pal(
    dark: true,
    bg: Color(0xFF0C201F),
    deep: Color(0xFF112B29),
    field: Color(0xFF17332F),
    elevated: Color(0xFF1D3C37),
    line: Color(0xFF486158),
    borderStrong: Color(0xFF7D9488),
    ink: Color(0xFFFFF3D8),
    muted: Color(0xFFC4C3AE),
    onAccent: Color(0xFF0C201F),
    gold: Color(0xFFF0CA80),
    goldInk: Color(0xFFF0CA80),
    good: Color(0xFF8FBF96),
    bad: Color(0xFFE39A91),
    tinctures: [
      Color(0xFFC9A27E),
      Color(0xFF8FBF96),
      Color(0xFFE39A91),
      Color(0xFF9DB9EA),
      Color(0xFFE8AAC4),
      Color(0xFFCDA6DE),
      Color(0xFFF0CA80),
    ],
  );

  Color tincture(int rank) => tinctures[rank.clamp(0, tinctures.length - 1)];
}

/// Visual appearance only. The job, progress and equipment belong to the same save.
enum Avatar {
  male,
  female;

  String sprite(String costume) => this == female ? 'f-$costume' : costume;
  String portrait(String job) => 'face-${sprite(job)}';

  String get label => switch (this) {
    male => tr('Laki-laki', 'Male', 'Masculino', 'Masculin', 'Männlich', 'Masculino'),
    female => tr('Perempuan', 'Female', 'Femenino', 'Féminin', 'Weiblich', 'Feminino'),
  };
}

/// what a widget needs to draw itself: the palette, the accent of the rank held, whether motion is calmed
class Look extends InheritedWidget {
  final Pal pal;
  final int rank;
  final bool calm;
  final Avatar avatar;
  final int stamp;
  const Look({
    super.key,
    required this.pal,
    required this.rank,
    required this.calm,
    this.avatar = Avatar.male,
    this.stamp = 0,
    required super.child,
  });

  Color get accent => pal.tincture(rank);

  static Look of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<Look>()!;

  @override
  bool updateShouldNotify(Look old) =>
      old.pal != pal || old.rank != rank || old.calm != calm || old.avatar != avatar || old.stamp != stamp;
}

/// reads the phone's theme and the app's settings, and hands a [Look] down
class LookHost extends StatelessWidget {
  final Widget child;
  final int? rank;
  const LookHost({super.key, required this.child, this.rank});

  @override
  Widget build(BuildContext context) {
    final app = App.I;
    final sys = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final dark = app.theme == 'dark' || (app.theme == 'system' && sys);
    final calm = app.calm || MediaQuery.disableAnimationsOf(context);
    return Look(
      pal: dark ? Pal.night : Pal.day,
      rank: rank ?? app.engine.rank,
      calm: calm,
      avatar: app.avatar,
      stamp: app.stamp,
      child: child,
    );
  }
}

class T {
  static const fell = 'Fell';
  static const sc = 'FellSC';
  static const sans = 'Alegreya';

  static TextStyle display(double size, Color c, {bool italic = false, double height = 1.15}) => TextStyle(
    fontFamily: fell,
    fontSize: size,
    height: height,
    color: c,
    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
  );

  static TextStyle body(double size, Color c, {FontWeight w = FontWeight.w400, double height = 1.35}) =>
      TextStyle(fontFamily: sans, fontSize: size, height: height, color: c, fontWeight: w);

  static TextStyle smallCaps(double size, Color c, {double tracking = 1.4, FontWeight w = FontWeight.w600}) =>
      TextStyle(fontFamily: sans, fontSize: size, height: 1.2, letterSpacing: tracking, color: c, fontWeight: w);

  static TextStyle numeric(double size, Color c, {bool serif = false, FontWeight w = FontWeight.w600, double height = 1.15}) =>
      TextStyle(
        fontFamily: serif ? fell : sans,
        fontSize: size,
        height: height,
        color: c,
        fontWeight: w,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle label(Color c) => TextStyle(
    fontFamily: sans,
    fontSize: 13.5,
    height: 1.2,
    letterSpacing: 1.6,
    color: c,
    fontWeight: FontWeight.w500,
  );
}

class Space {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

class Rad {
  static const double bar = 1.5;
  static const double sharp = 2.0;
  static const double folio = 4.0;
  static const double frame = 6.0;
  static const double pill = 999.0;
}

/// Every timing of the app lives here (motion_test refuses a Duration written anywhere else in lib/ui/).
/// Leaving is quicker than arriving; with calm motion, [of] makes a movement instant.
class Dur {
  // small changes
  static const letter = Duration(milliseconds: 40); // ink writing a word, letter by letter
  static const hold = Duration(milliseconds: 60); // the stillness before a blow lands
  static const blink = Duration(milliseconds: 90); // a seal fading in
  static const tap = Duration(milliseconds: 110);
  static const beat = Duration(
    milliseconds: 120,
  ); // the keyboard pushing the page, a short wait before something comes in
  static const out = Duration(milliseconds: 140);
  static const windup = Duration(milliseconds: 175); // a weapon drawn back
  static const pop = Duration(milliseconds: 220); // a seal pressed, the arms' page opening, a heavy foe drawing back
  static const enter = Duration(milliseconds: 260);
  static const spark = Duration(milliseconds: 300);
  static const page = Duration(milliseconds: 300); // a page laid on the desk
  static const write = Duration(milliseconds: 380);
  static const dust = Duration(milliseconds: 400);
  static const turn = Duration(milliseconds: 420); // a page of a book turned
  static const slow = Duration(milliseconds: 520);
  static const returnStep = Duration(milliseconds: 260);
  static const taunt = Duration(milliseconds: 1580);
  static final swing = windup + out + hold + returnStep;

  // one after another in a list
  static const step = Duration(milliseconds: 45);
  static const stepShort = Duration(milliseconds: 22);

  // larger movements
  static const shake = Duration(milliseconds: 320);
  static const flash = Duration(milliseconds: 360);
  static const fade = Duration(milliseconds: 700); // a beaten foe fading out
  static const float = Duration(milliseconds: 800); // a number rising over the arena
  static const count = Duration(milliseconds: 600); // a number counting up to its new value
  static const settle = Duration(milliseconds: 900); // a card settling
  static const travelIn = Duration(milliseconds: 950);
  static const zoom = Duration(milliseconds: 1000);
  static const draw = Duration(milliseconds: 1600); // the road drawn on the map
  static const opening = Duration(milliseconds: 1900);
  static const openingHold = Duration(milliseconds: 350);

  // ceremonies
  static const crest = Duration(milliseconds: 2500);
  static const crestHold = Duration(milliseconds: 700);
  static const crestCalm = Duration(milliseconds: 1400);
  static const ceremony = Duration(milliseconds: 5600);

  // pauses after an answer, so it can be read
  static const read = Duration(milliseconds: 1000);
  static const readQuick = Duration(milliseconds: 650);
  static const readChoice = Duration(milliseconds: 1500);
  static const readBuild = Duration(milliseconds: 2600);

  // loops that keep a picture alive
  static const idle = Duration(milliseconds: 1000);
  static const breathing = Duration(milliseconds: 6800); // two breaths and one shift of weight
  static const guard = Duration(milliseconds: 4300);
  static const bob = Duration(milliseconds: 1600); // a foe bobbing
  static const air = Duration(milliseconds: 3200); // the arena sky
  static const candle = Duration(milliseconds: 6000); // candlelight wavering on the night page
  static const sky = Duration(milliseconds: 12000); // the coronation sky
  static const life = Duration(milliseconds: 30000); // fog and life on a road
  static const clouds = Duration(milliseconds: 40000);
  static const micPulse = Duration(milliseconds: 900);

  /// a movement, or nothing when motion is calmed
  static Duration of(Duration d, bool calm) => calm ? Duration.zero : d;
}

/// shared curves: paper does not bounce; only a seal pressed down and a crown set on a shield overshoot
class Ease {
  static const enter = Curves.easeOutCubic;
  static const out = Curves.easeInCubic;
  static const ink = Cubic(0.2, 0, 0, 1); // ink running along a line
  static const seal = Curves.easeOutBack;
}

/// the titles are English in every language
const rankNames = ['Peasant', 'Squire', 'Knight', 'Baron', 'Count', 'Duke', 'King'];

/// how the app speaks to each title: plain to a farmer, with ceremony to a king
String rankGreeting(int rank) => [
  tr(
    'Ladang sudah digarap. Sekarang giliran kata.',
    'The field is tilled. Now it is the words\' turn.',
    'El campo está arado. Ahora les toca a las palabras.',
    'Le champ est labouré. Place aux mots.',
    'Das Feld ist bestellt. Jetzt sind die Wörter dran.',
    'O campo está arado. Agora é a vez das palavras.',
  ),
  tr(
    'Senjata latihanmu sudah diasah.',
    'Your practice arms are sharpened.',
    'Tus armas de práctica están afiladas.',
    'Tes armes d’entraînement sont affûtées.',
    'Deine Übungswaffen sind geschärft.',
    'Suas armas de treino estão afiadas.',
  ),
  tr(
    'Kudamu sudah dipelanai, Kesatria.',
    'Your horse is saddled, Sir Knight.',
    'Tu caballo está ensillado, Sir Knight.',
    'Ton cheval est sellé, Sir Knight.',
    'Dein Pferd ist gesattelt, Herr Ritter.',
    'Seu cavalo está selado, Sir Knight.',
  ),
  tr(
    'Aula menantimu, Tuan Baron.',
    'The hall awaits you, my lord Baron.',
    'La sala te espera, mi señor Baron.',
    'La salle t’attend, mon seigneur Baron.',
    'Der Saal erwartet Euch, Herr Baron.',
    'O salão espera por vós, senhor Barão.',
  ),
  tr(
    'Benteng perbatasan menantimu, Tuan Count.',
    'The march fort awaits you, my lord Count.',
    'La fortaleza de la marca te espera, mi señor Count.',
    'La forteresse de la marche t’attend, mon seigneur Count.',
    'Die Grenzfeste erwartet Euch, Herr Graf.',
    'O forte da marca espera por vós, senhor Conde.',
  ),
  tr(
    'Istana sudah siap, Yang Mulia.',
    'The palace is ready, Your Grace.',
    'El palacio está listo, Vuestra Gracia.',
    'Le palais est prêt, Votre Grâce.',
    'Der Palast ist bereit, Euer Gnaden.',
    'O palácio está pronto, Vossa Graça.',
  ),
  tr(
    'Takhta menunggu titahmu, Baginda.',
    'The throne awaits your word, Your Majesty.',
    'El trono espera tu palabra, Majestad.',
    'Le trône attend ta parole, Majesté.',
    'Der Thron erwartet Euer Wort, Majestät.',
    'O trono espera vossa palavra, Majestade.',
  ),
][rank.clamp(0, 6)];
