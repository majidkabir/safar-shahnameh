# سفر شاهنامه — Product concept (v2)

## 1. The idea in one line
A calm, beautiful daily companion that walks you through the whole Shahnameh, verse by verse and
story by story, **in one real teacher's voice**: 100 hours of her class analyses, cleaned and re-cut
into short episodes. Around it: a morning verse ritual, an illuminated journey map built from
16th-century Shahnameh paintings, and a teacher you can ask.

**Goal, in order:** (1) bring her teaching to many more people, (2) grow her live classes,
(3) cover costs and pay her. Revenue is a means, not the goal (maths in §7).

## 2. Competition and the gap we own
| Exists today | What it is | What it lacks |
|---|---|---|
| Text apps (Ganjoor, many Bazaar apps) | Full verses, search, some recitation | No analysis, no guidance |
| Persian Shahnameh podcasts (e.g. «بزم شاهنامه», «شاهنامه شنیدنی») | Episodic talks | Not structured by story, no verse anchoring, no progress, no Q&A |
| Kingorama / Dick Davis audiobooks | Beautiful English retellings | English, retelling not analysis |
| YouTube lectures | Free, plentiful | Scattered, long, ads, no path, poor offline |

**Our gap:** *structured, verse-anchored analysis of the whole epic in one trusted voice, with a
path, a daily ritual and Ask.* Two things nobody can copy:
1. **Her 100 hours and her personality.**
2. **«با استاد بخوان» (Read with the teacher):** the verse text appears line by line as she reads it,
   then her commentary plays with the verse still on screen. Built on the pipeline's word timestamps
   plus forced alignment. Text is shown only after review (§11).

## 3. Audience and promise
| Segment | Promise | Delivered by |
|---|---|---|
| Her Telegram/class audience (warm) | "Your class, organised and continued" | Episodes + Ask + live-class card |
| Persian-literate adults in the diaspora (iPhone-heavy) | "Ten minutes a day, the whole epic in a year" | Journey + ritual |
| Second generation with weak Persian | "Understand the stories your parents grew up with" | **English summary + English subtitles** per episode (Claude-translated, she approves samples), **Finglish** verse toggle |
| Listeners inside Iran (Android, VPN-only Telegram, slow links) | "Works offline and on bad connections" | **Free** web player + podcast feed + 32 kbps downloads; free in-app first book |

## 4. The experience

### 4.1 The first 60 seconds (scripted, no sign-up)
1. Black screen, a single tombak beat. Her voice (20 s): who she is and the invitation to the journey.
2. The first verse of the Shahnameh fades in, line by line, as she reads it: «به نام خداوند جان و خرد».
3. The illuminated map unrolls down to Kiumars, the first stop; one button: «آغاز سفر».
4. After the first episode: one gentle question: "a verse every morning at 8?" (notification permission
   asked only now, in context).

### 4.2 The Journey map
- The epic as one gilded road through **three books** (mythical, heroic, historical); 21 stories.
- **Each stop has a real painting**: public-domain folios from the 16th-century *Shahnameh of Shah
  Tahmasp* and other manuscripts in **The Met Open Access** (free commercial use, no fee),
  e.g. *Tahmuras Defeats the Divs*, *Zahhak is Told His Fate*, *The Feast of Sada*,
  *Bahram Gur Pins the Coupling Onagers*. Every image is checked for the "public domain" flag in
  The Met API, credited on the story page, and logged in `docs/IMAGES.md`. It's authentic and costs nothing.
- Progress rings; "you are here"; **seals (مُهر)** for milestones on a shareable «طومار سفر».
- **Reduce Motion** respected (no pulsing, no parallax).

### 4.3 Episodes
- 5–10 min, titled by Claude, **approved by her**. Each opens with the verse(s) it discusses.
- When a clip answers a student's question, the rewritten question shows as a card
  ("چرا رستم سهراب را نشناخت؟"). The classroom dialogue stays without any student in it.
- Player: offline downloads, speed, sleep timer (incl. "end of episode"), lock screen, CarPlay (phase 2b).

### 4.4 بیت روز (verse of the day), the anchor ritual
- 08:00 notification with a couplet and **her 60–90 s explanation**; the verses walk through the stories
  in order, so the ritual also advances the journey.
- Share as a gilded image (built) and as a **15–30 s audiogram video** (verse, her voice, waveform,
  painting) for Instagram/WhatsApp/Telegram, with a deep link.

### 4.5 Characters and family tree
- 20+ characters; the tree shows real lines, e.g. Sam → Zal → Rostam → Sohrab;
  Kavus → Siavash ⚭ Farangis (daughter of Afrasiab) → Kaykhosrow. Tap a person to hear her clips about them.

### 4.6 «از استاد بپرس» (Ask the teacher)
- Semantic search over her transcripts returns **her real clips** with their source ("Rostam & Sohrab,
  ep. 3"). Claude writes only a one-line bridge, shown as text. Synthetic voice is off by default;
  when on, it's labelled «صدای ساخته‌شده». If nothing in her archive answers, the app says so and
  sends the question to her queue.
- **«پرسش هفته»:** each week she records a 3-minute answer to the most-asked unanswered question.
  That gives new content every week, in her real voice, which is the engine of the second loop (§4.7).

### 4.7 After the journey: why people stay
- **Thematic journeys** re-cut the same archive: «زنان شاهنامه», «پدران و پسران», «سرنوشت و اختیار»,
  «خرد در شاهنامه». Each is 8–12 episodes reusing existing clips, so they're cheap to make.
- **Season 2:** her new live classes, recorded cleanly (her mic only, students in chat), go through the
  same pipeline and arrive as new seasons.
- **Calendar moments:** Yalda (Shahnameh-reading night), Sadeh (Hushang and fire), Nowruz (Jamshid),
  25 Ordibehesht (Ferdowsi Day) challenge.
- **Listening circles (phase 3):** a family or class shares a journey and sees each other's progress.
  Small and private, no public leaderboards.

## 5. Look, sound, feel
- Persian manuscript aesthetic: lapis, gold, vermilion, turquoise on parchment; eight-pointed stars;
  gilded double rules; **real miniature paintings** at every stop.
- **Nastaliq only for display titles.** Verses default to Nastaliq with a one-tap **Naskh** switch;
  body text is SF Arabic, minimum 17 pt, full Dynamic Type.
- Sound: a 2-second tombak/daf motif opens episodes; otherwise only her voice.
- Calm by design: no confetti, no guilt streaks. The streak says "one episode keeps the chain" and
  allows one free "rest day" per week.
- Strictly non-political imagery: manuscript art only, no state or opposition symbols.

## 6. Content: measured, not assumed
- **Gate 0 (this week):** run the pipeline on 10 h. Publish real yield: clean minutes per hour,
  verse-level clips, minutes per story, share of clips needing manual fixes. §6 numbers are then
  rewritten from data.
- Planning assumption until then: **35–55 %** of class time is usable analysis → **35–55 h** total;
  **~100–200** verse-level explanations.
- Stories she never covered are shown honestly as «به‌زودی» and become her next class topics.
- **Her review load:** a phone-friendly web page on the server. She approves titles and flags clips.
  No transcript editing. Budget: 15 episodes ≈ 10 min/day.

## 7. Business: honest maths
| Funnel (year 1, conservative) | Number |
|---|---|
| Reach (her channel + shares + podcast) | 20,000 |
| Installs + web listeners | 2,500 |
| Paying supporters (3 % of installs) | 75 |
| Revenue at $19.99/yr after Apple's 15 % (Small Business Program) | ≈ $1,270 |
| New students for her live classes (2 % of installs) | ≈ 50 |
- **Running costs:** ≈ $0–15/month (existing Hetzner + Bunny CDN ~$1/TB; Claude only for Ask,
  cached). Apple developer fee already paid.
- **Pricing in USD tiers:** free = book 1 + verse of the day + characters + podcast/web;
  «همراه سفر» $2.99/month or $19.99/year (family sharing on) = all books, downloads, Ask, thematic journeys;
  "Gift a journey": supporters send three 30-day passes a year.
- **Iran:** fully free (web + podcast + free tier); **no Cafe Bazaar sales**, which avoids sanctions and
  payout issues.
- **Revenue split:** written in the agreement (§9); proposed 50/50 of net after store fees, her class
  income 100 % hers. *To be agreed between them.*
- **Kill / pivot criterion:** fewer than 300 active beta listeners by Nowruz (20 Mar 2027) → drop
  paid tier, keep the app as a free funnel for her classes.

## 8. Growth
1. **Her Telegram channel** first (the warm audience); an APK isn't needed because the web player covers Android.
2. **Public podcast feed + YouTube** of episode 1–2 of every story and every «پرسش هفته», with app links.
   Podcast apps are where this audience already listens; `build_catalog.py` also writes the RSS.
3. **Audiograms** from verse of the day (Instagram Reels / Shorts / Telegram).
4. **Gift a journey** referral.
5. **Yalda launch moment** pitched to BBC Persian culture desk, Persian podcasters, Persian weekend
   schools and cultural associations abroad (family plan). Non-political positioning throughout.
6. App Store: «شاهنامه» in the name, painting-led screenshots, rating prompt only after a finished story.

## 9. Trust, ethics, safety
- **Signed one-page agreement with her:** scope (app, podcast, voice clone only for labelled bridges/kids
  track), her **veto and takedown** right on any clip, revenue split, credit, what happens if she exits.
- **Former students:** a notice in the class Telegram with a 30-day window to object; no student voice,
  name or personal remark ever ships (automatic removal + her flagging).
- **Her safety:** if she lives in Iran, decide together whether she is credited by full name, first name
  or a pen name, and keep all content strictly literary.
- No account, no ads, no tracking SDKs. Progress stays on the device (optional iCloud).
  Metrics are counted **without personal data**: aggregate server download counts and
  TelemetryDeck (anonymous, no IDFA).

## 10. Accessibility and inclusion
- Reviewed transcripts (and English subtitles) for deaf/hard-of-hearing listeners and learners.
- VoiceOver labels in Persian, Dynamic Type, Naskh switch, Reduce Motion, high contrast.
- 32 kbps HE-AAC mono episodes (~15 MB/hour) for slow/VPN links; full offline.
- **Web player** (same catalog, static site, installable PWA) for Android, desktop and Iran in phase 1;
  native Android in phase 3 only if the web player shows demand.

## 11. Technical architecture
```
Telegram export → Google Drive → Hetzner (CPU)
  pipeline.py   Whisper (fa) → pyannote → Claude labels → clean clips + TTS dataset
  align.py      forced alignment (WhisperX/MFA) on the FINAL edited clip → word timings
  review web    she approves titles / flags clips (static page + tiny API)
  build_catalog catalog/index.json + catalog/<story>.json (small, cacheable) + podcast RSS
Static hosting: Caddy on Hetzner (origin) → Bunny CDN; mirror: public podcast host.
  Free clips public; supporter clips via short-lived signed URLs.   Never ArvanCloud (OFAC-sanctioned).
/ask: embeddings index of reviewed transcripts + Claude bridge, cached per question.
iOS (SwiftUI): bundled catalog → remote per-story catalogs; AVPlayer clip queue; downloads;
  local notifications; ImageRenderer share cards; StoreKit 2 for «همراه سفر».
Web: the same JSON, plain HTML/JS player.
```

## 12. Roadmap (fits evenings, with buffer)
| Phase | Date | Scope |
|---|---|---|
| 0 | now – 14 Dec | App skeleton (done), pipeline on 10 h (Gate 0), agreement drafted |
| 1 — Yalda beta | 21 Dec | **One story (Rostam & Sohrab) + verse of the day**; TestFlight + web player + podcast for her channel |
| 2a | by end Jan | All available stories, downloads, paintings, seals, English summaries |
| 2b — App Store | Nowruz (20 Mar) | Supporter plan, reviewed transcripts + «با استاد بخوان», audiograms, Ask v1 + «پرسش هفته»; submit **3 weeks early** for review |
| 3 | spring–summer | Family tree, thematic journeys, listening circles, kids track, native Android if justified |

## 13. Risks
| Risk | Mitigation |
|---|---|
| Content yield lower than hoped | Gate 0 numbers decide scope; thematic journeys reuse clips |
| Persian ASR errors | Transcripts never shown unreviewed; search tolerant to errors |
| Her time/availability | Review limited to approve/flag; batch weekly; app works with what's approved |
| Her safety / political exposure | Name choice, literary-only content, non-political visuals |
| Sanctions & payments | No sales in Iran; no Iranian payment providers; no sanctioned CDNs |
| Filtering / throttling in Iran | CDN + podcast mirror + small files + offline; web player |
| App Store rejection | Submit 3 weeks early; no external payment links; follow 3.1.1; privacy label "no data collected" |
| Builder time (evenings) | Phases sized to ~6 h/week; Yalda scope reduced to one story |
| Synthetic voice misuse | Off by default, labelled, her kill switch, never for analysis content |

## 14. Success metrics (measured anonymously)
- D7 ≥ 25 %, **D30 ≥ 10 %** (realistic for audio learning; verse ritual is the lever).
- 40 % of new listeners finish their first episode on day 1; 20 % finish a whole story in 14 days.
- ≥ 1 share per 10 weekly listeners.
- ≥ 50 new students for her live classes in year 1.
