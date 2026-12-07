# Runbook

## Process new recordings
1. Export from Telegram Desktop (voice + audio, JSON) → upload to Drive folder `Shahname`.
2. On the server: `rclone copy "gdrive:Shahname" ~/shahname/audio`
3. `cd ~/safar-shahnameh/tools && . .venv/bin/activate && python pipeline.py --in ~/shahname/audio --out ~/shahname/out`
4. Teacher reviews on the review page (approve titles / flag clips).
5. She clears stories on the review page → `~/shahname/approved.json` (list of story ids).
   `python build_catalog.py --clips ~/shahname/out/clips.jsonl --catalog ../Safar/Resources/catalog.json --approved ~/shahname/approved.json --review-dir ~/shahname/review --audio-base https://HOST/ --out ~/site/catalog.json --clips-dir ~/shahname/out/clips --episode-audio ~/shahname/episodes --rss ~/site/feed.xml --site https://HOST --email EMAIL`
6. Copy **only the files the catalog references** (nothing uncleared reaches the site):
   `rsync -a --files-from=~/site/published_files.txt ~/shahname/out/ ~/site/` (clips/) and
   `rsync -a --files-from=~/site/published_files.txt ~/shahname/ ~/site/` (episodes/). Caddy serves `~/site`.
   Working copies older than 30 days after approval: `find ~/shahname/out/work -mtime +30 -name clips.json -delete` (cron, weekly).
7. Verse of the day to Telegram (cron, 08:00 Tehran): `python tools/post_verse.py --catalog ~/site/catalog.json --channel @CHANNEL --site-dir ~/site`

## App release
- Push to `main`: CI builds. Push `ui/*`: screenshots on the `screenshots` branch.
- TestFlight: Actions → TestFlight (needs the four ASC secrets, see TESTFLIGHT.md).

## If something breaks
| Symptom | Check |
|---|---|
| App shows no new episodes | `curl https://HOST/catalog.json` returns 200 and a higher `version` |
| Audio fails in Iran | Run the Gate 1 test again; switch `audioBase` to the CDN/podcast mirror |
| Pipeline crashes on a file | `work/<file>/` holds the stage it reached; rerun with `--only` |
