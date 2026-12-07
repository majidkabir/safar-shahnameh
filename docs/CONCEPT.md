# سفر شاهنامه — Product concept (v9)

Status legend: **[built]** exists in the repo today (the app compiles in CI) · **[next]** scheduled in §12 · **[later]** after launch.

## 1. The idea
A calm, beautiful companion that walks you through the Shahnameh **story by story, in one teacher's
voice**: her class analyses, cleaned and re-cut into short episodes, on an illuminated journey map of
**real 16th-century Shahnameh paintings**, with a daily verse ritual.

**Goals, in order:** (1) reach: her teaching heard by many more people; (2) new students for her live
classes; (3) cover costs. **The app is entirely free**, with optional tips (§7).

## 2. Competition and our moat
| Exists | Strong at | Missing |
|---|---|---|
| Free lectures by major scholars (Kazzazi, Eslami-Nodooshan and others) on YouTube/podcasts | Authority, depth | Long (60–120 min), scattered, no structure by story, no path, no verse anchoring, poor offline |
| Ganjoor | Full text, verse-synced recitation | No analysis |
| CRCIS «شاهنامه فردوسی (صوت و شرح کامل)» (Cafe Bazaar) | Text, audio, line-by-line commentary inside Iran | Reference commentary, not one teacher's spoken journey; Android/Iran only |
| Taaghche / Navaar / Fidibo | Paid audiobooks, prose retellings | Retelling, not analysis |
| Persian podcasts («بزم شاهنامه», Poetry of Time, …) | Storytelling | Not structured as a whole journey; no Q&A, no links |
| Kingorama audiobook (Rahmanian/Coppola), Dick Davis audiobook | Beautiful English retellings | English, retelling |

**Why her, not a famous scholar:** warmth and narrative (a teacher talking to a class, not a lecture to a
hall), short structured episodes, real student questions answered, and the same voice from Kiumars to Yazdgerd.

**What only she has (all in the launch build):**
1. **Her analysis, organised:** the only guided path through the epic in one teacher's voice.
2. **«پیوندها» (her connections) [built]:** Claude tags when a clip connects to another story
   ("this is the same pattern as Siavash…"). The player shows a chip that opens that story. She approves the
   first 20 links before launch; more are added as she reviews.
3. **«حاشیه‌های استاد» (her asides) [built]:** her own short stories and tangents, detected by the pipeline,
   on their own shelf. That's her personality.

## 3. Launch audience: two segments
| Segment | Job to be done | Promise |
|---|---|---|
| **Primary:** her students and class audience (the Telegram channel with the recordings is family-only) | "When I can't attend, I want her teaching organised so I can follow it story by story." | Your class, organised and continued |
| Persian-literate diaspora adults | "When I commute or cook, I want ten calm minutes that reconnect me with the stories I grew up with." | The great stories, her way, ten minutes a day |

**Validated by behaviour, not opinions:** the Yalda preview is a test with **go/no-go numbers**: ≥ 20 testers,
at least 10 of them **outside the family** (her current/former students);
≥ 50 % finish 3 episodes within a week; median "would you listen tomorrow?" ≥ 4/5. If it misses, phase 2 changes
before any public launch. Plus a blind A/B listen: one of her episodes vs. a famous scholar's lecture on the same
scene ("which would you continue?") with **≥ 15 people**, blind, which shows whether her voice is the product.
**Backup Yalda story:** Zal & Rudabeh (also a night-and-love story, painting verified), used if the Bijan
classes contain student questions before the notice window closes.

**Listeners inside Iran** get, from the public launch: a **free web player**, the **podcast feed**, and
**the verse of the day with her audio posted to Telegram every morning** by `tools/post_verse.py` [built],
which is where they already are. Second-generation listeners get an **English one-line summary per
episode** [built in app; written by Claude, sample-checked by her] from launch. Full English and native
Android are [later].

The promise is "**N stories, her way**". N is the number of stories Gate 0 shows she covered (§6).

## 4. The experience
### 4.1 First 60 seconds (no sign-up)
**[built]** Her 20 s welcome (plays `welcome.m4a` once she records it) → «به نام خداوند جان و خرد» appears
line by line → «آغاز سفر» → the map. The morning-verse question comes **only after the first finished
episode** [built]. The tombak sting comes with episode assembly [next].

### 4.2 Journey map [built]
- Gilded road through **three parts (eras)**; each stop shows **a real painting** in its medallion. Eight stories already
  have verified public-domain folios from the *Shahnameh of Shah Tahmasp* at The Met, including
  **Bijan & Manijeh for the Yalda preview** (`docs/IMAGES.md`, checked via The Met API, re-checked on every build).
  More come from The Met, Cleveland, Smithsonian NMAA and LACMA open access [next]. A stop without a
  painting shows an ornamented medallion, never a blank.
- Progress rings, "you are here" (static under Reduce Motion [built]); seals with a haptic [built].

**Narrator credit** [built]: «با صدای دکتر فاطمه غفوری»; «استاد زبان و ادبیات فارسی» on the welcome screen,
journey header, player and share card (the final public form of her name is hers to confirm, §9).
A professor of Persian literature teaching in her own voice is also the answer to "why her and not a famous
lecture online".

### 4.3 Episodes [built]
5–10 min, **broken at topic changes**, not at a fixed length, and each opening on a whole thought: clips that
lean on earlier context are trimmed to the first self-contained line [built]; rewritten student questions as cards, «پیوندها» chips, English line, speed, sleep timer, lock
screen; when a story ends, **a seal (مُهر) for that story** and the **next story** are offered with one tap [built].
Each story page lists its **«پرسش‌ها»**, the students' questions she answered, and tapping one plays her answer
[built]. Opening each episode on the
verse it discusses, downloads and transcripts are [next].

### 4.4 Sound: making class audio feel like a product
Pipeline [built]: denoise; isolated hesitation sounds cut (Whisper rarely transcribes fillers, so most stay
until energy-based trimming [next]); **long pauses shortened to ~0.4 s, never deleted** (no breathless
speech); cuts fall inside pauses with **15 ms fades** (no clicks); **two-pass** loudness normalisation to
−16 LUFS; 40 kbps mono AAC. Episodes play as **one gapless file** (clips only time the cards) [built].
Files without a confident voice match go to review [built]. Episode assembly [next]: a 1.5 s tombak sting
(CC0 or recorded by a musician friend) and a soft end tone.

### 4.5 بیت روز, the **daily** morning ritual
08:00 notification [built] with 9 carefully checked couplets bundled today; the **same verse** is posted to her
Telegram channel by `post_verse.py` [built, same selection rule as the app]. **Growth of the verse pool:** the
pipeline marks clips where she reads verses (`has_verse`) [built]; turning those into verse-of-day entries with
her audio is [next]. Gate 0 counts them; 1 verse/day needs 365, filled from her readings plus 20 s excerpts.
Gilded share image [built]; a daily 60 s short from the same image plus audio [next].

### 4.6 Characters [built]
20 characters, relations, appearances; the tappable family tree is [later].

### 4.7 Why people stay
- **Story finished → a seal (مُهر) and the next story** [built]; a calm **"days this week" (0–7)** instead of a
  break-the-chain streak [built]; a shareable «طومار سفر» of all seals [next].
- **Thematic journeys** («زنان شاهنامه», «پدران و پسران», «سرنوشت و اختیار») re-cut from existing clips [later].
- **«شب شاهنامه»:** a monthly live listening evening with her in the Telegram voice chat: one story,
  then questions [next]. This is also her class funnel.
- **«پرسش هفته»:** she answers one listener question in 3 minutes; it starts only with a 12-week buffer,
  and becomes monthly if the buffer drops under 4 [later].
- **New seasons** from her future classes (her mic only, students in chat), same pipeline.

## 5. Art direction (`docs/ART.md`)
Lapis/gold/vermilion/turquoise on parchment; Nastaliq (Noto Nastaliq, OFL, part of iOS) [built] only for titles and
verses, **never shrunk below 20 pt** [built]. An Iranian-style Nastaliq (e.g. IranNastaliq) is used **only after
written permission** from its rights holder (scict.ir / the designer), because its own font file says "All Rights
Reserved" [next: request], with a **Naskh switch**
[built]; body SF Arabic ≥ 17 pt; real paintings never recoloured; ≤ 400 ms ease-out, one motion at a
time; Reduce Motion honoured [built]; gold only for lines and accents; non-political imagery only.

## 6. Content: measured (Gate 0, by 14 Dec)
The pipeline [built] runs on 10 h with her **2-minute reference clip** and writes `review/coverage.tsv`
(story × clips × minutes × verse clips × question clips × clips with links), `review/yield.txt`
(raw h → clean h), `question_clips.tsv` and `files_without_voice_match.txt` [all built]. Stories are assigned
by Claude from the fixed list of story ids; unmatched clips go to `unmatched_clips.tsv`, never silently dropped [built].
- **Planning assumption:** 35–55 % usable → 35–55 h; 100–200 verse clips.
- **Contingency if the full archive projects to < 25 h:** the map shows only stories with ≥ 20 min
  ("selected stories"), others as «به‌زودی»; thematic journeys become the main second loop.

**Enforced in code [built]:** `build_catalog.py --approved` publishes only the stories she has cleared, and writes
`published_files.txt`; the site receives only those files (RUNBOOK). Lines Claude could not label are never
published and are listed in `review/unlabelled_lines.tsv`.
**Her review, sized from Gate 0 counts (target 10 min/day):** she approves **titles and links**; for every clip
that answers a student question she reads the card and **listens to the first 20 s** (≈ 30 s each); files without
a voice match and a 10 % random sample get the same 20 s check. **Only stories she has cleared go live.** Everything else
ships on the pipeline's word. **Veto = takedown on request within 24 h**, not pre-approval of every clip.

## 7. Money: free, tips, class funnel
- **Everything free.** No paywall, no accounts, all audio as public static files.
- **No in-app payments in v1** (cuts tax and payout work for little money); tips via her own page only.
  Later, if wanted: **StoreKit consumables only** («یک چای برای استاد» at three sizes). That's allowed as a tip jar and
  unlocks nothing, so there's no subscription that has to show ongoing value.
- **Class funnel:** a «کلاس زنده» card [built] links to her sign-up page with `?ref=app` (also `ref=podcast`,
  `ref=telegram`, `ref=web`), so sign-ups are counted without tracking anyone.
- **Calibration:** Gate 0 also records her current rate: Telegram members → paid students per term. Year-1
  targets are set from that rate, not guessed.
- **Costs ≈ $0–10/month:** existing Hetzner server (traffic allowance far above the ~1 TB/year expected at 1,000 weekly
  listeners × ~1 h/week at 40 kbps ≈ 18 MB/hour); CDN only if the Iran test needs it (Bunny ≈ $10/TB EU/NA, more for the Middle East).
- **Money goes to her directly where it can:** the main support route is **her own support page** (web, Telegram, podcast,
  and, where the storefront allows external links, e.g. the US after the 2025 court ruling, re-checked at
  submission, also in the app). In-app StoreKit tips are **Majid's income** (his developer account, Small Business Program, 15 %); how
  and whether he passes them on is decided with an accountant before tips are switched on, taking into
  account the country she lives in (open question for the agreement). No Iranian payment
  providers.

## 8. Growth
1. Her Telegram channel and «شب شاهنامه» evenings.
2. **Podcast feed** (`build_catalog.py --rss` [built]: episodes 1–3 of every story plus asides), **Instagram**
   (the main Persian social network inside and outside Iran: 30–60 s reels of her voice over a painting detail,
   3 a week) and **YouTube** (the same reels as Shorts; a monthly full episode) [next].
   **Clip sharing:** any 30 s of an episode can be shared from the player as audio + painting with a deep link [next].
3. **Neutral cultural partners only** (`docs/PARTNERS.md`: 10 schools/programs/associations, 6 podcasters,
   each with a target): heritage schools, university Persian programs, literature podcasters. **No political
   or state-affiliated media**, consistent with her safety (§9).
4. **Nowruz** = App Store launch and partner push; **Ferdowsi Day (25 Ordibehesht)** = second moment.
5. **Every share carries a way back:** share cards show the web address [built when `siteURL` is set]; each
   episode gets its own web page with an Open Graph image and a universal link into the app; the **web player
   ships on day 1 of phase 2** [next].
6. Gate 0 also records the Telegram channel's member count and forward rate, so growth targets start from facts.
7. App Store: «سفر شاهنامه». App Store Connect offers no Persian localization, so the Persian keywords
   (شاهنامه، فردوسی، رستم، سهراب) go into a second localization indexed in the target storefronts.; English subtitle "Shahnameh with a teacher"; keywords Shahnameh, Ferdowsi,
   Persian epic, Persian poetry, Rostam, audiobook.

## 9. Trust, ethics, safety (gates)
1. **Signed agreement with her before Gate 0 (by 12 Dec)**. If she limits the scope (e.g. no podcast, no public
   name), the plan falls back to app-only with a pen name; nothing is processed beyond what she signed: scope (app, podcast, web, Telegram); cloned voice
   **not used and no voice dataset made** unless a later amendment allows it (the pipeline only makes one with
   `--tts-dataset`); takedown within 24 h; credit; tip split; exit terms.
2. **Name decided** (full name, first name or pen name) before anything leaves the family.
3. **Former students:** notice on **10 Dec** in the class Telegram and every other class channel; window to
   **9 Jan**. Until then, the Yalda preview uses **only classes without student questions**. Public launch on
   **24 Jan**.
   Student lines are **never sent to Claude in bulk**: the labelling call sees only her lines; a student line
   that precedes her analysis is sent alone, once, to be rewritten without names [built]. Everything containing
   student audio or words is deleted when a file finishes [built].
4. **Lawful basis** as in `docs/PRIVACY.md`: **contract** (teacher, the signed agreement), legitimate interest
   (students: removal, and anonymous question cards); transfer to Anthropic (US) under its data processing
   addendum with standard contractual clauses; working copies deleted 30 days after approval; originals stay in her own channel.
5. **Student removal** by voice match to her reference clip, **per speaking turn** (not only per cluster)
   [built], plus human checks (§6).
6. App: no account, no ads, no SDKs; an **opt-in** anonymous weekly ping (install week + this week + episodes
   finished, no identifier) gives cohort retention.

## 10. Accessibility
**Automatic transcripts** of every clip in the player, labelled «خودکار؛ ممکن است خطا داشته باشد» [built];
reviewed transcripts of episode openings [next]; paintings carry Persian
VoiceOver descriptions [built]; the scrubber reads its position aloud [built]; English
line per episode [built]; Naskh switch that follows Dynamic Type [built]; Nastaliq never below 20 pt [built];
VoiceOver reads verses as text; Reduce Motion [built]; **simple mode** [next]; 40 kbps files [built] and
offline downloads [next]; the web player covers Android and Iran [next].

## 11. Architecture
```
Telegram export → Drive → Hetzner (CPU)
  pipeline.py [built]     Whisper(fa) → pyannote + voice match to her reference → Claude labels
                          (analysis / aside / classroom / personal, links, questions) → mastered clips + review lists
  build_catalog.py [built] episodes, asides, links → catalog.json; --title (Claude titles + English line);
                          --episode-audio + --rss (podcast)
  post_verse.py [built]   daily verse + audio to Telegram
  review page [next]      approve titles/links, sample checks, takedown
Caddy static files on Hetzner (+ CDN only if needed). Never ArvanCloud (OFAC-sanctioned).
iOS [built]: bundled catalog, AVPlayer clip queue, verse notifications, share image, links, asides, welcome,
  paintings (fetched in CI after a public-domain check; CI still builds if The Met is down).
  [next]: remote catalog URL (set when the server is live), downloads, transcripts, tips, opt-in ping.
CI [built]: build on every push, screenshots on ui/* branches, TestFlight workflow (needs the four ASC secrets).
Web player [next]: same JSON, one static HTML page.
```
Verse numbering follows the Khaleghi-Motlagh critical edition; wording as she reads it.
**Iran test (Gate 1, by 20 Jan):** two listeners in Iran try the web player, a download and the podcast;
if the server is throttled, audio moves to the CDN or podcast host.
**Runbook:** `docs/RUNBOOK.md`.

## 12. Roadmap (6 h/week from Majid; Christmas at 3 h/week; code is written mostly by the AI assistant)
| Phase | Dates | Work | Hours |
|---|---|---|---|
| 0 — gate inputs: how she wants to be credited, signed agreement | 8–14 Dec | Agreement (by 12 Dec), name, student notice (10 Dec), reference clip; **8 Dec: time Whisper on one file** (if > 1.5× real time on CPU, rent one GPU on RunPod for the night of Gate 0); **calibrate the voice-match threshold on 30 hand-labelled minutes: student leak must be 0**; Gate 0; Telegram numbers | 6 |
| 1 — Yalda preview (closed) | 15–18 Dec (Yalda night is 21 Dec) | Bijan & Manijeh, 3 episodes from classes without student questions; **external TestFlight** (submitted for Beta App Review by 15 Dec) for family + ≥ 10 testers from her Telegram channel; Android testers use an unlisted web page with the same 3 episodes | 6 |
| Buffer | 22 Dec–4 Jan | Christmas; fixes | 6 |
| 2 — Public soft launch | 5–24 Jan | Web player (day 1), cleared stories, downloads, podcast, Telegram bot live, Iran test. Review = TSV + an HTML page of audio links. Transcripts of openings, opt-in ping and seals move to phase 3 | 18 |
| 3 — App Store + Nowruz (reels: 1/week; outreach and her review counted inside these hours) | 25 Jan–27 Feb (submit) → 20 Mar | Paintings on **all 21 stops** (no SF Symbols left), tips, simple mode, sting, reels/Shorts script, clip sharing, store page. **Partner outreach starts 10 Jan** (schools plan Nowruz events early) | 30 |
| Slip fallback | if the agreement or student notice slips past 12 Dec | Yalda becomes 3 episodes posted in her Telegram channel + an unlisted web page; no TestFlight, no public app | — |
| Kill gate | 15 May (Ferdowsi Day, ~8 weeks after release) | < 300 weekly listeners → keep only podcast + Telegram + web | — |

## 13. Risks
| Risk | Mitigation |
|---|---|
| Low content yield | Gate 0 decides N; "selected stories" contingency; thematic re-cuts |
| Wrong speaker kept | Voice match + review lists + 100 % check of question clips |
| ASR errors | Automatic transcripts always labelled «خودکار»; reviewed openings [next] |
| Her time or burnout | 10 min/day sample review; monthly evening instead of weekly duties; buffers; exit terms |
| Builder single point | Runbook; static files; one Swift app; all code in one repo |
| Her safety | Name gate; literary-only; neutral partners only |
| Student rights | Notice + window + removal + deletion; preview excludes question classes |
| Sanctions / payments | Free; tips only via Apple outside Iran; no Iranian providers; no sanctioned CDN |
| Filtering in Iran | Telegram + podcast + web; Gate 1 test; small files |
| App Store review | Consumable tips only; external link only where the storefront allows; submit 3 weeks early |
| Font licensing | System Noto Nastaliq until written permission for an Iranian Nastaliq exists |
| Instagram reach / account limits | Reels also posted to YouTube Shorts and Telegram; nothing depends on one network |
| Background music/noise | Flagged in Gate 0; worst clips dropped |

## 14. Success metrics (all measurable as designed)
- **Weekly listeners**: podcast host + server download counts: 300 by Nowruz, 1,000 by Ferdowsi Day.
- **Retention**: opt-in cohort ping: W1 ≥ 30 %, W4 ≥ 12 % of opted-in installs.
- **Story completion**: opt-in ping "episodes finished": 20 % of opted-in installs finish one story in 14 days.
- **Class sign-ups**: `ref=` codes, targets set after Gate 0 calibration.
- **Shares**: Telegram forward counts on verse posts.
