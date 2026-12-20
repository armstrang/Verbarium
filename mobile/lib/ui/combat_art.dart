part of 'pixel.dart';

/// Two beats of body language from the job's story. Values are lean, dip,
/// head tilt, wrist lift, weapon turn and block, in body units and radians.
enum _Cue {
  bow(.28, .07, .22, -.02, .19, 0),
  ready(-.06, .04, -.08, .08, .28, .36),
  salute(-.07, -.025, .12, .18, -.16, .15),
  point(.12, 0, -.08, .05, 1.04, 0),
  search(.21, -.02, -.27, .055, -.10, .05),
  beckon(-.17, -.03, -.24, .14, .64, 0),
  read(.10, .02, .44, .11, -.17, 0),
  seal(.19, .06, .18, .02, .52, 0),
  tease(-.21, -.01, -.29, .045, .32, 0),
  guard(-.08, .08, .14, .045, .14, 1),
  vow(.03, 0, .27, .12, -.21, .58),
  listen(-.09, 0, .24, .03, .09, .10),
  aim(.085, .03, -.16, .105, .025, 0),
  shrug(-.08, -.06, -.13, .09, .92, .38),
  study(.17, .04, .36, .13, .12, .08),
  spark(-.14, -.08, -.12, .21, -.04, 0),
  bless(.085, -.035, .15, .15, .48, .15),
  acknowledge(.06, .035, .32, .01, .02, .05),
  still(-.025, -.03, -.06, .025, 0, 0),
  hide(.13, .155, .22, -.025, .92, .13),
  feint(.26, .105, -.15, .075, .73, 0),
  raise(-.14, -.045, -.24, .19, -.12, 0),
  stamp(.04, .105, .08, -.06, .05, .62),
  command(.19, -.01, -.19, .135, .88, 0),
  recoil(-.23, .075, -.31, .025, .31, .39),
  charge(.21, .07, -.19, .005, .63, .45),
  roar(-.22, -.07, -.38, .17, .14, .83);

  final double lean, dip, nod, lift, turn, block;
  const _Cue(this.lean, this.dip, this.nod, this.lift, this.turn, this.block);
}

/// The personality is shared by both portraits. The grip belongs to the
/// actual painting. Timing varies within the same fixed answer window.
enum CombatArt {
  peasant(_Cue.bow, _Cue.ready, .34, .16, .55, .04, Color(0xfff7c46e)),
  blade(_Cue.salute, _Cue.point, .54, .08, .24, .05, Color(0xffffd582)),
  scout(_Cue.search, _Cue.beckon, .23, .31, -.23, .09, Color(0xff8affc0)),
  scribe(_Cue.read, _Cue.seal, .56, .22, -.12, .01, Color(0xffd5b4ff)),
  sentinel(_Cue.ready, _Cue.salute, .46, .26, .02, 0, Color(0xffa3deff)),
  duelist(_Cue.bow, _Cue.tease, .30, .04, -.19, .03, Color(0xffdeedff)),
  crusader(_Cue.guard, _Cue.vow, .57, .29, .40, .02, Color(0xfffff2b2)),
  ranger(_Cue.listen, _Cue.aim, .47, .18, .06, 0, Color(0xff94ffc2)),
  rogue(_Cue.tease, _Cue.shrug, .35, .09, .31, .02, Color(0xff99c9ff)),
  mage(_Cue.study, _Cue.spark, .32, .11, .28, .08, Color(0xff9cbbff)),
  cleric(_Cue.bow, _Cue.bless, .63, .23, .04, .01, Color(0xffffe7ba)),
  guardian(_Cue.guard, _Cue.acknowledge, .42, .38, .09, 0, Color(0xff97cfff)),
  monk(_Cue.still, _Cue.bow, .62, .35, -.38, 0, Color(0xff95ffdb)),
  blademaster(_Cue.still, _Cue.salute, .68, .48, .12, .01, Color(0xffe9fcff)),
  paladin(_Cue.bless, _Cue.guard, .36, .30, .30, .04, Color(0xffffe097)),
  spellblade(_Cue.spark, _Cue.point, .48, .20, -.03, .08, Color(0xffb498ff)),
  marksman(_Cue.aim, _Cue.still, .27, .30, 0, 0, Color(0xffc6fffe)),
  nightblade(_Cue.listen, _Cue.hide, .59, .42, -.34, .01, Color(0xff9ba5ff)),
  trickster(_Cue.tease, _Cue.feint, .20, .02, -.48, .14, Color(0xffffb07d)),
  wizard(_Cue.read, _Cue.raise, .67, .36, -.28, .03, Color(0xffa380ff)),
  bishop(_Cue.vow, _Cue.bless, .58, .27, -.07, .05, Color(0xfffff8b8)),
  enchanter(_Cue.study, _Cue.seal, .53, .04, .14, .06, Color(0xfff7a4ff)),
  warden(_Cue.search, _Cue.guard, .51, .07, .22, .03, Color(0xff99ff8c)),
  mystic(_Cue.listen, _Cue.spark, .69, .44, .34, .08, Color(0xff74faea)),
  runekeeper(_Cue.seal, _Cue.stamp, .61, .48, -.05, 0, Color(0xff9cd8ff)),
  justicar(_Cue.acknowledge, _Cue.point, .60, .35, .05, 0, Color(0xfffff0b4)),
  warlord(_Cue.raise, _Cue.command, .39, .14, .48, .07, Color(0xffffa180)),
  pathfinder(_Cue.search, _Cue.aim, .33, .08, .19, .04, Color(0xffa5ff94)),
  assassin(_Cue.hide, _Cue.still, .73, .46, -.01, .02, Color(0xff9ad1e1)),
  loremaster(_Cue.read, _Cue.acknowledge, .64, .31, -.21, .04, Color(0xffffd9a1)),
  alchemist(_Cue.study, _Cue.recoil, .38, .15, .39, .03, Color(0xffffa257)),
  bulwark(_Cue.still, _Cue.guard, .39, .43, 0, 0, Color(0xffc1dfff)),
  templar(_Cue.vow, _Cue.charge, .41, .11, .36, .10, Color(0xfffff5ca)),
  champion(_Cue.raise, _Cue.beckon, .29, .16, .52, .12, Color(0xffffcb63)),
  inquisitor(_Cue.search, _Cue.point, .57, .41, .11, .02, Color(0xffffc983)),
  windrunner(_Cue.feint, _Cue.aim, .22, .03, .12, .10, Color(0xff8cfff9)),
  phantom(_Cue.feint, _Cue.hide, .56, .22, .24, .06, Color(0xffc3baff)),
  battlemage(_Cue.guard, _Cue.spark, .28, .05, .03, .04, Color(0xff67daff)),
  archmage(_Cue.raise, _Cue.still, .69, .43, -.38, .02, Color(0xffa399ff)),
  ironclad(_Cue.stamp, _Cue.guard, .44, .49, .18, 0, Color(0xffb6cbe5)),
  elder(_Cue.acknowledge, _Cue.bless, .64, .34, -.17, .01, Color(0xffffdf9f)),
  sovereign(_Cue.salute, _Cue.command, .58, .31, .34, 0, Color(0xfffff3a2)),
  conqueror(_Cue.raise, _Cue.charge, .37, .12, -.14, .09, Color(0xffff8251)),
  sage(_Cue.read, _Cue.bless, .55, .21, -.24, .02, Color(0xff9be5ff)),
  paragon(_Cue.acknowledge, _Cue.vow, .50, .24, .23, 0, Color(0xffffeec3)),
  nightwatch(_Cue.search, _Cue.listen, .66, .33, -.08, .01, Color(0xff91b9ff)),
  berserker(_Cue.stamp, _Cue.roar, .24, .04, .69, .15, Color(0xffff6134)),
  lexicon(_Cue.read, _Cue.vow, .52, .19, .01, .02, Color(0xffe9b9ff)),
  oracle(_Cue.still, _Cue.search, .71, .46, .25, .05, Color(0xff91e2ff)),
  archivist(_Cue.seal, _Cue.read, .47, .28, .11, .01, Color(0xffa8dffe)),
  chronomancer(_Cue.feint, _Cue.spark, .19, .02, -.03, .11, Color(0xff80faff)),
  fogbreaker(_Cue.ready, _Cue.charge, .49, .12, .19, .06, Color(0xffb0ebff)),
  truthsayer(_Cue.bow, _Cue.aim, .55, .25, -.08, 0, Color(0xfffff3a9)),
  polymath(_Cue.salute, _Cue.seal, .46, .13, -.32, .07, Color(0xff7df5cf));

  final _Cue _opening, _reply;
  final double pivot, delay, pitch, hop;
  final Color tint;
  const CombatArt(this._opening, this._reply, this.pivot, this.delay, this.pitch, this.hop, this.tint);

  static final _jobs = {for (final art in values) art.name: art};
  static CombatArt of(String id) => _jobs[id] ?? peasant;
  bool get leaps => hop >= .08;
  bool get planted => this == bulwark || this == ironclad;
  bool get feints => this == trickster || this == phantom || this == rogue;
  double get arc => switch (this) {
    marksman => 0,
    pathfinder => .21,
    windrunner => .12,
    truthsayer => .035,
    _ => .07,
  };

  (double, double) challenge(double t) {
    final change = _smooth((t - pivot + .11) / .22);
    return (_smooth(t / .18) * (1 - change), change * (1 - _smooth((t - .78) / .22)));
  }
}
