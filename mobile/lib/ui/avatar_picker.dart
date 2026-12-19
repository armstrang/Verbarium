import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/lang.dart';
import 'art.dart';
import 'theme.dart';
import 'widgets.dart';

/// The cards show the same job in both styles. Changing the artwork never
/// re-runs job selection or changes which equipment the player owns.
class AvatarPicker extends StatelessWidget {
  final String job;
  final VoidCallback? onPicked;
  const AvatarPicker({super.key, required this.job, this.onPicked});

  static String get title => tr(
    'Pilih karakter',
    'Choose a character',
    'Elige personaje',
    'Choisis ton personnage',
    'Figur wählen',
    'Escolha seu personagem',
  );

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final duration = Dur.of(Dur.pop, look.calm);

    Widget card(Avatar avatar) {
      final chosen = avatar == look.avatar;
      final label = avatar.label;
      void pick() {
        App.I.chooseAvatar(avatar);
        onPicked?.call();
      }

      return Expanded(
        child: Semantics(
          inMutuallyExclusiveGroup: true,
          checked: chosen,
          label: label,
          excludeSemantics: true,
          onTap: pick,
          child: Press(
            onTap: pick,
            child: AnimatedContainer(
              duration: duration,
              curve: Ease.enter,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Gilt.evergreen,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: chosen ? Gilt.amber : Gilt.bronze, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: chosen ? const Color(0x558b6024) : Colors.transparent,
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 1.03,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Vista(
                          'dawn',
                          night: 'dusk',
                          alignment: avatar == Avatar.male ? Alignment.centerLeft : Alignment.centerRight,
                        ),
                        AnimatedContainer(
                          duration: duration,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [chosen ? const Color(0x14052523) : const Color(0x770b2224), Gilt.pine],
                            ),
                          ),
                        ),
                        if (chosen) const Padding(padding: EdgeInsets.all(6), child: SunDial(156)),
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: AnimatedScale(
                            duration: duration,
                            curve: Ease.enter,
                            alignment: Alignment.bottomCenter,
                            scale: chosen ? .99 : .90,
                            child: Portrait(job, preview: avatar),
                          ),
                        ),
                        Positioned(
                          bottom: 8,
                          right: 8,
                          child: AnimatedContainer(
                            duration: duration,
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: chosen ? Gilt.amber : Gilt.evergreen,
                              border: Border.all(color: Gilt.paper, width: 1.5),
                              boxShadow: const [BoxShadow(color: Color(0x7907140D), blurRadius: 6)],
                            ),
                            child: chosen ? const Icon(Icons.check_rounded, color: Gilt.evergreen, size: 18) : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedContainer(
                    duration: duration,
                    constraints: const BoxConstraints(minHeight: 38),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: chosen ? const [Gilt.light, Gilt.amber] : const [Gilt.evergreen, Gilt.pine],
                      ),
                      border: Border(top: BorderSide(color: chosen ? Gilt.amber : Gilt.rule)),
                    ),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: T.body(17, chosen ? Gilt.pine : Gilt.paper, w: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [card(Avatar.male), const SizedBox(width: 12), card(Avatar.female)],
    );
  }
}

class ChangeAvatar extends StatelessWidget {
  final bool compact;
  const ChangeAvatar({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    final label = tr(
      'Ubah karakter',
      'Change character',
      'Cambiar personaje',
      'Changer de personnage',
      'Figur ändern',
      'Trocar personagem',
    );
    return Press(
      label: compact ? label : null,
      onTap: () => showModalBottomSheet<void>(
        context: context,
        backgroundColor: look.pal.bg,
        showDragHandle: true,
        isScrollControlled: true,
        useSafeArea: true,
        sheetAnimationStyle: look.calm
            ? AnimationStyle.noAnimation
            : const AnimationStyle(duration: Dur.enter, reverseDuration: Dur.out),
        builder: (sheet) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(AvatarPicker.title, style: T.display(26, look.pal.ink)),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: AvatarPicker(
                    job: App.I.game.job.id,
                    onPicked: () {
                      if (ModalRoute.isCurrentOf(sheet) == true) Navigator.of(sheet).pop();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      child: compact
          ? SizedBox.square(
              dimension: 48,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PortraitCoin(App.I.game.job.id, size: 39),
                  const Positioned(
                    right: 0,
                    bottom: 1,
                    child: CircleAvatar(
                      radius: 9,
                      backgroundColor: Gilt.amber,
                      child: Icon(Icons.edit_rounded, size: 13, color: Gilt.evergreen),
                    ),
                  ),
                ],
              ),
            )
          : Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Gilt.pine,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Gilt.amber),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.swap_horiz_rounded, size: 21, color: Gilt.light),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(label, style: T.body(15, Gilt.paper, w: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
