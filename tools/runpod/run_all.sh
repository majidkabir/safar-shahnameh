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
pip install -q "torch==2.5.1" "torchaudio==2.5.1" "torchvision==0.20.1" --index-url https://download.pytorch.org/whl/cu124
pip install -q "faster-whisper==1.2.1" "pyannote.audio==3.3.2" anthropic
# Fail in minutes, not hours, if the stack does not import.
python -c "import torch, torchaudio, torchvision, faster_whisper, anthropic; from pyannote.audio import Pipeline; assert torch.cuda.is_available(); print('imports ok', torch.__version__, torchvision.__version__)"
# faster-whisper (CTranslate2) needs the cuDNN that came with torch on its library path.
export LD_LIBRARY_PATH="$(python -c 'import os, nvidia.cudnn, nvidia.cublas; print(os.path.dirname(nvidia.cudnn.__file__)+"/lib:"+os.path.dirname(nvidia.cublas.__file__)+"/lib")'):${LD_LIBRARY_PATH:-}"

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
