# Changelog

## Unreleased

- **The cover runs up behind the status bar** on every tab, in the arena, the guild's lists and the first run. The
  clock and battery are white over the painting and dark again on the paper once it has scrolled away; the page
  itself never runs under them.

## v0.9 (released as v0.9-alpha-1)

### Glass for the widget

- **Six looks for the home-screen widget** (Settings → Home-screen widget): Paper as before, and five glasses:
  Smoked, Frosted, Candle, Heraldic (the colour of the title held, changing as you rise) and Adaptive, which takes
  the frosted or the smoked pane, whichever can stay clearer on the wallpaper.
- **Glass that always reads, and is clear where it can be.** A widget cannot blur the wallpaper behind it, so every
  word on glass carries a thin halo (1 dp at 55 %, black under light words, white under dark ones, so the words
  seem part of the glass), and the widget reads the wallpaper's three main colours (Android 8.1+) and makes the glass only as dense as they need for 4.5:1, each colour
  pushed 25 % towards the worst case first. The density can be set down to 30 %; on a dark wallpaper smoked glass
  stays there, on a light one it thickens by itself (to 59–71 % on pure white). Without the wallpaper's colours the
  glass keeps the density that reads on pure white and pure black. A wallpaper change shows at the widget's next
  answer or when the app is opened. Android's high-contrast text makes the glass nearly opaque. On glass, right and wrong are shown by ✓ and ✗ and by
  words, not by colour; a faint edge and a line of light along the top make the pane.
- **Glass in the manner of iOS 27's Liquid Glass**, as far as a widget can go without blur: corners of 26 dp, a sheen
  inside (lighter at the top, a little shade at the foot), a rim that catches the light at the upper left and fades
  round to the lower right (a nine-patch drawn by `content/tools/make_widget_glass.py`), and options as capsules of
  thinner glass; a chosen option is solid. The sheen and the capsules are counted in the contrast rule, so without
  the wallpaper's colours the glass now keeps 59–71 %; with them, a dark wallpaper still lets it go down to 30 %.
- **Who gets what:** a newcomer starts on Adaptive Glass; a learner from before keeps Paper until they choose.
- Each look is previewed on three wallpapers drawn by the app: bright, dark and busy, and above them **on your own
  wallpaper**: the page asks Android for its three main colours (never stored) and shows the widget there at the
  density it will really use. When the chosen glass has to thicken past 65 % there, one line offers the look that
  can stay clearer, a tap away.
- **Finer details:** the kingdom's name in small spaced capitals, today's count in a small capsule of glass, the gap
  as a thinner line in the muted ink, and a soft ripple under the finger on the options (Android 12+).

## v0.8 (released as v0.8-alpha-1)

### Hukum Negeri: the laws of the five kingdoms

- **A Hall of Laws in every kingdom** (Negeri, and a card on Today): grammar as Decrees, seven chapters that follow
  the titles from Peasant to King. 228 Decrees and 2,341 exercises: English 56, and 43 each in Spanish, French, German and
  Brazilian Portuguese, each written for Verbarium, levelled by the official CEFR inventories (English Grammar Profile,
  Plan curricular del Instituto Cervantes, Profile deutsch, the CECR référentiels, QuaREPE adapted to Brazil).
- **Each Decree is a tale, a rule, then practice:** a few lines from the Chronicler with the forms underlined, the
  rule on one card (at most 40 words, in all six languages of the app), then ten exercises of at least four kinds out of
  twelve: fill the gap, choose, build the sentence, find the mistake, change the sentence, match, sort, fill the
  table, listen and write, pick the right one of two, say which law it shows, and (from the Knight) write your own
  sentence with the form, compared with a model.
- **Laws are remembered like words:** FSRS schedules each Decree and, apart, each side of it you train (forming,
  recognising, building, noticing a mistake); only the first round of a study day counts; reviews ask about the
  weakest side first; a Decree is sealed in gold when every side is solid (small marks show how many).
  A chapter ends with a hearing of twelve questions; ten right seal it. A chapter opens with the title before it.
- **The letters each language needs** (á ñ ç ß ã…) sit under every field of a law exercise, as in the vocabulary.
- **A wrong form in a gap points to its law** (Aldmere): "walked" for "walk" shows the past-tense Decree.

### Wanting to come back

- **Honest XP:** a word answered again on the same study day gives half; an honest "Belum tahu" keeps the combo.
- **A spare candle:** one missed day is forgiven when the week before it was kept (four days of seven), once a week.
- **The harvest:** the day a word becomes solid it is harvested, +15 XP, with a gold dot in the book of words.
- **A week's ledger** on Monday: new words, reviews, accuracy, days, the harvest, the family of words that slipped.
- **Levels that show:** an ornament under the job grows every five levels; every tenth level is a stanza in the
  chronicle. With nothing left to do today, the hero sits and reads.

### Motion and touch

- **One tempo for the whole app.** Every timing lives in `Dur`; a test refuses one written anywhere else.
  Calm motion is honoured everywhere, the arena included.
- **Blows that weigh.** The hero draws the weapon back, leaps, and swings it through; a breath of stillness
  before the blow lands, then the sound, sparks and the foe knocked back. Dust where the leap lands. Three right
  in a row and the hero raises the weapon. A coronation boss draws back before it strikes and shakes the arena.
- **Ink that writes.** A found word is written letter by letter (40 ms a letter) with its line inked under it; a wrong word stays
  a moment, struck through, then fades.
- **Pages that turn.** Pages are laid on the desk; the Hikayat and the book of words turn like a book. The
  kingdom's arms travel to the desk from Today and from the kingdom's page.
- **The phone buzzes by weight**, and Pengaturan → Getar turns it off. XP in a fight and the words you hold count
  up. Candlelight wavers over Today at night.

## v0.7 (alpha, not released)

### v0.7-alpha-1: FSRS, a profile read from how you learn, and a world that shows your memory

- **FSRS-6 schedules the reviews** (the open scheduler that newer Anki uses, written again in Dart with its
  published defaults). Each word has a stability, a difficulty and a chance of recall. Only the first answer of a
  study day (days turn at 04:00) moves the memory; later answers that day are practice. An unaided gap is "good",
  a quick one "easy", with Petunjuk or a slip "hard", a miss or "Belum tahu" "again"; choosing the meaning and
  building the sentence count at most as "hard". New words are first checked again after about two days.
  Intervals spread a little so words learned together do not all come back together, and never pass the exam day.
- **New words wait when reviews pile up:** half the pace over 50 waiting, none over 100 ("the fog"), none in the
  two weeks before the exam. A sitting that goes badly (three misses in six) holds its remaining new words back.
- **Pace:** Santai (10), Normal (15) or Kebut (25) new words a day, or any number in steps of five.
- **Exam day** (Pengaturan, Aldmere): the TOEFL or IELTS date becomes a World Boss on Today with a countdown,
  the last two weeks are Raid preparation, and a pace that finishes the title in time is suggested (never a
  promised score).
- **How you learn (Karakter):** the four sides of the build are now measured by how well you answer, not how much:
  Precision (words you know written exactly, in the right form), Swiftness (quick for the length of the word),
  Insight (remembering words that had begun to fade), Endurance (days present and the fog kept thin). The job at
  each coronation still comes from them, from the next title on. The card also names the week's focus, the family
  of words that slips most (a kind of word, word forms, an ending), whether misses are owned or guessed, and how
  long sittings usually run. It opens after 50 answers.
- **Sittings fit the learner:** two likely wins first and two to close, the hardest in the middle; at least six in
  ten questions are gaps; the week's focus decides a little more (precision: forms and long words as gaps;
  insight: words forgotten before first; endurance: short sittings; swiftness: a quick gap strikes twice against
  a guard of the road, never the coronation boss); a learner who often stops early gets sittings of the length
  they finish.
- **C1–C2 second chance:** typing another word of the deck with the same meaning shows "Bukan kata yang dicari"
  and the first letter; right after it is worth 7 XP and the combo goes on. 709 C1–C2 meanings now carry the usage
  that sets them apart, e.g. alleviate "meringankan (penderitaan, masalah)", ease "meringankan (rasa sakit,
  kecemasan)".
- **Kitab kata (Karakter):** every word met, as loot: Common, Uncommon, Rare, Epic, Legendary by how long it
  holds, its ink as dark as its chance of recall; a tap says it. **Papan Buronan:** a word forgotten five times is
  a Nemesis, its meaning shows again as a hint, and two clean gaps on two days of review beat it (+25 XP).
- **The fog** of waiting reviews drifts over the kingdom's road in Negeri. **Rested:** after days away, the next
  XP counts twice (60 for each day missed after the first, 300 at most). **Lapangan Latihan:** weak words again as
  practice, 1 XP each, the schedule untouched.
- **Two hidden jobs:** Fogbreaker (a Knight who drove a fog of over 100 back under 20) and Truthsayer (a Baron who
  owned nearly every miss with "Belum tahu").
- **Say the word:** after a gap is found or shown, the phone's own voice says it (British under IELTS, American
  under TOEFL; offline with the voices installed). Pengaturan → Lafal kata turns it off.
- **More sentences:** a review goes round a word's sentences, so the word is learned and not one sentence of it.
  The King's 360 words have two more each.
- **Hikayat Aldmere (Kronik):** a short tale for each title, in English at that title's level, opened with the
  title; words met are underlined and a tap shows the meaning.
- **Kronik:** an estimate of the words held now (recall 85 % or more), kept at each coronation; the Chronicler's
  note at the start of each week.

## v0.6 (alpha, not released)

### v0.6-alpha-1: practice on the home screen, hints that grow with the title

- **A practice widget for the home screen.** One sentence with a gap from the kingdom you play and four words to
  choose from, no typing. Below B1 the meaning shows from the start; above, only the kind of word, and the meaning
  after you answer. A right answer is worth 1–5 XP and helps the memory a little (a wrong one brings the word back
  sooner); ten answers in a day keep the streak. Today's twelve questions come round again until the app gives new
  ones. Answers are kept on the phone and counted when Verbarium opens.
- **Hints by title in the gap.** A new word always shows its meaning. Peasant and Squire (A1–A2) see the meaning;
  Knight and Baron (B1–B2) get the word's first letter written in the gap, before one long line that says nothing
  of its length, and only the kind of word below; Count and above get the line alone. A first miss opens the
  meaning, a second shows the answer; the Petunjuk button opens the meaning at any time.
- **Experience for a gap:** 10 unaided, 7 after Petunjuk, 5 after a miss, 1 once the answer was shown, 0 for a
  miss (and the combo starts again). Nothing is taken from later answers.
- **Negeri:** the list under the map is gone. The roll of titles is the way in: tap a kingdom's arms to enter it;
  each shows the title held there, its name and the words met, the kingdom being played framed in gold, and how
  far the Emperor is.

## v0.5 (alpha, not released)

### v0.5-alpha-5: the new arms everywhere

- The old plain shields (cross, peak, sun, flame, waves) are gone: the five kingdoms now show their new arms
  everywhere, in the list under the map, the kingdom's name on Today and over the desk, Pindah negeri, the banner
  and the first run.

### v0.5-alpha-4: the arms of the kingdoms, backups, one streak

- **The arms of the five kingdoms.** Going to another kingdom shows its arms coming alive for 2.5 seconds: the
  dragon of Valdoro breathes fire, the lion of Aldmere roars, the griffin of Grauwacht beats its wings and cries,
  the phoenix of Beaumarais flares, the eastern dragon of Alvamar sways after its pearl. Then the kingdom's own
  crown comes down and its motto unrolls. Every beast, crown and sound is Verbarium's own. A tap ends it; with calm
  motion the arms only fade in.
- **Where you are:** the kingdom and its language are named on Today and over the learning screen. Tap the name for
  Negeri, press it long to choose any of the five kingdoms at once.
- **One streak** for the whole realm: a day of learning in any kingdom keeps it going.
- **The roll of titles** in Negeri shows the title held in each kingdom; King in three of them makes you Emperor,
  an honour that changes nothing else.
- **Each kingdom's livery:** your character wears the colours of the kingdom you play (azure and gold, slate and
  silver, crimson and gold, purple and pale gold, sea green and bronze).
- **Backups.** Pengaturan → Cadangan saves everything (every kingdom, the chronicle, the settings) to a file you
  choose, and restores it on a new phone after showing what it holds. Android's own backup now keeps only the
  progress file. Verbarium still sends nothing anywhere; the privacy page says how.
- **A coin beside the settings** opens Dukung Verbarium in the Play Store version; elsewhere it explains where
  donations can be made.
- The opening now reads **Vocabulary Quest**.

### v0.5-alpha-3: a first run for five kingdoms

- **The first run asks what it should:** the language the app speaks (the phone's language is marked), then the
  language you want to learn, as one of the five kingdoms, then the banner (Aldmere), an exam to aim for (the
  other kingdoms) or, when you learn a language through itself, the language of meanings. Last: start as a
  Peasant or take the placement test, now in every kingdom.
- Steps can be gone back through; nothing changes for learners who already started.

### v0.5-alpha-1: five kingdoms, seven titles, six languages

- **Seven titles, one for each CEFR level:** Peasant A1, Squire A2, Knight B1, Baron B2, Count C1, Duke C1+ and
  King C2. The Count is new, between Baron and Duke, with its own jobs, boss and music. Saves from 0.4 are lifted
  to the new ladder: titles, jobs and the chronicle are kept.
- **Five kingdoms.** Beside Aldmere (English) there are Grauwacht (German), Valdoro (Spanish), Beaumarais (French)
  and Alvamar (Portuguese), each with its own road from Peasant to King, its own character and chronicle.
- **The world map.** Negeri is now a living map: tap a kingdom, fly down through the clouds to its road of seven
  places, each place a title. The ladder of titles has its own page.
- **A kingdom's banner** can be tapped from the start and names an exam to aim for: Goethe-Zertifikat, DELE or
  SIELE, DELF or DALF, CAPLE or Celpe-Bras. A suggestion only, never a score.
- **German and Portuguese** as learning languages, beside Indonesian, English, Spanish and French: every screen,
  the lore, and the meaning of all 6,912 words and 84 collocations. The learning language is the same in every
  kingdom; a kingdom learned in its own language (Spanish in Valdoro) asks once which language explains it.
- **Fights by night.** A coronation boss is fought in the dark among embers: its name struck in, its rage marked on
  its life bar, a box for each of the words and a ring for the time. Every blow flashes and shakes.
- **Candlelight coronation:** rays turning, the crown coming down onto the shield, the job sealed on its card, the
  title's own words, then Terima gelar.
- **New layouts** for Hari ini, Karakter, Kronik and Pengaturan; scarier, bigger bosses and foes.
- Calm motion is still honoured everywhere, and the learning screen stays plain.

## v0.4 (alpha, not released)

### v0.4-alpha-4: ready for Google Play

- **Internet only for donations.** Dukung Verbarium appears only when the app was installed from the Play Store
  (read on the phone, no network). Google Play is contacted only while that page is open, and the connection is
  closed when it is left. A new test fails the build if any other code tries to use the network.
- **Privacy** (in the app and `docs/privasi.md`) explains the internet permission in all four languages.
- **The phone's language first.** A new learner starts in Indonesian, English, Spanish or French as the phone
  is set; any other language starts in English. It can still be changed.
- **AAB for Google Play**, signed with a private upload key, built by CI next to the test APK.

### v0.4-alpha-3: four languages

- **Spanish and French.** Learn through Español or Français as well as Indonesian and English: every screen, the
  lore, and the meaning of all 6,912 words and 84 collocations. Titles and jobs keep their English names.
- **Longer lore.** Every job's story is now told in two or three sentences, in all four languages.
- **New sounds.** The last synthesised effects (right answer, page, seal, tap, blow, critical, hurt, victory,
  defeat) are now played on the same CC0 instruments as the music; `make_audio.py` is gone.
- **Ready for the Play Store:** Settings → Software licences (Flutter's notices, the fonts, the CC0 samples) and
  Settings → Privacy (`docs/privasi.md`): nothing leaves the phone.
- **Dukung Verbarium** (dormant): voluntary support through Google Play Billing that unlocks nothing. The page
  appears only when the products exist on Google Play, so never in the test APK.
- Deck: a comma in one sentence; automatic checks for a/an, doubled words, missing verb forms and spacing pass.

### v0.4-alpha-2: the lore

- **Lore.** Verbarium has a world now: everything lasts as long as its name is remembered, the Fog of Forgetting
  fades the rest, and the Great Chronicle records every word held. Every title and every job has its quote, story,
  nature, background and drive, in both languages.
- **A new character is introduced** after each coronation, on its own page that only its button closes.
- **Tap the hero** in Karakter to read their story and the realm of the title held.
- **Music from the lore**, played on recorded instruments (CC0 samples): one theme belongs to the Chronicler and is
  played differently for each title, from the Peasant's lone recorder that never comes home to the King's, which
  comes home for the first time. Each piece is followed by the sound of its place (wind, town, hall, night).
- **Characters sound like themselves:** taps and blows follow the line (Peasant wood, Blade steel, Scout string and
  wind, Scribe ink and bells, Sentinel wood and stone), richer from tier 3.

### v0.4-alpha-1

A new look for every figure, a piece of music for every title, and banners that matter.

- **Figures.** The hero, all 43 jobs and the enemies are drawn anew: taller and more heroic (40×43), with eyes
  and brows, three tones of light on every material and an outline in each part's own dark colour. From tier 2 a
  fighter wears plate; capes blow behind. The hero walks, winds up and strikes with a swing, flinches when hit and
  cheers. Enemies (wolf, boar, bandit, knight, skeleton, mage, gargoyle, dragon) are drawn in the same style.
  The arena is a little larger.
- **Music.** Each title has its own original piece, fuller as the titles rise: Hutan Pagi (Peasant, harp and
  flute), Perjalanan (Squire, 6/8 with a frame drum), Benteng (Knight, a slow march with horn and timpani),
  Kenangan Lampau (Baron, piano), Malam Bintang (Duke, celesta and crickets), Takhta (King, strings, horn and a soft
  choir). A new battle piece, and new sounds for a wrong answer, a trial passed, a level and a coronation.
- **Banners.** TOEFL and IELTS now have about 500 words of their own each (TOEFL: lectures in the sciences, history
  and the arts, and campus life; IELTS: describing graphs and trends, and the topics of essays and of everyday
  British life), every one with a sentence and an English definition. A banner's words come early among a rank's
  new words. Under TOEFL the build question, close to its build-a-sentence task, comes more often.
- More words carry both spellings (organize/organise), shown by the banner and both accepted.
- The TOEFL score ranges were checked again against ETS's table for the 1–6 scale.

## v0.3 (alpha, not released)

Jobs, a second learning language, and a deck of more than 6,000 words.

- **Jobs.** From Squire on, the character has a job, and nobody picks it: every answer adds to one of four sides
  of the build (Precision, Swiftness, Insight, Endurance), and at each coronation the build decides the branch.
  37 jobs are on the map (4 for a Squire, 8 for a Knight, 12 for a Baron, 8 for a Duke, 4 for a King) and 6 more
  are hidden. A job cannot be chosen or changed.
- Each job has a perk, and the perks of the whole path add up. Perks touch experience and the fights against the
  guards of the road; a coronation trial is the same for everyone.
- Karakter shows the job, the path and its perks, where the build leans, and the branches ahead as shadows with a
  hint. The map of jobs shows what has been held in colour and the rest as shadows. Each job has its own look:
  headgear, what is carried, the colour of the tunic.
- **Learning language** (Settings, and on the first screen): Indonesian or English. In English the whole app
  speaks English and a word is explained by a plain English definition; when choosing a meaning, words that look
  alike (adapt, adopt) come first among the wrong ones.
- Titles are English in both languages: Peasant, Squire, Knight, Baron, Duke, King.
- The banner (TOEFL, IELTS) can be changed in Settings without losing the title, the job or what is remembered.
- The deck grows past 6,000 words, each with an English definition.

## v0.2 (alpha, not released)

Verbarium becomes a game around the same learning.

- You type straight into the gap of the sentence; the separate box is gone, and the keyboard no longer covers
  the page.
- Three kinds of question, chosen for each word: the gap (worth most, the only one that makes a word *kukuh*,
  now also asking for the right form of a word), building the sentence from chips with two decoys, and choosing
  the meaning or the partner word (collocation).
- The schedule tunes itself to you; slips are sorted into spelling, form, meaning, order and collocation, and
  the weakest side shapes the advice of the day and the questions you get.
- Level and experience, combo and fast answers, four figures of the character, three daily quests made from
  your own data, two weekly ones, feats and honorary titles.
- Each title has three stages. A sub-boss guards each stage and a boss guards the title: fights in an arena,
  one blow per right answer, with loot (weapons, shields, cloaks) worn by the pixel hero.
- A pixel-art hero and enemies, drawn in code: walking on the map, fighting, cheering.
- One original theme arranged for each title, a battle tune, and jingles; all synthesised.
- The page dresses with the title: a ruled margin from Knight, doubled for a Duke, gold for a King.

## v0.1 (alpha, not released)

First test builds of Verbarium.

- Learn by typing the missing word in a sentence, with the Indonesian meaning as the cue. One slip in spelling
  gets a second try; a missed word comes back four cards later.
- Spaced repetition on the device. A word is *kukuh* once it has been remembered for more than a week.
- Six titles (Petani, Squire, Knight, Baron, Duke, Raja), each with its own shield and colour. Only trials
  change a title: placement at the start, a timed coronation trial without help, and a defence when a title wavers.
- Score ranges per title for IELTS and TOEFL iBT (new 1–6 scale and the old one), from the test owners' CEFR
  alignments (`docs/riset-skor.md`).
- 1,018 core words in five ranks plus 43 TOEFL and 44 IELTS words; every sentence and meaning written for Verbarium.
- Paper look by day, candlelight by night; calm-motion setting.
- Court ambience and effects, all synthesised (`content/tools/make_audio.py`).
- Fully offline; no network permission.
