# سفر شاهنامه — Product concept (v3)

## 1. The idea
A calm, beautiful companion that walks you through the Shahnameh **story by story, in one teacher's
voice**: her class analyses, cleaned and re-cut into short episodes, set on an illuminated journey map
of real 16th-century Shahnameh paintings, with a weekday verse ritual.

**Goals, in order:** (1) reach: bring her teaching to many more people; (2) her live classes: new
students; (3) cover costs. So **the app is entirely free**, with an optional tip (§7).

## 2. Competition and our moat
| Exists | What it does well | What it lacks |
|---|---|---|
| Ganjoor | Full text; **verse-synced recitations** | No analysis, no guidance |
| Taaghche / Navaar / Fidibo | Paid Shahnameh audiobooks & prose retellings | Retelling, not analysis; no path |
| Persian podcasts («بزم شاهنامه», «شاهنامه شنیدنی») | Episodic talks | Not structured by story, no verse anchoring, no Q&A |
| Kingorama / Dick Davis | Beautiful English retellings | English, retelling |
| YouTube lectures | Free, plentiful | Scattered, long, ads, poor offline |

Read-along exists elsewhere (Ganjoor). **Our moat is what only she has:**
1. **Her analysis, organised**: the only guided path through the epic in one teacher's voice.
2. **«پیوندها» (her connections):** when she links stories ("this is the same pattern as Siavash…"),
   the pipeline detects the other story/character in the clip and shows a chip that jumps to *her* clip
   there. Over 100 hours this becomes a **web of her thinking**, which no audiobook or podcast has.
3. **«حاشیه‌های استاد» (her asides):** personal stories and tangents, kept as their own shelf.
   That's her personality, which is why her students stayed.

## 3. Launch audience (two segments only)
| Segment | Promise | Why first |
|---|---|---|
| Her class & Telegram audience | "Your class, organised and continued" | Warm, trusts her, will give feedback |
| Persian-literate adults in the diaspora | "The great stories of the Shahnameh, her way, ten minutes a day" | iPhone-heavy, reachable, values heritage |

Second generation (English layer) and native Android come **later** (§12). Listeners inside Iran are
served from day one by the **free web player and podcast feed**, not by a separate product.
The promise is "**N stories, her way**": N comes from Gate 0 (§6), and nothing is promised that the content can't deliver.

## 4. The experience
### 4.1 First 60 seconds (no sign-up)
Tombak beat → her 20 s welcome → «به نام خداوند جان و خرد» appears line by line as she reads it →
the map unrolls to the first stop → «آغاز سفر». The notification question comes only after the first episode.

### 4.2 Journey map
- One gilded road through three books; each available story is a stop with **a real painting**.
  Sources (all public domain / CC0, checked per image, credited, logged in `docs/IMAGES.md`):
  The Met Open Access (Shah Tahmasp Shahnameh folios), Cleveland Museum of Art Open Access,
  Smithsonian NMAA Open Access, LACMA public-domain images.
  A stop without a painting gets an ornamented medallion (the current design), never a blank.
- Progress rings, "you are here", seals (مُهر) with a haptic tap, a shareable «طومار سفر».

### 4.3 Episodes
- 5–10 min; title by Claude, **approved by her**; each opens with the verse it discusses.
- Rewritten student questions show as a card; **«پیوندها»** chips under the player.
- Offline downloads, speed, sleep timer, lock screen; reviewed transcript where available.

### 4.4 بیت روز, a **weekday** ritual
- Monday–Friday 08:00: a couplet + her explanation; weekend: «شاه‌بیت هفته», the week's best verse again
  with one 20 s moment from the related episode.
- Supply maths: 5/week = 260/year. Gate 0 counts her verse-level clips (expected 100–200); the gap is filled
  by the **"verse + 20 s excerpt"** format, which the pipeline cuts automatically from episodes around each
  verse she reads. That's enough for 2+ years without repeating.
- Share as a gilded image (built); audiogram video later (§12).

### 4.5 Characters and family tree
20 characters with real relations (e.g. Kavus → Siavash ⚭ Farangis, daughter of Afrasiab → Kaykhosrow)
and every story they appear in; later a tappable tree linked to her clips.

### 4.6 Staying after the stories
- **Thematic journeys** re-cut the archive: «زنان شاهنامه», «پدران و پسران», «سرنوشت و اختیار». Each is
  8–12 episodes from existing clips.
- **New seasons** from her future classes (recorded with her mic only; students in chat), same pipeline.
- **«پرسش هفته»:** she answers the most-asked listener question in 3 minutes. Launched only with a
  **12-week buffer** recorded in advance; if the buffer drops below 4, it becomes monthly.
- Calendar moments: Yalda, Sadeh, Nowruz, 25 Ordibehesht (Ferdowsi Day).

## 5. Art direction (summary of `docs/ART.md`)
- Palette: lapis `#1C3373`, night `#0D173B`, gold `#CFA440`, light gold `#F2D68C`, vermilion `#B53D2E`,
  turquoise `#2B9290`, parchment `#F5EDDB`; dark mode "night in the coffee house" `#0D1226`.
- Type: Nastaliq **only for display titles and verses**; verses switchable to Naskh; body SF Arabic ≥ 17 pt.
- Paintings: cropped 1:1 for map stops, 9:16 for story headers and shares, always with credit; never
  recoloured, only framed in the double gold rule.
- Motion rules: (1) one thing moves at a time; (2) ≤ 400 ms, ease-out, no bounce; (3) Reduce Motion
  turns all motion into fades.
- Haptics: light tap on play, success on a seal; nothing else.
- Anti-kitsch rule: gold is for lines and accents only (≤ 10 % of any screen), never for large fills
  behind text.
- Non-political: manuscript art only, no state or opposition symbols.

## 6. Content: measured
**Gate 0 (by 14 Dec)** runs the pipeline on 10 h and produces:
- **coverage matrix:** story × clean minutes × verse clips × asides × questions;
- clean minutes per raw hour, clips needing fixes, background music/noise flags.
Planning assumption until then: 35–55 % usable → 35–55 h; 100–200 verse clips.
Stories with no material are shown as «به‌زودی» and become her next class topics.
**Her review:** phone web page: approve titles, flag clips, ~10 min/day; batched weekly.

## 7. Money: free, with a tip and a class funnel
- **Everything free.** No paywall, no accounts, no signed URLs; all audio is public static files.
- **«حامی سفر» tip:** StoreKit 2 tip or $2.99/month / $19.99/year support, with no features locked
  (a thank-you seal). It runs on-device only, so there's no server.
- **Class funnel (the real money):** a «کلاس زنده» card with a referral link per channel
  (`?ref=app`, `?ref=podcast`, `?ref=web`) on her class sign-up page, so new students are **counted
  without tracking users**.
- Year-1 model: 20k reach → 2.5k listeners → 50 referred students × her class fee → her income;
  tips ≈ 1–2 % of listeners × $20 ≈ $500–1,000 → covers costs.
- **Costs:** ≈ $0–10/month: Hetzner already paid (20 TB/month traffic included); an optional CDN
  (Bunny ≈ $10/TB EU/NA, higher for the Middle East) is needed only if Iran tests (§11) require it.
  Expected traffic year 1 ≈ 200 GB (32 kbps audio ≈ 14 MB/hour).
- Revenue split for tips: in the agreement (§9). Proposed 100 % to her after costs. *Theirs to decide.*
- **Kill/pivot:** < 300 weekly listeners by Nowruz → keep it as a podcast + web player only.

## 8. Growth
1. Her Telegram channel (soft launch, Jan).
2. **Podcast feed + YouTube** from day one of the public launch; `build_catalog.py` writes the RSS.
3. Weekday verse images in her channel and Instagram; audiograms later.
4. **Nowruz press moment** (not Yalda): BBC Persian culture desk, Persian literature podcasters,
   Persian weekend schools and cultural associations abroad. A named list with one owner, a date and a
   target per partner lives in `docs/PARTNERS.md` (10 schools/programs/associations, 6 podcasters).
5. App Store: Persian name «سفر شاهنامه», English subtitle "Shahnameh with a teacher",
   keywords: Shahnameh, Ferdowsi, Persian epic, Persian poetry, Rostam, audiobook.

## 9. Trust, ethics, safety (gates before anything public)
1. **Signed agreement with her:** scope (app, podcast, web; cloned voice only for labelled bridges, off
   by default), her veto/takedown on any clip, credit, tip split, what happens if she stops.
2. **Her name decided** (full name, first name or pen name) with her safety in mind, before any public release.
3. **Notice to former students** in the class Telegram **on 10 Dec** with a 30-day objection window.
   **No public release before 10 Jan.** Any objection → that class's clips are reviewed or dropped.
4. **GDPR record** (`docs/PRIVACY.md`): lawful basis = legitimate interest (published teaching,
   students removed); diarization embeddings and student segments deleted right after processing;
   only the text needed to rewrite a question is sent to Claude (Anthropic as processor); no student
   audio is ever stored or published.
5. App: no account, no ads, no tracking SDK; privacy label "Data not collected". Metrics come only from aggregate
   server/podcast download counts and referral codes.

## 10. Accessibility
- Reviewed transcripts for the beta story and every story after; English layer later.
- VoiceOver reads verses as plain text (font-independent), labels in Persian.
- **Simple mode:** large text, one big play button, no map animation, for older listeners.
- Naskh switch, Dynamic Type, Reduce Motion, high contrast; 32 kbps HE-AAC for slow/VPN links; full offline.

## 11. Architecture
```
Telegram export → Drive → Hetzner (CPU)
  pipeline.py     Whisper(fa) → pyannote → Claude labels → clean clips (+ asides, links, questions)
  align.py        forced alignment on FINAL clips → word timings (transcripts only after review)
  review page     approve titles / flag clips
  build_catalog   catalog/index.json + catalog/<story>.json + podcast RSS + coverage report
Caddy (Hetzner, static files) ← optional CDN; podcast host as mirror. Never ArvanCloud (OFAC-sanctioned).
iOS: bundled → remote per-story catalogs; AVPlayer clip queue; downloads; local notifications;
  share images; StoreKit 2 tip (no server).   Web player: same JSON, plain HTML/JS PWA.
```
- **Verse text:** numbering pinned to the Khaleghi-Motlagh critical edition; wording as she reads it.
- **Iran test (Gate 1):** two listeners in Iran test web player, audio download and podcast on normal and
  mobile networks; if Hetzner is throttled, switch audio to the CDN/podcast host.
- **Runbook** `docs/RUNBOOK.md`: how to process new recordings, publish, renew certificates, so another
  person (or she) can keep it running.

## 12. Roadmap (evenings ≈ 6 h/week, 30 % buffer included)
| Phase | Date | Scope | Est. hours |
|---|---|---|---|
| 0 | → 14 Dec | Gate 0 on 10 h; agreement; student notice (10 Dec); name decision | 6 |
| 1 — Yalda family preview (private) | 21 Dec | **Bijan & Manijeh** (its opening, «شبی چون شبه روی شسته به قیر», is the famous dark night): 3 episodes, verse of the day; TestFlight + unlisted web link for her inner circle only | 10 |
| 2 — Public soft launch | 15 Jan | Podcast + web player + TestFlight public link; all stories ready by then; downloads; transcripts for 1 story; class referral card | 18 |
| 3 — App Store + press | Nowruz (submit 27 Feb) | Paintings on all stops, seals, tip, simple mode, more transcripts, partners outreach | 20 |
| 4 | spring–summer | «پیوندها», Ask the teacher, audiograms, read-along, thematic journeys, family tree, English layer, Android if web shows demand | — |

## 13. Risks
| Risk | Mitigation |
|---|---|
| Content yield low | Gate 0 decides N; thematic journeys reuse clips |
| ASR errors | Transcripts only after review; search tolerant |
| Her time, burnout or exit | 10 min/day cap, weekly batches, 12-week «پرسش هفته» buffer; agreement covers exit; app works with what's approved |
| Builder is the only one who can run it | Runbook; boring tech (static files, one Swift app) |
| Her safety / politics | Name gate, literary-only, non-political visuals |
| Students' rights | Notice + window, removal, deletion of their segments |
| Sanctions / payments | No sales in Iran, no Iranian providers, no sanctioned CDN |
| Filtering in Iran | Gate 1 test, CDN + podcast mirror, small files, offline |
| Background music / noise in classes | Flagged in Gate 0; denoise; worst clips dropped |
| App Store review | Submit 3 weeks early; tips via StoreKit only; no external payment links |

## 14. Success metrics (anonymous)
- Weekly listeners (server + podcast counts): 300 by Nowruz, 1,000 by Ferdowsi Day.
- 20 % of new listeners finish one story within 14 days (episode-completion counts per file).
- ≥ 50 referred class students in year 1 (referral codes).
- D30 ≈ 10 %, estimated from returning-download patterns, no user IDs.
