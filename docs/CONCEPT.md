# سفر شاهنامه — Product concept (v1)

## 1. The one-line idea
A beautiful daily companion that takes you through the whole Shahnameh, story by story,
**guided by one real teacher's voice** — 100 hours of her class analyses, cleaned and re-cut
into short episodes — wrapped in a ritual (one verse every morning), a map you travel,
and a cast of characters you come to know.

> Not "an app with Shahnameh content". A teacher in your pocket who walks with you from
> Kiumars to Yazdgerd, ten minutes a day.

## 2. Who it is for
| Segment | Size / reach | What they want | What we give them |
|---|---|---|---|
| Persian speakers in the diaspora (≈4–5 M) | iPhone-heavy, pay for apps | Stay connected to heritage; give it to their kids | Guided journey, family listening, share cards |
| Literature lovers inside Iran | Android-heavy, unstable internet | Real analysis, not just the text | Offline episodes, small files, Telegram sharing |
| Her existing class & Telegram audience | Warm, already trusts her | Her classes in a better form | The archive organised, searchable, continued |
| Parents | Bedtime, car rides | Stories their children can hear | "قصهٔ شب" kids track (phase 3) |

**Beachhead:** her Telegram channel + diaspora iPhone users. They trust the voice already.

## 3. Why this wins (differentiation)
- **Existing Shahnameh apps are text readers** (full verses + search). English audiobooks exist
  (Davis; Rahmanian/Coppola) but nobody offers *guided Persian analysis in one consistent voice*.
- **The moat is the 100 hours + her personality.** Nobody can copy that content.
- **Ritual + journey mechanics** (verse of the day, map, streak) turn a 1,000-year-old epic into
  ten minutes a day, the way Duolingo turned grammar into a habit — but calm, not gamey.

## 4. The experience

### 4.1 The Journey map (home)
- The Shahnameh drawn as one illuminated path through **three books**: mythical, heroic, historical.
  21 stories are stops (medallions) on a dotted gold road.
- Progress rings on every stop; a pulsing marker shows "you are here".
- **Milestone seals** (مُهر) instead of noisy badges: e.g. «از هفت‌خوان گذشتی», «سوگ سیاوش»,
  shown on a «طومار سفر» (journey scroll) the listener can share.
- "Continue" card always one tap away.

### 4.2 Episodes in her voice
- Pipeline (already built, `tools/`) removes students' voices & names, class logistics, fillers and
  long pauses; tags every clip with story + characters; rewrites student questions as neutral prompts.
- Clips are grouped into **5–10 minute episodes** per story, titled by Claude, **reviewed by her**.
- Where a clip answers a student's question, the question appears as a card above the player
  ("چرا رستم سهراب را نشناخت؟") — the classroom dialogue survives without any student.
- **Synced transcript**: word timestamps from the pipeline highlight the text as she speaks
  (accessibility, Persian learners, skim-before-listen).
- Real player: offline download, speed, sleep timer (incl. "end of episode"), lock-screen, CarPlay later.

### 4.3 بیت روز — the daily ritual
- One couplet every morning at 8:00 (notification), with **her 60–90 s explanation**.
- Verses cycle through every story, so the morning verse also advertises the journey.
- Share as a gilded card (done) and as a **15–30 s audiogram video** (verse + her voice + waveform)
  for Instagram Stories / WhatsApp / Telegram — every share is an ad in her voice.

### 4.4 Characters & family tree
- 20+ character cards (Rostam, Zal, Simorgh, Sohrab, Siavash…), each with relations and every story
  they appear in.
- Interactive **family tree**: Sam → Zal → Rostam → Sohrab; Kavus → Siavash → Kaykhosrow ← Afrasiab.
  Tap a node → her clips about that person.

### 4.5 «از استاد بپرس» — Ask the teacher
- Ask anything; the answer is **her real clips**, found by semantic search over the transcripts,
  played back with "from: Rostam & Sohrab, episode 3".
- Claude writes only a one-line bridge; if voiced in synthetic speech it is **always labelled**
  «صدای ساخته‌شده» — her real words are never invented.
- If nothing in her archive answers it: say so honestly, suggest the nearest story.

### 4.6 Seasons of the Persian calendar
- **Yalda (30 Azar ≈ 21 Dec)**: families traditionally read Hafez and Shahnameh. Launch with a
  «شب یلدا» special: one curated hour + a family listening mode.
- **Nowruz** → Jamshid; **Sadeh** → Hushang and the discovery of fire; **25 Ordibehesht** (Ferdowsi Day)
  → a "finish the journey" challenge.
- These dates drive press, social posts and re-engagement without spammy notifications.

### 4.7 Family & kids (phase 3)
- «قصهٔ شب»: short retellings for children. Requires new content: either she records them, or her
  cloned voice reads scripts she approves — labelled as such.
- Family sharing: one purchase, everyone's progress.

## 5. Look, sound, feel
- **Persian miniature & coffee-house painting** aesthetic: lapis, gold, vermilion, turquoise on
  parchment; eight-pointed stars (شمسه); gilded double rules like manuscript margins.
- **Nastaliq** for titles and verses, clean Naskh/SF Arabic for reading; full RTL.
- **Sound**: a 2-second tombak/daf motif opens each episode; otherwise silence — her voice is the music.
- Calm, not gamified: no confetti, no leaderboards, no loss-aversion guilt. Streak is gentle
  ("one episode keeps the chain").
- Dark mode = "night in the coffee house": deep lapis, candle-gold text.

## 6. Content strategy for the 100 hours
| Layer | Source | Est. size |
|---|---|---|
| Story episodes | Cleaned analysis clips, grouped per story | ~60–70 h after cleanup |
| Verse explanations | Clips where she explains a single couplet | 300+ verses |
| Q&A index | All clips + transcripts + rewritten questions | whole archive |
| Character notes | Clips tagged per character | 20–40 per hero |
- Gaps (stories she never covered) are shown honestly as «به‌زودی» and become her **next class topics**.
- She reviews every episode title and can hide any clip: a simple review screen (web) on the server.

## 7. Business & sustainability
- **Free:** the first book (mythical era), verse of the day, characters, sharing.
- **«همراه سفر»** (supporter): full journey + downloads + Ask the teacher —
  ≈ €3.99/month or €29/year, family sharing on. Inside Iran (Android) a one-time price via Cafe Bazaar.
- **Her classes:** an in-app «کلاس‌های زنده» card to join her next online course — the app becomes
  her funnel; she earns directly.
- Costs stay tiny: audio on the existing Hetzner server (+ a CDN for Iran), Claude API only for Ask
  (~€0.01 per question, cached), no GPU unless the synthetic voice is used.

## 8. Growth
1. Launch to her Telegram channel (warm audience, Telegram is the main channel inside Iran).
2. Audiogram shares from verse of the day and episodes.
3. Yalda launch moment → diaspora media (BBC Persian, Radio Farda, Iran International culture desks,
   Persian podcasts) — "a teacher's 100 hours of Shahnameh, now an app".
4. Persian schools & cultural associations abroad (weekend schools) — family plan.
5. App Store search: «شاهنامه» in the name; good screenshots; ratings prompt after a finished story.

## 9. Trust, ethics, privacy
- Her explicit consent; her name and photo credited as «راوی» on every screen she speaks.
- **No student voice, name or personal remark** ever ships — automated removal + her review.
- Synthetic voice: only for short bridges/kids track, always labelled, never presented as her words,
  and she can switch it off.
- No account required; progress stays on the device (optional iCloud sync). No ads, no tracking SDKs.

## 10. Accessibility & inclusion
- Synced transcripts for deaf / hard-of-hearing users and learners.
- Dynamic Type, VoiceOver labels in Persian, high-contrast mode.
- Small audio files (AAC 48 kbps mono) for slow and filtered connections; full offline mode.
- Android version (phase 2) — most users inside Iran are on Android.

## 11. Technical architecture
```
Telegram export → Google Drive → Hetzner server
  pipeline.py: Whisper (fa) → pyannote → Claude labels → clean clips + transcripts + TTS dataset
  build_catalog.py: clips → episodes → catalog.json   (her review screen edits it)
  Caddy: /catalog.json, /clips/*.m4a  (+ CDN)
  /ask: embeddings search over transcripts + Claude bridge (cached)
iOS app (SwiftUI): bundled catalog → remote catalog; AVPlayer queue; offline downloads;
  local notifications; ImageRenderer share cards; no accounts.
```

## 12. Roadmap
| Phase | When | Scope |
|---|---|---|
| 0 | now | Pipeline on server; app skeleton (map, story, player, verse of day, characters, share card) |
| 1 — Yalda beta | ~2 weeks | First 6 stories with real episodes; TestFlight to her Telegram core group |
| 2 — App Store | ~6 weeks | All stories, downloads, synced transcripts, audiogram share, supporter plan |
| 3 | spring (Nowruz) | Ask the teacher, family tree, Android, kids track |

## 13. Risks
| Risk | Mitigation |
|---|---|
| Transcription errors in Persian | Claude cleanup pass + she reviews titles/transcripts of published episodes |
| Class audio quality varies | Denoise + loudness normalisation; worst clips skipped |
| Iran access (App Store, filtering) | Android/Cafe Bazaar, small offline files, CDN option |
| Her time is limited | Review screen designed for 10 min/day; batch approve |
| Synthetic voice misuse | Labelled, limited to bridges, her kill switch |

## 14. Success metrics
- First story finished by 40 % of new users within 7 days.
- D30 retention ≥ 25 % (verse-of-day ritual).
- ≥ 1 share per 10 weekly active users.
- Her class sign-ups from the app.
