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
- **Minimisation:** speaker embeddings, student audio segments and student transcript lines are deleted when
  a file finishes processing, **and also when processing of a file fails**. Only the wording of a student question is sent to Claude (Anthropic, as
  processor under its commercial terms) to rewrite it neutrally; names are removed.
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
