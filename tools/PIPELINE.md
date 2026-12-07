# Shahnameh class recordings → clean clips

Removes students (voices + names), classroom talk, fillers and long pauses, and keeps only
the teacher's Shahnameh analysis as clean clips, tagged by story and characters.
It only makes a voice-training dataset if you pass `--tts-dataset` (only if the agreement with her allows a cloned voice).

## Output (in `~/shahname/out`)

| Path | What it is |
|---|---|
| `clips/*.m4a` | clean analysis clips |
| `clips.jsonl` | one line per clip: story, characters, text, rewritten student question (if any), source file + time |
| `review/` | `coverage.tsv` (Gate 0 matrix), `yield.txt`, `question_clips.tsv` and `files_without_voice_match.txt` to check by hand |
| `work/<file>/clips.json` | finished marker; all intermediate files with student data are deleted (keep them with `--keep-work`) |

## 1. Install (once)

```bash
scp -r shahname-pipeline you@YOUR_SERVER:~/
ssh you@YOUR_SERVER
cd ~/shahname-pipeline && bash setup.sh
```

## 2. Connect Google Drive (once, read-only)

On the server:

```bash
rclone config
```

Answer: `n` → name `gdrive` → storage `drive` → client_id/secret: Enter → scope `2` (drive.readonly)
→ service account: Enter → advanced config: `n` → **"Use web browser to automatically authenticate?": `n`**.

It prints a command like `rclone authorize "drive" "eyJ..."`. On your Mac run:

```bash
brew install rclone
rclone authorize "drive" "eyJ..."      # paste the exact command it printed
```

Log in in the browser, copy the token it prints back into the server prompt → shared drive: `n` → `y` → `q`.

Then pull the files:

```bash
mkdir -p ~/shahname/audio
rclone copy "gdrive:Shahname" ~/shahname/audio --progress
```

## 3. Keys (once)

1. Hugging Face (for speaker separation):
   - log in at huggingface.co and click **"Agree and access"** on both
     https://huggingface.co/pyannote/speaker-diarization-3.1 and
     https://huggingface.co/pyannote/segmentation-3.0
   - create a **Read** token at https://huggingface.co/settings/tokens
2. Anthropic: create an API key at https://console.anthropic.com/settings/keys

```bash
cat >> ~/.bashrc <<'EOF'
export HF_TOKEN=hf_xxx
export ANTHROPIC_API_KEY=sk-ant-xxx
EOF
source ~/.bashrc
```

## 4. Reference clip of her voice

Cut ~2 minutes where **only she** speaks (no students, no music) into `~/shahname/teacher.m4a`, e.g.:

```bash
ffmpeg -i ~/shahname/audio/"۵۳ 4.m4a" -ss 00:05:00 -t 120 ~/shahname/teacher.m4a
```

Every run below uses `--teacher-ref ~/shahname/teacher.m4a`: the teacher is found by voice match,
each speaking turn is checked against her voice, and anything else is cut.

## 5. Test on ONE file first

```bash
cd ~/shahname-pipeline && . .venv/bin/activate
time python pipeline.py --in ~/shahname/audio --out ~/shahname/out --teacher-ref ~/shahname/teacher.m4a --only "۵۳ 4.m4a"
```

The `time` result tells you how long the full archive will take on this server's CPU.
Listen to `~/shahname/out/clips/` and send me a couple of clips + `clips.jsonl` to check.

## 6. Run everything

```bash
tmux new -s shahname
cd ~/shahname-pipeline && . .venv/bin/activate
python pipeline.py --in ~/shahname/audio --out ~/shahname/out --teacher-ref ~/shahname/teacher.m4a 2>&1 | tee run.log
# detach: Ctrl-b then d   ·   come back: tmux attach -t shahname
```

Safe to stop and restart at any time: finished stages are skipped.

### Too slow on CPU?

Rent one RTX 4090 on RunPod for a few hours, run steps 1–3 there and add `--device cuda`.
Then copy `out/` back to your server:

```bash
rsync -av root@RUNPOD_IP:~/shahname/out/ ~/shahname/out/
```
