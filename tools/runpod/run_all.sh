#!/usr/bin/env bash
# Runs the whole Shahnameh processing on one RunPod GPU pod, then deletes the pod.
#
# Pod env (RunPod secrets): HF_TOKEN, ANTHROPIC_API_KEY, RCLONE_DRIVE_TOKEN (from `rclone authorize "drive"`).
# Reads  Google Drive: Shahname/          (the recordings)
# Writes Google Drive: Shahname-out/      (clips, episodes, catalog.json, review/)
# Nothing with student audio leaves the pod: the pipeline deletes it, and the pod is removed at the end.
set -euo pipefail
: "${HF_TOKEN:?set HF_TOKEN}" "${ANTHROPIC_API_KEY:?set ANTHROPIC_API_KEY}" "${RCLONE_DRIVE_TOKEN:?set RCLONE_DRIVE_TOKEN}"
: "${RCLONE_CLIENT_ID:?set RCLONE_CLIENT_ID}" "${RCLONE_CLIENT_SECRET:?set RCLONE_CLIENT_SECRET}"  # own Google OAuth client

T=/workspace/tools
W=/workspace/shahname
mkdir -p "$W/audio" "$W/out"
exec > >(tee -a "$W/run.log") 2>&1
echo "== $(date -u) start"

# On any failure: save the log to Drive and delete the pod (no restart loop, no idle billing).
finish() {
  rclone copy "$W/run.log" "gdrive:Shahname-out" 2>/dev/null || true
  if [ -n "${RUNPOD_POD_ID:-}" ] && command -v runpodctl >/dev/null; then runpodctl remove pod "$RUNPOD_POD_ID"; fi
}
trap 'echo "== FAILED at line $LINENO"; finish' ERR

apt-get update -qq && apt-get install -y -qq ffmpeg >/dev/null
command -v rclone >/dev/null || curl -fsSL https://rclone.org/install.sh | bash >/dev/null
export RCLONE_CONFIG_GDRIVE_TYPE=drive RCLONE_CONFIG_GDRIVE_SCOPE=drive RCLONE_CONFIG_GDRIVE_TOKEN="$RCLONE_DRIVE_TOKEN" \
       RCLONE_CONFIG_GDRIVE_CLIENT_ID="$RCLONE_CLIENT_ID" RCLONE_CONFIG_GDRIVE_CLIENT_SECRET="$RCLONE_CLIENT_SECRET"

pip install -q --upgrade pip
# Exact, pre-resolved versions: a loose install pulled torch 2.15 and pyannote-core 6 and broke the run.
pip install -q -r "$T/requirements-gpu.txt"
# faster-whisper (CTranslate2) needs the cuDNN that came with torch on its library path.
export LD_LIBRARY_PATH="$(python -c 'import os, nvidia.cudnn, nvidia.cublas; print(os.path.dirname(nvidia.cudnn.__file__)+"/lib:"+os.path.dirname(nvidia.cublas.__file__)+"/lib")'):${LD_LIBRARY_PATH:-}"

echo "== smoke test: both models on the GPU (fails in minutes, not hours)"
python - <<'PY'
import os, numpy as np, torch
assert torch.cuda.is_available(), "no CUDA"
from faster_whisper import WhisperModel
m = WhisperModel("tiny", device="cuda", compute_type="float16")
list(m.transcribe(np.zeros(16000, dtype=np.float32), language="fa")[0])
from pyannote.audio import Pipeline
p = Pipeline.from_pretrained("pyannote/speaker-diarization-3.1", use_auth_token=os.environ["HF_TOKEN"])
p.to(torch.device("cuda"))
p({"waveform": torch.randn(1, 16000 * 5) * 0.01, "sample_rate": 16000})
print("smoke ok", torch.__version__, torch.cuda.get_device_name(0))
PY

echo "== download recordings"
rclone copy "gdrive:Shahname" "$W/audio" --transfers 8 --stats 60s
FIRST="$(ls "$W/audio" | sort | head -1)"

echo "== pipeline (GPU)"
python "$T/pipeline.py" --in "$W/audio" --out "$W/out" --device cuda --auto-ref "$FIRST"

echo "== episodes, titles, podcast feed (private preview: all stories)"
python "$T/build_catalog.py" --clips "$W/out/clips.jsonl" --catalog "$T/catalog.json" \
  --audio-base "https://REPLACE-WITH-SITE/" --out "$W/out/site/catalog.json" --review-dir "$W/out/review" \
  --clips-dir "$W/out/clips" --episode-audio "$W/out/episodes" --title

echo "== upload results"
rclone copy "$W/out" "gdrive:Shahname-out" --exclude "work/**" --transfers 8 --stats 60s
rclone copy "$W/run.log" "gdrive:Shahname-out"
cat "$W/out/review/yield.txt" || true
echo "== $(date -u) done"

# Remove the pod (and its disk with the raw recordings) so nothing stays behind and billing stops.
finish
