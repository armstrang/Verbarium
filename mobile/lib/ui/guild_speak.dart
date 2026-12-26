/// Panggung Tutur (Speaking wing): offline TTS modeling + Hybrid On-Device STT + Shadowing fallback.
/// Automatically tracks active kingdom voice (`App.I.voice`), banner, rank locks, and FSRS-6 scheduling.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../app/app.dart';
import '../app/lang.dart';
import '../app/native.dart';
import '../data/guild.dart';
import '../engine/fsrs.dart';
import '../engine/guild_engine.dart';
import '../engine/speak_match.dart';
import 'guild.dart' show GuildCoverStat, GuildWingCover;
import 'icons.dart';
import 'surfaces.dart';
import 'theme.dart';
import 'widgets.dart';

class GuildSpeakPage extends StatefulWidget {
  final GuildBook? book;
  final String? initialUnitId;
  const GuildSpeakPage({super.key, this.book, this.initialUnitId});

  @override
  State<GuildSpeakPage> createState() => _GuildSpeakPageState();
}

class _GuildSpeakPageState extends State<GuildSpeakPage> with WidgetsBindingObserver {
  GuildBook? _book;
  int _tier = 0;
  SpeakUnit? _active;
  String _capability = 'shadow_only';
  bool _listening = false;
  bool _recording = false;
  bool _hasRecording = false;
  bool _nolang = false;
  double _rms = 0;
  String _partial = '';
  SpeakMatchResult? _result;
  int _lastXp = 0;
  String _statusNote = '';
  String _sttNotice = '';
  bool _drillDone = false;
  bool _micPermissionExplained = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tier = App.I.engine.rank;
    _init();
  }

  Future<void> _init() async {
    final app = App.I;
    final b = widget.book ?? await GuildLoader.load(app.realm);
    final cap = await Native.sttCapability(app.voice);
    Native.setSttListener(_onSttEvent);
    if (!mounted) return;
    setState(() {
      _book = b;
      _capability = cap;
      if (widget.initialUnitId != null) {
        for (final u in b.speak) {
          if (u.id == widget.initialUnitId) {
            _tier = u.tier;
            _active = u;
            break;
          }
        }
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused || state == AppLifecycleState.inactive) && (_listening || _recording)) {
      if (mounted) {
        setState(() {
          _listening = false;
          _recording = false;
          _rms = 0;
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Native.setSttListener(null);
    Native.speakStop();
    Native.sttStop();
    Native.recStop();
    Native.recClear();
    super.dispose();
  }

  void _exitDesk() {
    Native.speakStop();
    Native.sttStop();
    Native.recStop();
    Native.recClear();
    setState(() {
      _active = null;
      _listening = false;
      _recording = false;
      _rms = 0;
      _partial = '';
      _sttNotice = '';
      _drillDone = false;
    });
  }

  void _onSttEvent(Map<String, dynamic> ev) {
    if (!mounted) return;
    final type = '${ev['type'] ?? ''}';
    switch (type) {
      case 'rms':
        setState(() => _rms = ((ev['rms'] as num?)?.toDouble() ?? 0).clamp(0, 1));
      case 'partial':
        setState(() => _partial = '${ev['text'] ?? ''}');
      case 'final':
        final rawCands = ev['candidates'];
        final cands = <String>[
          if (rawCands is List)
            for (final c in rawCands) '$c',
          if ('${ev['text'] ?? ''}'.isNotEmpty) '${ev['text']}',
        ];
        _listening = false;
        _rms = 0;
        if (_active != null) {
          final res = SpeakMatch.evaluate(cands, _active!.say, accept: _active!.accept);
          _recordScore(res);
          setState(() {
            _result = res;
            _sttNotice = '';
          });
        }
      case 'error':
        final code = (ev['code'] as num?)?.toInt() ?? -1;
        setState(() {
          _listening = false;
          _rms = 0;
          if (code == 6 || code == 7) {
            _sttNotice = tr(
              'Suara tidak terdengar jelas — ketuk mikrofon untuk mencoba lagi.',
              'Did not catch that clearly — tap the microphone to try again.',
              'No se escuchó con claridad — toca el micrófono para reintentar.',
              'Voix peu audible — appuie sur le micro pour réessayer.',
              'Nicht klar verstanden — tippe zum Wiederholen auf das Mikrofon.',
              'Não ficou claro — toque no microfone para tentar novamente.',
            );
          } else {
            _capability = 'shadow_only';
            _sttNotice = '';
            _statusNote = tr(
              'Pengenalan suara luring tidak merespons di perangkat ini — beralih otomatis ke mode Shadowing (rekam & putar ulang).',
              'On-device speech recognition is unavailable for this voice right now — switched cleanly to Shadowing mode.',
              'El reconocimiento sin conexión no respondió; cambiamos al modo Shadowing (grabar y comparar).',
              'La reconnaissance hors ligne est indisponible ; passage automatique en mode Shadowing.',
              'Offline-Spracherkennung nicht verfügbar – Wechsel in den Shadowing-Modus.',
              'Reconhecimento off-line indisponível agora — alternado para o modo Shadowing.',
            );
          }
        });
    }
  }

  void _recordScore(SpeakMatchResult res, {GuildWing wing = GuildWing.speak}) {
    final u = _active;
    final book = _book;
    if (u == null || book == null) return;
    final app = App.I;
    if (u.id.startsWith('_drill_')) {
      _drillDone = true;
      _lastXp = 0;
      app.sfx(res.fsrsGrade == Fsrs.again ? 'wrong' : 'seal');
      app.haptic(res.fsrsGrade == Fsrs.again ? Buzz.light : Buzz.medium);
      return;
    }
    final eng = GuildEngine(app.store, book, clock: app.engine.now);
    final rating = eng.rate(u.id, wing, u.tier, res.fsrsGrade, xpOverride: res.xp);
    _lastXp = rating.xp;
    app.game.recordGuild('speak', score: res.ratio * 100, xp: rating.xp, speed: res.ratio >= 0.85 ? 90 : 65);
    app.sfx(res.fsrsGrade == Fsrs.again ? 'wrong' : 'seal');
    app.haptic(res.fsrsGrade == Fsrs.again ? Buzz.light : Buzz.medium);
    app.changed();
  }

  SpeakUnit? _nextUnitAfter(SpeakUnit current, GuildBook book, App app) {
    if (current.id.startsWith('_drill_')) return null;
    final list = book.speakFor(current.tier, banner: app.banner);
    final i = list.indexWhere((x) => x.id == current.id);
    if (i >= 0 && i + 1 < list.length) return list[i + 1];
    return null;
  }

  void _startQuickDeckDrill(App app) {
    final seed = app.engine.now() ~/ 1000;
    final words = GuildDrillGenerator.pickDictationWords(app.deck, max(1, app.engine.rank + 1), 1, seed);
    if (words.isEmpty) return;
    final w = words.first;
    final ans = w.answer(app.british);
    final full = w.sentence.replaceFirst('___', ans);
    final unit = SpeakUnit(
      id: '_drill_speak_${w.id}_$seed',
      tier: min(GuildEngine.maxRank, app.engine.rank),
      mode: 'read_aloud',
      banner: 'both',
      titles: {
        'id': 'Latihan Cepat: $ans',
        'en': 'Quick Drill: $ans',
        'es': 'Práctica rápida: $ans',
        'fr': 'Exercice rapide : $ans',
        'de': 'Kurzübung: $ans',
        'pt': 'Treino rápido: $ans',
      },
      prompts: {
        'id': 'Ucapkan kalimat dari dek ini dengan lantang (${w.gloss}).',
        'en': 'Read this sentence from your deck aloud (${w.gloss}).',
        'es': 'Lee en voz alta esta frase de tu mazo (${w.gloss}).',
        'fr': 'Lis à voix haute cette phrase de ton jeu (${w.gloss}).',
        'de': 'Lies diesen Satz aus deinem Stapel laut vor (${w.gloss}).',
        'pt': 'Leia em voz alta esta frase do seu baralho (${w.gloss}).',
      },
      say: full,
      accept: const [],
      tips: const {},
    );
    setState(() {
      _active = unit;
      _result = null;
      _lastXp = 0;
      _drillDone = false;
      _partial = '';
      _statusNote = '';
      _sttNotice = '';
      _hasRecording = false;
      _nolang = false;
    });
  }

  Future<void> _sayTarget(double rate) async {
    final u = _active;
    if (u == null) return;
    final res = await App.I.speak(u.say, force: true, rate: rate);
    if (!mounted) return;
    if (res == 'nolang') setState(() => _nolang = true);
  }

  Future<bool> _ensureMicConsent() async {
    if (_micPermissionExplained) return true;
    final ok = await confirm(
      context,
      title: tr(
        'Izin Mikrofon Luring',
        'Offline Microphone Access',
        'Acceso sin red al micrófono',
        'Accès micro hors ligne',
        'Offline-Mikrofonzugriff',
        'Acesso off-line ao microfone',
      ),
      text: tr(
        'Suara hanya didengarkan di perangkat ini untuk mencocokkan pelafalan atau diputar ulang di mode Shadowing. Tidak ada audio yang dikirim ke mana pun.',
        'Audio stays strictly on this phone for pronunciation matching or temporary Shadowing playback. Nothing is ever uploaded.',
        'Tu voz permanece solo en este teléfono para comparar pronunciación o repasar. Nada se envía a la red.',
        'Ta voix reste uniquement sur ce téléphone pour l’écoute ou le Shadowing temporaire. Aucun envoi réseau.',
        'Deine Stimme bleibt ausschließlich lokal auf diesem Gerät und wird niemals übertragen.',
        'Sua voz fica apenas neste aparelho para comparação ou Shadowing temporário. Nada é enviado.',
      ),
      yes: tr('Lanjutkan', 'Continue', 'Continuar', 'Continuer', 'Weiter', 'Continuar'),
    );
    _micPermissionExplained = ok;
    return ok;
  }

  Future<void> _toggleMic() async {
    final u = _active;
    if (u == null) return;
    if (_listening) {
      await Native.sttStop();
      setState(() {
        _listening = false;
        _rms = 0;
      });
      return;
    }
    if (!await _ensureMicConsent()) return;
    setState(() {
      _result = null;
      _drillDone = false;
      _partial = '';
      _statusNote = '';
      _sttNotice = '';
      _listening = true;
    });
    final r = await Native.sttStart(App.I.voice);
    if (!mounted) return;
    if (r != 'ok') {
      setState(() {
        _listening = false;
        _capability = 'shadow_only';
        _statusNote = r == 'denied'
            ? tr(
                'Izin mikrofon ditolak. Kamu masih bisa memakai contoh suara atau memberi izin lewat setelan aplikasi.',
                'Microphone permission denied. You can still listen to samples or enable mic access later.',
                'Permiso de micrófono denegado.',
                'Permission micro refusée.',
                'Mikrofonberechtigung verweigert.',
                'Permissão de microfone negada.',
              )
            : tr(
                'Mesin STT luring tidak tersedia; silakan rekam & bandingkan sendiri lewat Shadowing di bawah.',
                'Offline recognizer unavailable; use Shadowing below to record and compare alongside the model voice.',
                'Reconocedor sin conexión no disponible; usa Shadowing abajo.',
                'Reconnaissance indisponible ; utilise le mode Shadowing ci-dessous.',
                'Spracherkennung nicht verfügbar; nutze Shadowing unten.',
                'Reconhecimento indisponível; use o Shadowing abaixo.',
              );
      });
    }
  }

  Future<void> _toggleRecordShadow() async {
    if (_recording) {
      final ok = await Native.recStop();
      setState(() {
        _recording = false;
        if (ok) _hasRecording = true;
      });
      return;
    }
    if (!await _ensureMicConsent()) return;
    setState(() {
      _sttNotice = '';
      _statusNote = '';
    });
    final ok = await Native.recStart();
    if (!mounted) return;
    setState(() {
      _recording = ok;
      if (!ok) {
        _statusNote = tr(
          'Perekam tidak tersedia di perangkat ini; dengarkan contoh dan nilai dirimu secara jujur.',
          'Recorder unavailable here; listen to the model and self-assess honestly.',
          'Grabadora no disponible aquí.',
          'Enregistreur indisponible ici.',
          'Aufnahme nicht verfügbar.',
          'Gravador indisponível aqui.',
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: App.I,
      builder: (context, _) {
        final app = App.I;
        final look = Look.of(context);
        final pal = look.pal;
        final book = _book;

        return PopScope(
          canPop: _active == null,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _active != null) _exitDesk();
          },
          child: Leaf(
            cover: book != null && _active == null,
            padding: (book != null && _active == null)
                ? EdgeInsets.zero
                : const EdgeInsets.fromLTRB(24, 16, 24, 16),
            child: book == null
                ? Center(
                    child: Text(
                      tr('Memuat…', 'Loading…', 'Cargando…', 'Chargement…', 'Laden…', 'Carregando…'),
                      style: T.body(16, pal.muted),
                    ),
                  )
                : (_active == null ? _buildList(context, app, look, book) : _buildDesk(context, app, look, book, _active!)),
          ),
        );
      },
    );
  }

  Widget _buildList(BuildContext context, App app, Look look, GuildBook book) {
    final pal = look.pal;
    final eng = GuildEngine(app.store, book, clock: app.engine.now);
    final maxOpen = min(app.engine.rank + 1, GuildEngine.maxRank);
    if (_tier > maxOpen) _tier = maxOpen;
    final units = book.speakFor(_tier, banner: app.banner);
    final tierDue = units.where((u) => eng.isDue(u.id)).length;
    final tierSolid = units.where((u) => eng.solid(u.id)).length;
    final nextUnit = units.isEmpty
        ? null
        : units.firstWhere(
            (u) => eng.isDue(u.id),
            orElse: () => units.firstWhere((u) => !eng.solid(u.id), orElse: () => units.first),
          );

    void openSpeakUnit(SpeakUnit u) {
      setState(() {
        _active = u;
        _result = null;
        _lastXp = 0;
        _drillDone = false;
        _partial = '';
        _statusNote = '';
        _sttNotice = '';
        _hasRecording = false;
        _nolang = false;
      });
    }

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        GuildWingCover(
          scene: 'study',
          art: 'guild-speak',
          title: tr('Panggung Tutur', 'Speaking Stage', 'Escenario oral', 'Scène d’expression', 'Sprechbühne', 'Palco de Fala'),
          subtitle: '${app.kingdom.name} · ${app.voice}',
          stats: [
            GuildCoverStat(
              'books',
              '$tierDue',
              tr('menunggu', 'due', 'pendientes', 'à revoir', 'fällig', 'pendentes'),
            ),
            GuildCoverStat(
              'aegis',
              '$tierSolid/${units.length}',
              tr('kukuh', 'solid', 'firmes', 'ancrés', 'gefestigt', 'firmes'),
            ),
            GuildCoverStat(
              'crown',
              rankNames[_tier],
              tr('tingkat', 'tier', 'nivel', 'rang', 'Stufe', 'nível'),
            ),
          ],
          onBack: () => Navigator.of(context).pop(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (nextUnit != null) ...[
                InkButton(
                  tr(
                    'Mulai / Lanjut Unit →',
                    'Start / Continue Unit →',
                    'Iniciar / Seguir unidad →',
                    'Commencer / Continuer →',
                    'Einheit starten / fortsetzen →',
                    'Iniciar / Continuar unidade →',
                  ),
                  onTap: () => openSpeakUnit(nextUnit),
                ),
                const SizedBox(height: 16),
              ],
              Row(
                children: [
                  Expanded(
                    child: ChapterLabel(
                      tr('Daftar unit', 'Unit list', 'Lista de unidades', 'Liste des unités', 'Einheiten', 'Lista de unidades'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  TierPickerPill(
                    tier: _tier,
                    maxUnlocked: maxOpen,
                    prefix: tr('Tingkat', 'Tier', 'Nivel', 'Rang', 'Stufe', 'Nível'),
                    onChanged: (t) => setState(() => _tier = t),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final u in units)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FolioCard(
                    strong: eng.isDue(u.id),
                    accentEdge: eng.solid(u.id) ? pal.good : (eng.isDue(u.id) ? look.accent : null),
                    onTap: () => openSpeakUnit(u),
                    child: Row(
                      children: [
                        CodexIcon(Glyph.speaking, size: 22, color: look.accent),
                        const SizedBox(width: Space.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                u.mode == 'read_aloud' ? 'READ ALOUD' : 'RESPOND',
                                style: T.smallCaps(12, eng.isDue(u.id) ? look.accent : pal.muted),
                              ),
                              const SizedBox(height: 2),
                              Text(u.title, style: T.body(16, pal.ink, w: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(u.say, style: T.body(14, pal.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        if (eng.solid(u.id)) CodexIcon(Glyph.waxCheck, size: 18, color: pal.good),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDesk(BuildContext context, App app, Look look, GuildBook book, SpeakUnit u) {
    final pal = look.pal;
    final useShadow = _capability == 'shadow_only';
    final isDrill = u.id.startsWith('_drill_');
    final nextUnit = _nextUnitAfter(u, book, app);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HeaderBar(
            title: u.title,
            subtitle: '${app.kingdom.name} · ${rankNames[u.tier]}',
            onBack: _exitDesk,
          ),
          const SizedBox(height: Space.md),
          if (_nolang) ...[
            VellumBanner(
              tint: pal.goldInk,
              child: Text(
                tr(
                  'Paket suara ${app.voice} belum terpasang luring di setelan Text-to-Speech Android ponselmu.',
                  'The offline ${app.voice} voice is not installed yet in Android Text-to-Speech settings.',
                  'La voz sin conexión ${app.voice} no está instalada en los ajustes de voz.',
                  'La voix hors ligne ${app.voice} n’est pas encore installée dans les réglages Android.',
                  'Die Offline-Stimme ${app.voice} fehlt noch in den Android-Spracheinstellungen.',
                  'A voz off-line ${app.voice} ainda não está instalada nas configurações do Android.',
                ),
                style: T.body(14, pal.ink),
              ),
            ),
            const SizedBox(height: Space.sm),
          ],
          FolioCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  u.mode == 'read_aloud'
                      ? tr('BACA KERAS', 'READ ALOUD', 'LECTURA EN VOZ ALTA', 'LECTURE ORALE', 'LAUT LESEN', 'LEITURA EM VOZ ALTA')
                      : tr('TANGGAPI LISAN', 'SPOKEN RESPONSE', 'RESPUESTA ORAL', 'RÉPONSE ORALE', 'MÜNDLICHE ANTWORT', 'RESPOSTA ORAL'),
                  style: T.smallCaps(13, pal.muted),
                ),
                const SizedBox(height: Space.xs),
                Text(u.prompt, style: T.body(15.5, pal.muted)),
                const CodexDivider(vertical: Space.sm),
                Text(u.say, style: T.display(24, pal.ink, height: 1.35)),
                const SizedBox(height: Space.sm),
                Row(
                  children: [
                    Expanded(
                      child: InkButton(
                        tr('Dengar (0.75×)', 'Slow (0.75×)', 'Lento (0.75×)', 'Lent (0.75×)', 'Langsam (0.75×)', 'Lento (0.75×)'),
                        outline: true,
                        onTap: () => _sayTarget(0.75),
                      ),
                    ),
                    const SizedBox(width: Space.xs),
                    Expanded(
                      child: InkButton(
                        tr('Dengar (1.0×)', 'Listen (1.0×)', 'Escuchar (1.0×)', 'Écouter (1.0×)', 'Anhören (1.0×)', 'Ouvir (1.0×)'),
                        outline: true,
                        onTap: () => _sayTarget(1.0),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_listening || _recording) ...[
            const SizedBox(height: Space.sm),
            _AcousticMeter(
              rms: _rms,
              active: _listening || _recording,
              calm: look.calm,
              color: look.accent,
            ),
          ],
          const SizedBox(height: Space.md),
          if (!useShadow) ...[
            InkButton(
              _listening
                  ? tr('Hentikan Mikrofon', 'Stop Listening', 'Detener', 'Arrêter', 'Stoppen', 'Parar')
                  : tr('Mulai Berbicara (STT Luring)', 'Speak Now (Offline)', 'Hablar ahora', 'Parler maintenant', 'Jetzt sprechen', 'Falar agora'),
              onTap: _toggleMic,
            ),
            if (_listening && _partial.isNotEmpty) ...[
              const SizedBox(height: Space.xs),
              Text(_partial, style: T.body(14.5, pal.muted)),
            ],
            if (_sttNotice.isNotEmpty) ...[
              const SizedBox(height: Space.sm),
              VellumBanner(tint: pal.gold, child: Text(_sttNotice, style: T.body(14, pal.ink))),
            ],
            const SizedBox(height: Space.xs),
            GhostButton(
              tr('Gunakan mode Shadowing manual', 'Use manual Shadowing instead', 'Usar Shadowing manual', 'Utiliser le mode Shadowing', 'Shadowing nutzen', 'Usar modo Shadowing'),
              onTap: () {
                Native.sttStop();
                setState(() {
                  _listening = false;
                  _rms = 0;
                  _partial = '';
                  _capability = 'shadow_only';
                });
              },
            ),
          ] else ...[
            FolioCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    tr('MODE SHADOWING LURING', 'OFFLINE SHADOWING', 'MODO SHADOWING', 'MODE SHADOWING', 'SHADOWING-MODUS', 'MODO SHADOWING'),
                    style: T.smallCaps(13, pal.goldInk),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    tr(
                      'Rekam suaramu di perangkat, putar ulang berdampingan dengan contoh, lalu nilai pelafalanmu secara jujur.',
                      'Record locally, play back alongside the sample voice, and grade your pronunciation honestly.',
                      'Graba localmente, compara con el modelo y evalúate con honestidad.',
                      'Enregistre localement, compare avec le modèle puis évalue-toi honnêtement.',
                      'Lokal aufnehmen, mit dem Beispiel vergleichen und ehrlich bewerten.',
                      'Grave no aparelho, compare com o modelo e avalie com sinceridade.',
                    ),
                    style: T.body(14.5, pal.muted),
                  ),
                  const SizedBox(height: Space.sm),
                  Row(
                    children: [
                      Expanded(
                        child: InkButton(
                          _recording
                              ? tr('Berhenti Rekam', 'Stop Rec', 'Parar', 'Arrêter', 'Stopp', 'Parar')
                              : tr('Rekam Suara', 'Record Voice', 'Grabar voz', 'Enregistrer', 'Aufnehmen', 'Gravar voz'),
                          onTap: _toggleRecordShadow,
                        ),
                      ),
                      if (_hasRecording) ...[
                        const SizedBox(width: Space.xs),
                        Expanded(
                          child: InkButton(
                            tr('Putar Rekaman', 'Play Back', 'Reproducir', 'Réécouter', 'Abspielen', 'Reproduzir'),
                            outline: true,
                            onTap: () => Native.recPlay(),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: Space.sm),
                  Row(
                    children: [
                      Expanded(
                        child: InkButton(
                          tr('Belum pas', 'Retry', 'Repetir', 'À revoir', 'Nochmal', 'Refazer'),
                          outline: true,
                          onTap: () {
                            final r = SpeakMatch.fromShadowSelfGrade(Fsrs.again, u.say);
                            _recordScore(r);
                            setState(() => _result = r);
                          },
                        ),
                      ),
                      const SizedBox(width: Space.xs),
                      Expanded(
                        child: InkButton(
                          tr('Terbata', 'Hard', 'Justo', 'Hésitant', 'Mühsam', 'Com esforço'),
                          outline: true,
                          onTap: () {
                            final r = SpeakMatch.fromShadowSelfGrade(Fsrs.hard, u.say);
                            _recordScore(r);
                            setState(() => _result = r);
                          },
                        ),
                      ),
                      const SizedBox(width: Space.xs),
                      Expanded(
                        child: InkButton(
                          tr('Lancar', 'Fluent', 'Fluido', 'Fluide', 'Flüssig', 'Fluente'),
                          onTap: () {
                            final r = SpeakMatch.fromShadowSelfGrade(Fsrs.good, u.say);
                            _recordScore(r);
                            setState(() => _result = r);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (_statusNote.isNotEmpty) ...[
            const SizedBox(height: Space.sm),
            VellumBanner(tint: pal.muted, child: Text(_statusNote, style: T.body(14, pal.ink))),
          ],
          if (u.tip.isNotEmpty) ...[
            const SizedBox(height: Space.md),
            VellumBanner(
              tint: pal.gold,
              child: Row(
                children: [
                  CodexIcon(Glyph.lantern, size: 18, color: pal.goldInk),
                  const SizedBox(width: Space.xs),
                  Expanded(child: Text(u.tip, style: T.body(14, pal.ink))),
                ],
              ),
            ),
          ],
          if (_result != null) ...[
            const SizedBox(height: Space.md),
            FolioCard(
              strong: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CodexIcon(
                        _result!.fsrsGrade == Fsrs.again ? Glyph.crossMark : Glyph.waxCheck,
                        size: 20,
                        color: _result!.fsrsGrade == Fsrs.again ? pal.bad : pal.good,
                      ),
                      const SizedBox(width: Space.xs),
                      Text(
                        isDrill
                            ? '${(_result!.ratio * 100).round()}% · ${tr('Latihan bebas', 'Free drill', 'Práctica libre', 'Exercice libre', 'Freie Übung', 'Treino livre')}'
                            : '${(_result!.ratio * 100).round()}% · +$_lastXp XP',
                        style: T.numeric(16, _result!.fsrsGrade == Fsrs.again ? pal.bad : pal.good, w: FontWeight.w700),
                      ),
                    ],
                  ),
                  if (_result!.bestTranscript.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text('“${_result!.bestTranscript}”', style: T.body(14.5, pal.muted)),
                  ],
                  const SizedBox(height: Space.xs),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final tok in _result!.diff)
                        Press(
                          onTap: tok.state == SpeakTokenState.exact
                              ? null
                              : () => app.say(tok.word, rate: 0.78, force: true),
                          label: tok.word,
                          child: StatusRibbon(
                            text: tok.heard != null ? '${tok.word} (~${tok.heard})' : tok.word,
                            color: switch (tok.state) {
                              SpeakTokenState.exact => pal.good,
                              SpeakTokenState.close => pal.gold,
                              SpeakTokenState.missed => pal.bad,
                            },
                            icon: switch (tok.state) {
                              SpeakTokenState.exact => Glyph.waxCheck,
                              SpeakTokenState.close => Glyph.speaking,
                              SpeakTokenState.missed => Glyph.crossMark,
                            },
                          ),
                        ),
                    ],
                  ),
                  if (_result!.weakWords.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      tr(
                        'Ketuk kata kuning/merah untuk mendengar pelafalan pelan (0.78×).',
                        'Tap any amber/red word to hear slow pronunciation (0.78×).',
                        'Toca una palabra ámbar/roja para oír su pronunciación lenta (0.78×).',
                        'Touche un mot ambre/rouge pour écouter la prononciation lente (0.78×).',
                        'Tippe ein gelbes/rotes Wort an, um es langsam zu hören (0.78×).',
                        'Toque numa palavra âmbar/vermelha para ouvir a pronúncia lenta (0.78×).',
                      ),
                      style: T.body(13, pal.muted),
                    ),
                  ],
                  const SizedBox(height: Space.md),
                  if (isDrill && _drillDone)
                    InkButton(
                      tr('Latihan Acak Lagi', 'Another Random Drill', 'Otra práctica', 'Autre exercice', 'Nächste Übung', 'Outro treino'),
                      onTap: () => _startQuickDeckDrill(app),
                    )
                  else if (nextUnit != null)
                    InkButton(
                      tr('Unit Berikutnya', 'Next Unit', 'Siguiente unidad', 'Unité suivante', 'Nächste Einheit', 'Próxima unidade'),
                      onTap: () => setState(() {
                        _active = nextUnit;
                        _result = null;
                        _lastXp = 0;
                        _drillDone = false;
                        _partial = '';
                        _statusNote = '';
                        _sttNotice = '';
                        _hasRecording = false;
                        _nolang = false;
                      }),
                    ),
                  const SizedBox(height: Space.xs),
                  Row(
                    children: [
                      Expanded(
                        child: InkButton(
                          tr('Ulangi', 'Retry', 'Repetir', 'Réessayer', 'Wiederholen', 'Repetir'),
                          outline: true,
                          onTap: () => setState(() {
                            _result = null;
                            _lastXp = 0;
                            _drillDone = false;
                            _partial = '';
                            _sttNotice = '';
                          }),
                        ),
                      ),
                      const SizedBox(width: Space.xs),
                      Expanded(
                        child: InkButton(
                          tr('Selesai', 'Done', 'Listo', 'Terminer', 'Fertig', 'Concluir'),
                          outline: nextUnit != null || isDrill,
                          onTap: _exitDesk,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AcousticMeter extends StatelessWidget {
  final double rms;
  final bool active;
  final bool calm;
  final Color color;
  const _AcousticMeter({required this.rms, required this.active, required this.calm, required this.color});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    if (calm) {
      return RepaintBoundary(
        child: AnimatedContainer(
          duration: Dur.of(Dur.micPulse, calm),
          height: 8,
          decoration: BoxDecoration(color: pal.deep, borderRadius: BorderRadius.circular(Rad.bar)),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: active ? 0.5 : 0.1,
            child: Container(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(Rad.bar))),
          ),
        ),
      );
    }
    const weights = [0.55, 0.8, 1.0, 0.8, 0.55];
    final level = rms > 0.02 ? rms : (active ? 0.28 : 0.08);
    return RepaintBoundary(
      child: SizedBox(
        height: 22,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final w in weights)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: AnimatedContainer(
                  duration: Dur.of(Dur.micPulse, calm),
                  width: 6,
                  height: (6 + 16 * (level * w)).clamp(6.0, 22.0),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.7 + 0.3 * w),
                    borderRadius: BorderRadius.circular(Rad.bar),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeaderBar extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onBack;
  const _HeaderBar({required this.title, required this.subtitle, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final pal = Look.of(context).pal;
    return Row(
      children: [
        Press(
          onTap: onBack,
          label: tr('Kembali', 'Back', 'Volver', 'Retour', 'Zurück', 'Voltar'),
          child: SizedBox(width: 48, height: 48, child: Icon(Icons.arrow_back, color: pal.ink)),
        ),
        const SizedBox(width: Space.xxs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: T.display(24, pal.ink)),
              Text(subtitle, style: T.body(13.5, pal.muted)),
            ],
          ),
        ),
      ],
    );
  }
}
