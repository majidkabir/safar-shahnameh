# سفر شاهنامه — Safar-e Shahnameh

An iOS app that takes you through the whole Shahnameh, story by story, guided by one teacher's voice:
100 hours of her class analyses, cleaned and re-cut into short episodes.

Product concept: [docs/CONCEPT.md](docs/CONCEPT.md)

## What's in the app

- **سفر (Journey)**: the Shahnameh as an illuminated path through three eras; 21 stories, each with episodes.
- **Player**: episode = queue of clean clips; speed, sleep timer, ±15 s, lock-screen controls, resume.
- **امروز (Today)**: verse of the day, 8:00 notification, gilded share card, calm "days this week" count.
- **چهره‌ها (Characters)**: 20 characters with relations and the stories they appear in.

Full RTL Persian UI, Nastaliq titles, light and dark ("night in the coffee house") themes.

## Content pipeline (`tools/`)

1. `tools/pipeline.py` (see [tools/PIPELINE.md](tools/PIPELINE.md)) turns raw class recordings into clean
   clips: removes students' voices and names, classroom talk, fillers and long pauses, and tags each clip
   with story and characters.
2. `tools/build_catalog.py` groups the clips into ~8-minute episodes per story and writes `catalog.json`.
3. The app ships with `Safar/Resources/catalog.json` and can load a newer one from the server
   (`Catalog.remoteURL`).

## Build

```sh
brew install xcodegen
xcodegen generate
open Safar.xcodeproj
```

Demo data for screenshots: launch with `-demo YES -screen journey|story|player|today|heroes|hero`.

CI: every push to `main` builds the app (log on the `ci-logs` branch). Pushing a `ui/*` branch
publishes simulator screenshots, light, dark and large text, to the `screenshots` branch.
