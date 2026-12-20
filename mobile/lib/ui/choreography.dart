part of 'pixel.dart';

/// A pose in body heights, with rotation measured at the wrist in radians.
/// Hips carry the weight. The weapon follows the shoulder with its own timing.
class _Beat {
  final double lean, sink, reach, lift, roll, guard;
  const _Beat(this.lean, this.sink, this.reach, this.lift, this.roll, [this.guard = 0]);
}

/// Authored anticipation and contact poses. For thrusts the first beat already
/// levels the shaft. A reversed grip takes the opposite route to the same mark.
extension _Score on CombatArt {
  (_Beat, _Beat) get beats => switch (this) {
    // Spears: patrol, interception, low sweep, brace, charge and ambush.
    CombatArt.sentinel => const (_Beat(-.045, .025, -.067, .012, 1.29, .45), _Beat(.13, .032, .12, .01, 0, .42)),
    CombatArt.guardian => const (_Beat(-.12, .07, -.09, .025, 1.31, 1), _Beat(.205, .055, .13, .035, 0, .66)),
    CombatArt.warden => const (_Beat(.06, .11, -.08, -.05, 1.74, .35), _Beat(.18, .025, .13, .065, 0, .1)),
    CombatArt.bulwark => const (_Beat(.12, .115, -.065, -.015, 1.51, 1.25), _Beat(.085, .089, .066, .008, 0, 1.1)),
    CombatArt.conqueror => const (_Beat(-.20, .09, -.025, .12, .65), _Beat(.255, .09, .115, .014, 0, .23)),
    CombatArt.nightwatch => const (_Beat(.03, .115, -.09, -.04, .93), _Beat(.16, .024, .15, .028, 0, .18)),
    // Nock at different heights, then sight along the shaft.
    CombatArt.ranger => const (_Beat(-.055, .045, .10, .095, 0), _Beat(-.01, .03, .088, .087, 0)),
    CombatArt.marksman => const (_Beat(-.025, .012, .108, .11, 0), _Beat(-.025, .012, .105, .11, 0)),
    CombatArt.pathfinder => const (_Beat(-.14, .025, .08, .156, 0), _Beat(-.09, .04, .094, .132, 0)),
    CombatArt.windrunner => const (_Beat(.10, .124, .084, .10, 0), _Beat(-.07, .01, .105, .103, 0)),
    CombatArt.truthsayer => const (_Beat(.02, .085, .095, .09, 0), _Beat(.01, .071, .081, .10, 0)),
    // Fast cuts, feints, low entries and a delayed draw cut.
    CombatArt.scout => const (_Beat(.13, .064, -.046, .03, -.38), _Beat(.185, .046, .15, .04, 0)),
    CombatArt.rogue => const (_Beat(-.15, .04, -.043, .09, -.49), _Beat(.21, .081, .135, .035, 0)),
    CombatArt.nightblade => const (_Beat(.23, .155, -.025, -.03, .32), _Beat(.15, .07, .137, -.035, 0)),
    CombatArt.trickster => const (_Beat(-.10, .085, .027, -.012, .62), _Beat(.27, .13, .123, -.02, 0)),
    CombatArt.assassin => const (_Beat(.14, .118, -.092, .018, .77), _Beat(.215, .054, .145, .005, 0)),
    CombatArt.phantom => const (_Beat(-.22, .072, -.076, .07, -.36), _Beat(.16, .04, .155, .035, 0)),
    CombatArt.peasant => const (_Beat(-.21, .065, -.065, .035, -.52), _Beat(.24, .09, .08, .01, 0)),
    CombatArt.monk => const (_Beat(.06, .1, -.076, -.048, .95), _Beat(.095, .01, .13, .01, 0)),
    CombatArt.blade => const (_Beat(-.14, .048, -.045, .105, -.51, .36), _Beat(.175, .061, .121, .02, 0)),
    CombatArt.duelist => const (_Beat(-.13, .055, -.073, -.01, 1.20), _Beat(.235, .069, .15, -.024, 0)),
    CombatArt.crusader => const (_Beat(.045, .11, -.065, .081, -.39, 1), _Beat(.17, .079, .113, .039, 0, .68)),
    CombatArt.blademaster => const (_Beat(.025, .04, -.082, .02, -.07), _Beat(.14, .024, .157, .013, 0)),
    CombatArt.spellblade => const (_Beat(-.17, .012, .022, .13, -.53), _Beat(.16, .044, .114, .01, 0)),
    CombatArt.justicar => const (_Beat(-.035, .01, -.025, .108, -.16, .21), _Beat(.105, .055, .11, .014, 0, .3)),
    CombatArt.champion => const (_Beat(-.24, .09, -.037, .142, -.64), _Beat(.25, .105, .111, .025, 0, .1)),
    CombatArt.sovereign => const (_Beat(-.08, .025, -.03, .045, -.37, .55), _Beat(.12, .04, .13, .024, 0, .5)),
    CombatArt.fogbreaker => const (_Beat(.14, .09, -.07, .033, -.56, .65), _Beat(.225, .048, .143, .011, 0, .21)),
    // Heavy heads lag behind the lift and keep travelling after impact.
    CombatArt.cleric => const (_Beat(-.09, .022, .02, .092, -.15), _Beat(.12, .043, .11, .009, 0)),
    CombatArt.paladin => const (_Beat(-.15, .07, -.04, .115, -.45, .82), _Beat(.16, .063, .125, .018, 0, .65)),
    CombatArt.warlord => const (_Beat(-.18, .088, -.015, .08, -.48, .4), _Beat(.225, .12, .12, .057, 0, .12)),
    CombatArt.templar => const (_Beat(.02, .105, -.046, .083, -.44, 1), _Beat(.215, .074, .135, .043, 0, .74)),
    CombatArt.inquisitor => const (_Beat(.04, .047, -.056, .015, .69), _Beat(.18, .053, .152, .003, 0)),
    CombatArt.ironclad => const (_Beat(-.105, .112, -.005, .08, -.38, 1), _Beat(.11, .115, .127, .014, 0, .85)),
    CombatArt.paragon => const (_Beat(-.04, .054, -.017, .112, -.24, .6), _Beat(.115, .057, .125, .019, 0, .45)),
    CombatArt.berserker => const (_Beat(-.145, .083, -.018, .063, -.31), _Beat(.225, .087, .135, .015, 0)),
    // Books stay close to the chest. Staff casters trace the spell outwards.
    CombatArt.scribe => const (_Beat(.15, .04, -.02, .042, 0), _Beat(.055, .027, .078, .055, 0)),
    CombatArt.enchanter => const (_Beat(-.11, .015, .016, .075, 0), _Beat(.15, .05, .061, .034, 0)),
    CombatArt.runekeeper => const (_Beat(-.08, .005, -.022, .078, 0), _Beat(.14, .113, .057, -.025, 0)),
    CombatArt.loremaster => const (_Beat(.18, .058, -.04, .04, 0), _Beat(-.04, .004, .052, .071, 0)),
    CombatArt.lexicon => const (_Beat(.09, .018, -.012, .069, 0), _Beat(.09, .035, .095, .016, 0)),
    CombatArt.archivist => const (_Beat(.07, .07, .035, -.02, 0), _Beat(-.02, .015, .025, .075, 0)),
    CombatArt.polymath => const (_Beat(-.14, .035, -.037, .048, 0), _Beat(.19, .045, .088, .062, 0)),
    CombatArt.mage => const (_Beat(-.12, .045, -.02, .045, -.09), _Beat(.14, .05, .079, .03, .34)),
    CombatArt.wizard => const (_Beat(.09, .055, -.025, .01, .05), _Beat(-.07, .015, .048, .085, .20)),
    CombatArt.bishop => const (_Beat(.11, .071, 0, .034, .08), _Beat(.03, .005, .044, .098, .12)),
    CombatArt.mystic => const (_Beat(-.13, .01, .028, .072, -.21), _Beat(.08, .061, .053, .035, .28)),
    CombatArt.alchemist => const (_Beat(.063, .055, -.01, .012, .18), _Beat(.072, .048, .088, .063, .31)),
    CombatArt.battlemage => const (_Beat(.04, .084, -.046, .032, -.14, .6), _Beat(.22, .078, .10, .008, .41)),
    CombatArt.archmage => const (_Beat(-.16, .01, .01, .11, -.16), _Beat(.09, .084, .051, -.03, .25)),
    CombatArt.elder => const (_Beat(.055, .03, -.027, .01, -.04), _Beat(.01, .018, .065, .065, .17)),
    CombatArt.sage => const (_Beat(.14, .056, -.02, .02, .04), _Beat(.07, .03, .043, .078, .16)),
    CombatArt.oracle => const (_Beat(-.09, .018, .035, .086, .16), _Beat(-.02, .02, .014, .025, -.06)),
    CombatArt.chronomancer => const (_Beat(.08, .042, -.038, .02, -.18), _Beat(.115, .01, .082, .06, .36)),
  };

  Offset gripExtension(bool far) {
    if (!far) return Offset.zero;
    return this == CombatArt.berserker ? const Offset(.182, -.103) : const Offset(.127, -.095);
  }

  bool get thrust => this == CombatArt.duelist || this == CombatArt.inquisitor || this == CombatArt.assassin;
  bool get reverses => this == CombatArt.monk || this == CombatArt.warden || this == CombatArt.nightblade;

  // The pause is part of the gesture. A stamp or a feint has a fast accent,
  // while a salute is sustained. Repeated invitations lead with the free arm.
  double accent(double t) {
    final local = _unit((t - pivot + .06) / (1 - pivot));
    return switch (_reply) {
      _Cue.beckon || _Cue.tease || _Cue.shrug => sin(local * pi * 4) * sin(local * pi),
      _Cue.stamp || _Cue.charge || _Cue.roar || _Cue.seal => sin(_unit(local * 3.2) * pi),
      _Cue.aim || _Cue.listen || _Cue.still => -sin(local * pi) * .35,
      _ => sin(local * pi * 2) * .6,
    };
  }
}
