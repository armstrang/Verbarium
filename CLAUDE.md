# Verbarium — project notes for Claude

English vocabulary for TOEFL/IELTS on Android, by **Armstrang** (Josh). Lingvist-like: a sentence with a gap, you
type the word. Progress is a ladder of seven feudal titles, one per CEFR level (Peasant A1, Squire A2, Knight B1, Baron B2, Count C1,
Duke C1+, King C2: English in every language) and, from Squire on, a job that the learner's build decides. Sister app of XueCi (`armstrang/XueCi`), but the look and
tone are deliberately different: paper and ink, heraldry, the voice of a chronicle. Josh writes in Indonesian:
**reply in Indonesian**. Not on Google Play yet.

**Standing rule (Josh):** change code, push or build only when he says "build sekarang" / "kerjakan sekarang",
and even then confirm first what will change and wait for his yes. Everything else is discussion.

## Layout

| Path | What |
|---|---|
| `mobile/assets/deck/` | the words, canonical. 6,912 words in all (5,894 core, about 500 per banner: 513 TOEFL, 505 IELTS); every file is checked by `check_deck.py`. Core `1-squire.txt` … `6-king.txt` (1 Squire A1–A2, 2 Knight B1, 3 Baron B2, 4 Count C1, 5 Duke C1+, 6 King C2, each word placed by its Oxford 3000/5000 CEFR level, else its BNC/COCA frequency; a rank may continue in `1-squire-b.txt`, …): `word|pos|meaning|sentence with ___[|=form]`. `collocations.txt`: `rank|phrase with [answer]|wrong,wrong,wrong|meaning|meaning in English`. Banner files `toefl.txt`, `ielts.txt`: rank in front. Two spellings: `american/british`; the banner decides which one is shown, both are accepted. A banner's own words come early among a rank's new words (one in two), and under TOEFL the build question comes more often. `more/<same file>`: `word|sentence[=form]|sentence[=form]`, a word's other sentences, gone round by its reviews (`Word.variant`). `en/<same file>`: `word|definition`, plain English, for learning through English. `es/`, `fr/`, `de/`, `pt/<same file>`: `word|meaning` in Spanish, French, German and Portuguese (collocations: `phrase with [answer]|meaning`), use ’ never ' |
| `mobile/assets/realm/` | the four kingdoms of other languages (Grauwacht Deutsch, Valdoro Español, Beaumarais Français, Alvamar Português; Aldmere is the English deck above): `1-peasant.txt` … `7-king.txt`, one line per word with every language in it, `pos|id|en|es|fr|de|pt|` then the sentence in each with the taught form in `[brackets]`; a field starting with `~` only glosses (not taught in that language). 1-peasant (A1) and 2-squire (A2) both lead to the Squire. Read by `Deck.loadRealm`; each kingdom keeps its own road in the store under `realms` (`Store.realm`), settings shared |
| `mobile/assets/law/` | Hukum Negeri, the grammar of each kingdom (`en`, `es`, `fr`, `de`, `pt` = Brazilian Portuguese): `0-peasant.txt` … `6-king.txt`, one Decree per block: `@ id`, `name|<lang>|…`, `story|…` with the forms in `[brackets]`, `rule|<lang>|…` (at most 40 words; all six languages: id, en, es, fr, de, pt), `link|…`, then `ex|<kind>|…` (fill, choose, build, fix, change, match, sort, table, listen, pair, why, write; formats in `check_law.py`). At least six Decrees a tier, ten exercises of four kinds a Decree |
| `mobile/assets/guild/` | Guild 4-skill curated curriculum (`speak`, `listen`, `read`, `write`: 5 kingdoms × 7 tiers × 6 units = 840 curated units across 6 instruction languages) plus 12 official exam blueprints (`exam/`). Checked by `check_guild.py` |
| `mobile/assets/hikayat/` | Hikayat chronicles for all five kingdoms (`en.txt`, `fr.txt`, `de.txt`, `es.txt`, `pt.txt`): 7 CEFR-graded tales per kingdom (`Peasant` → `King`, 35 chapters total) |
| `content/tools/` | `check_deck.py` (format, one gap, no word twice, a definition for every word — CI runs it), `check_law.py` (the law files: format, kinds, one-word mistakes, rules of 40 words, ’ in French — CI runs it), `check_guild.py` (all 840 Guild units + 12 exam blueprints across 6 languages, ’ in French, Layer-1 write models — CI runs it), `dedupe_deck.py` (drops a word that a continuation file repeats), `make_widget_layouts.py` (the widget's two glass layouts from `practice_widget.xml`), `make_widget_glass.py` (the rim of the widget's glass, `drawable-xxhdpi/w_glass_rim.9.png`; Pillow, numpy), `place_defs.py` (definitions written anywhere as `word|definition` are filed under the deck file that holds the word), `make_music.py` (every sound: the music `m0`…`m6`, `battle`, and all effects — the kingdoms' arms `crest_en` … `crest_pt`, wrong, rise, levelup, fanfare, quill, seal, page, tap, hit, crit, hurt, victory, defeat and each line's `tap_*`, `hit_*`, `hitx_*` — rendered from the CC0 sample libraries VSCO 2 CE and VCSL, which are cloned outside the repo, see its header; numpy + scipy + ffmpeg → `res/raw/*.ogg`), `pair_spellings.py` (adds the British spelling where a known pattern gives one), `make_icons.py` (Pillow → `mipmap-*`), `make_crests.py` (the arms of the five kingdoms, drawn by code in `crests/`: beasts, relief, shield, crowns → `mobile/assets/crest/<code>/` shield, full, crown, scroll, moving parts `p_*.png` and `parts.json`; Pillow, numpy, scipy) |
| `mobile/lib/engine/fsrs.dart` | `Fsrs`: FSRS-6 with its published defaults (stability, difficulty, retrievability); pure functions |
| `mobile/lib/engine/engine.dart` | `Engine`: memory (FSRS, only the first answer of a study day counts, days turn at 04:00; interval × personal `ease`, spread ±8 %, capped by the exam day `set.exam`), the gate on new words (`freshToday`: half over 50 due, none over 100 or in the two weeks before the exam), rarity, `vocabSize`, plan, sitting of `Card`s (sandwich order, ≥ 60 % gaps, the week's focus, `maxCards`), the three `Quiz` kinds and their weights, ranks, stages and sub-bosses, trials, placement, defence; `slip()` |
| `mobile/lib/engine/game.dart` | `Game`: experience and level, combo, figures, quests, feats, gear, enemies, advice, the build (`bp`: four sides as running means of quality, `side()`, 0–100 above an ordinary learner) and the path of jobs, the profile (`pf`: hours, first key, edits, weak families, sitting length), the week's focus (`fw`), Nemesis words (`nm`, `nmx`), rested XP (`rx`). Never changes memory or rank |
| `mobile/lib/engine/guild_engine.dart`, `speak_match.dart`, `writing_check.dart` | `GuildEngine` (FSRS-6 scheduling for 4 Guild wings + exam history under `store.map('guild')`, isolated from vocab/rank/trials, immediate `flush()`), `SpeakMatch` (3-state exact/close/missed word diff + weakWords), `WritingCheck` (Layer 1/2 + offline 5-language style & grammar coach) |
| `mobile/lib/engine/lore.dart` | `LoreBook`: the lore of every title and job (quote, story, nature, background, drive) in both languages, from the document "Kitab Lore Verbarium"; shown only by `ui/lore.dart` (the introduction after a coronation, closed by its button, and the story page when the hero is tapped in Karakter) |
| `mobile/lib/engine/jobs.dart` | `Jobs`: the tree (45 on the map + 9 hidden; the Count's tier asks whether the build still leads with the line's own side), `natural()` decides a job from a `Build`, `hiddenFor()`, perks (`Perk`), looks (`Garb`) |
| `mobile/lib/engine/law_engine.dart` | `LawEngine`: a kingdom's Decrees in memory (FSRS, same study-day rule; store key `law` inside the kingdom; one memory per Decree for its schedule and one per `Facet` it trains, `id#facet`: form, recognise, build, notice; sealed when every facet is solid, older saves fall back to the Decree's memory), states locked/open/learned/sealed, a chapter open up to the title held + 1, the round of a lesson or review, the hearing (12 questions, 10 seal the chapter), `slipKind` (a wrong form in a gap → its law). Never touches the words' schedule, a title or a trial |
| `mobile/lib/app/lang.dart`, `l10n.dart` | `code` ('id', 'en', 'es', 'fr', 'de', 'pt') and `tr(id, en, es, fr, de, pt)`: every text is written in all six languages where it is used; data written only in English (gear, enemies, feats, job hints) gets the other four from `l10n.dart` through `tx(en)`. The learning language is universal (every kingdom); where it is the kingdom's own language, `via` (`set.via`, chosen once per kingdom on its banner, English by default) gives the language of meanings |
| `mobile/lib/data/` | `store.dart` (one JSON document, keys listed at the top — never rename; atomic save + `.bak` recovery + `saveFailed` notifier), `save_validation.dart` (schema validation for every kingdom, including `guild`, `game.gd`/`gn`, and `guild_exam` events), `deck.dart` (also `Kingdom`: the five kingdoms, their tincture and the letters offered under the gap), `law.dart` (`LawBook`, `Decree`, `Ex`), `guild.dart` / `guild_model.dart` (`GuildLoader`, `GuildBook`, `GuildDrillGenerator`) |
| `mobile/lib/app/` | `app.dart` (`App`: settings, sound, `stamp`, `cleanForSpeech`, staged `_replace` for restore/reset with `widgetEpoch`), `native.dart` (channel `verbarium/native`), `home_widget.dart` (`HomeWidget`: durable `answers.pending-*` drain with receipt + `studyDay` 04:00 sync), `widget_glass.dart` (`WidgetGlass`: the widget's looks `set.wg` and density `set.wo`; `contrast_test` proves it, `docs/widget-kaca.md` explains it) |
| `mobile/lib/ui/` | `theme.dart` (`Pal`, `Look`, `Avatar`, `T`, `Space`, `Rad`, `Dur`, `Ease`), `art.dart` (`Art`, `Gilt`, `Vista`, `StoryCover`, `Portrait`, `PortraitCoin`), `surfaces.dart` (`FolioCard`, `VellumBanner`, `TierPickerPill`, `WaxSealStamp`), `icons.dart` (`CodexIcon`), `widgets.dart` (paper, gilded `InkButton`, `Bar`, `Shield`, `Seal`), `root.dart` (symmetric 5-slot dock: `Hari ini`, `Negeri`, raised `Arena` with amber due/fight dot, `Karakter`, `Kronik`; `Today` keeps `LawCard`; `_ArenaGate` is the sole Guild home hosting `FightCard` + `ArenaGuildSection`), `guild.dart` (`ArenaGuildSection` with painted `guild-{speak,listen,read,write}.webp` icons + `GuildWingCover` shared `StoryCover`/`JewelRule` header), `guild_speak.dart`, `guild_listen.dart`, `guild_read.dart`, `guild_write.dart`, `guild_exam.dart` (`StoryCover` list/lobby views, plain `Leaf` exercise desks), `world.dart` (Negeri + `KingdomScreen` with `LawCard`), `crest.dart`, `banner.dart`, `run.dart`, `pixel.dart` + `character_motion.dart` + `skeleton.dart` + `melee.dart` + `weapon_motion.dart` + `elemental_magic.dart` + `combat_art.dart` + `choreography.dart` (54 illustrated male/female jobs, jointed combat & 6 spell elements), `hero.dart`, `avatar_picker.dart`, `codex.dart`, `law.dart` (Balai Hukum), `motion.dart` (`paperRoute`, `pageTurnRoute`), `fx.dart`, `hikayat.dart` (5 kingdoms), `coronation.dart`, `realm.dart`, `chronicle.dart` (shows `Hikayat <Kingdom>` for all 5 kingdoms + `guild_exam` events), `settings.dart`, `widget_style.dart` |
| `mobile/android/` | Kotlin `MainActivity.kt`: files folder, splash hand-over, offline TTS (with cold-start callback), on-device STT + shadowing fallback, MediaPlayer + SoundPool; `BackupReader.kt` (bounded backup reads); `PracticeWidget.kt` & `Glass.kt`; `Donate.kt` (Google Play Billing) |
| `mobile/test/` | `deck_test`, `engine_test`, `game_test`, `law_test`, `guild_engine_test`, `guild_audit_test`, `guild_ui_test`, `speak_match_test`, `writing_check_test`, `hikayat_test`, `audit_regression_test`, `screen_regression_test`, `motion_test`, `contrast_test`, `privacy_test`, `screens_test` |
| `docs/riset-skor.md` | where each title's score range comes from |

Cloud sessions: Flutter comes from XueCi's `dev-flutter-sdk` release (public download; see XueCi's
`mobile/tool/cloud_sdk.sh`, the files can be fetched with curl from
`github.com/armstrang/XueCi/releases/download/dev-flutter-sdk/`). Then `. /opt/flutter-env.sh`, in `mobile/`:
`FLUTTER_ROOT=/opt/flutter dart pub get --offline`, `flutter analyze --no-pub`, `flutter test --no-pub --update-goldens`.
Only packages in that cache resolve offline, so **no third-party plugins**: native needs go through the method
channel. No Android SDK here: Kotlin is compiled by CI only. CI (`.github/workflows/flutter.yml`) pushes its
output to the branch `ci-out/main` and publishes `v0.9-alpha-N` when everything passes.

## Rules

- **Store keys never change** once testers have the app (schema 2: seven titles, `Store.migrate` lifts a version 1 file) (`v`, `set`, `mem`, `log`, `rank`, `ev`, `win`, `shaky`,
  `cool`, `placed`, `stage`, `subcool`, `ease`, `ret`, `er`, `game`, and since v0.8 `law`, missing = empty). A format change = a migration and a test.
- Package **`com.armstrang.verbarium`**. `versionCode` = 4000 + run for every build. Signing key
  `keystore/verbarium.jks` is public: test APKs only, never Play. The Play upload key is `keystore/upload.jks.enc`
  (AES-256, decrypted only in CI with the secret `VERBARIUM_UPLOAD_PASSWORD`; Josh keeps the original `.jks` and
  password); CI then builds `Verbarium.aab` with `VERBARIUM_PLAY=1`. Play App Signing holds the real app key.
- **Deck**: everything self-written (no copied word lists or sentences). A sentence has exactly one `___` and the
  headword fits it in the form given. Run `check_deck.py` after edits.
- **Laws** (Hukum Negeri): self-written too; the official inventories (English Grammar Profile, Instituto Cervantes,
  Profile deutsch, CECR référentiels, QuaREPE) decide only the title a point belongs to. A `fix` mistake is one word;
  a `write` form is found in its model; a Decree never moves a title or a trial. Run `check_law.py` after edits.
- **Score ranges** only from the test owners' own CEFR alignments; update `docs/riset-skor.md`, `Engine.ranks`
  and `SourcesPage` together. A title is "kosakata setara …", never a promised score.
- **Six languages**: Indonesian, English, Spanish, French, German and Portuguese (`set.lang`: id, en, es, fr, de, pt).
  A new text goes in as `tr('…', '…', '…', '…', '…', '…')` (French with ’, never '); names of titles and jobs stay English in every language. A
  definition never uses the word it explains. `docs/privasi.md` and Pengaturan → Privasi say the same thing.
- **Hints in the gap** (`Engine.hintLevel`): a new word always shows its meaning; A1–A2 the meaning, B1–B2 the first letter written in the gap (one long line after it, never the length), C1–C2 the line alone (through English the definition); below, only the kind of word. A first miss opens the meaning, a second the answer. XP for a gap: 10, 7 after Petunjuk or the C1–C2 second chance (another word of the deck with the same meaning: the first letter appears), 5 after a miss, 1 after being shown, 0; rested XP doubles it until the pool is spent. A Nemesis (five lapses, not yet beaten) shows its meaning again.
- **Memory and the game:** the profile and the week's focus may shape how a sitting is served (order, kind of question, length, new words held back) but never the schedule itself, a title or a coronation trial; Lapangan Latihan never touches memory.
- **Jobs** are decided by the build at a coronation (`Game.onPromotion`); there is no way to pick or change one,
  and a perk may never touch memory, rank or a coronation trial.
- **App text** sounds human, short, "kamu"; the chronicle voice ("Tercatat …", "Engkau dinobatkan …") only in
  ceremonies and the chronicle.
- **Backups** (Pengaturan → Cadangan): the whole store as one JSON file (`Store.backupText`, `{verbarium: 1, saved,
  store}`) written and read through Android's own file picker (`backupSave`, `backupOpen` on the channel), checked by
  `Store.fromBackup` (refuses anything else and newer schemas, lifts older ones) and put in place by `App.restore`
  after a yes. Android's Auto Backup is limited to `files/store/` (`res/xml/backup_rules.xml`,
  `data_extraction_rules.xml`). One streak is kept across all kingdoms (`Store.allLogs` + `Store.allGuildDays`).
- **Internet only for donations.** Our manifest asks for no network permission; Google Play Billing adds INTERNET,
  used only while the Dukung Verbarium page is open (shown only when installed from the Play Store). No other
  network code, ads, analytics or trackers: `privacy_test` guards it. Sounds are rendered from CC0 samples (VSCO 2 CE, VCSL by Versilian
  Studios); fonts are OFL (About → Lisensi huruf shows them).

## Look and motion

- Paper (`Pal.day`) and candlelight (`Pal.night`); the accent is the tincture of the title held
  (tanah, vert, gules, azure, murrey, purpure, sable). Colour is never the only sign: each shield has its own charge.
  `contrast_test` must stay green.
- The learning screen stays plain: one sentence with the gap you type into. Ornament and pixel art live in Negeri, Karakter, the fights and the coronation.
- Pixel art is built from shapes in `pixel.dart` (no image files): figures 40×43 (body 32 wide, room for a swing),
  beasts 32×32, each material shaded from the upper left and outlined in its own dark tone. Look at
  `test/goldens/60-sprite.png` after changing it. The hero wears the livery of the kingdom being played
  (`liveries`, `App.livery`: tabard, sash, cape, plume and trim), the job keeps the coat.
- The one exception to "no image files": the kingdoms' arms (`assets/crest/`), drawn by code too, in
  `content/tools/make_crests.py` (Josh's decision, 13 Nov 2026: cast metal would not survive a redraw in Flutter).
  They are written at half size and shown with `FilterQuality.none`, so they read as large pixels. Change the
  drawing there and run it again; never edit the PNGs by hand. The second exception (Josh, 1 Dec 2026): the rim of
  the widget's glass, a nine-patch drawn by `content/tools/make_widget_glass.py` (a shape drawable cannot stroke an
  edge with a gradient); same rule, run the script, never edit the PNG.
- Music follows the lore: the title decides the music, the character decides the effects. One theme belongs to the
  Chronicler (`THEME` in `make_music.py`) and is played differently for each title: the Peasant's recorder never
  comes home, the Knight's horn is answered by minor cellos over a pedal, the Baron's harpsichords chase each other,
  the Duke's theme hangs at half speed, the King's comes home for the first time and returns to the village. Each
  piece is followed by its place alone (wind, town, hall, night). Taps and blows sound like the character's line
  (`App.sfx`). Every melody stays Verbarium's own: a mood may be an inspiration, a melody may not be copied.
- Motion: transform/opacity, leaving faster than arriving, everything honours calm motion (`Look.calm`). Every
  timing is a token in `Dur` and every curve in `Ease` (`theme.dart`); `motion_test` refuses a `Duration(...)`
  written elsewhere in `lib/ui/` (a game clock says `// a clock, not motion`). Pages go through `paperRoute` or
  `pageTurnRoute` (`motion.dart`); effects drawn by code (dust, sparks, `Odometer`, `CandleLight`) live in `fx.dart`.
  The phone buzzes through `App.haptic(Buzz…)`, off with `set.hp = 0`.
- A page that opens with a `StoryCover` runs it up behind the status bar (`TabBody` with a cover, `Leaf(cover: true)`):
  white icons over the cover, the page's own once it has scrolled away, and `CoverPage` cuts the page below the bar.
  A gradient over the scene goes in `StoryCover.shade`, not in its child, or it stops at the bar. `status_bar_test`.
- Screens draw from `Look.of(context)`; `Look.stamp` changes on every `App.notifyListeners()`, which is what
  redraws them.
