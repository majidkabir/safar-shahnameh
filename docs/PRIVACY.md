# Privacy & GDPR record

## Recordings (processing by the builder, Denmark)
- **Data:** recordings of an online class: the teacher's voice, and students' voices and words.
- **Purposes:** (1) publish the teacher's analysis with every student removed; (2) keep the *content* of good
  student questions as anonymous, rewritten question cards ("why did Rostam not recognise Sohrab?"), with no
  voice, name or wording that identifies the student.
- **Lawful basis (same in CONCEPT.md):** teacher: **contract** (Art. 6(1)(b)), the signed agreement on the use of
  her recordings and voice, which a withdrawable consent alone could not support for a published product.
  Students: legitimate interest (Art. 6(1)(f)) for both purposes above; balancing test: published teaching,
  no identifiable data kept, objection window, takedown on request. Notice posted on 10 Dec in the
  class Telegram and sent through every other channel used by the class (WhatsApp group, email list), with a
  30-day objection window ending 9 Jan; the notice names both purposes; no clip from a class that included student questions is shared with
  anyone before then.
- **How students are removed:** the teacher is identified by matching her voice to a 2-minute reference clip
  (not by talk time); every other speaker is cut. Files without a confident voice match, and **every clip that
  answers a student question**, are listed for a human check (`review/` output) before publishing.
- **What goes to Claude (Anthropic, as processor under its commercial API terms, which exclude training on
  API data):** (a) the teacher's own transcript lines, in batches, for labelling; these can contain a student's
  name when she addresses someone, and such lines are labelled "personal" and never published; (b) one at a
  time, the wording of a student line that precedes her analysis, to rewrite it as an anonymous question.
  Student lines are never sent in bulk.
- **Minimisation:** the 16 kHz working audio, speaker embeddings, transcripts and labels are deleted when a file
  finishes processing, **and also when processing fails** (`pipeline.py`, unless `--keep-work` is set for debugging).
- **Retention of raw recordings:** working copies on the server are **deleted 30 days after the teacher has
  approved that file's clips**. The originals stay where they already are, in the teacher's own Telegram
  channel, under her control. No other archive is kept.
- **Never published:** any student voice, name or personal remark.

## App
- No account, no ads, no analytics SDK, no device identifier.
- Optional, opt-in weekly ping with no identifier: `{install week, this week, episodes finished this week}`.
  Counts per install-week cohort give retention curves without tracking anyone. App Store label:
  "Usage Data, not linked to you" (only if opted in).
- Progress stays on the device.
- **Server logs** (Caddy): IP addresses truncated (last octet / last 80 bits removed), kept 7 days, used only
  for aggregate download counts.
- Tips through Apple (StoreKit consumables); the developer receives no personal data.
