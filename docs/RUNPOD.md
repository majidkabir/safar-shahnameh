# Process the 95 recordings on RunPod (one time, ~4–6 h, unattended)

The pod reads `Shahname/` from your Drive, writes results to `Shahname-out/`, and **deletes itself** when done
(or when something fails), so the raw recordings never stay on RunPod and billing stops.
Code it runs: Drive folder `Shahname-tools/` (same as `tools/` in this repo).

## 1. Keys (once)
1. **Hugging Face**: log in at huggingface.co, click **"Agree and access"** on
   https://huggingface.co/pyannote/speaker-diarization-3.1 and https://huggingface.co/pyannote/segmentation-3.0,
   then create a **Read** token at https://huggingface.co/settings/tokens.
2. **Anthropic** API key: https://console.anthropic.com/settings/keys
3. **Drive token**, on your Mac:
   ```sh
   brew install rclone
   rclone authorize "drive"
   ```
   Log in in the browser; copy the JSON it prints (`{"access_token":...}`).

## 2. RunPod (once)
1. https://www.runpod.io → sign up → **Billing** → add $10.
2. **Settings → Secrets** → create three secrets: `HF_TOKEN`, `ANTHROPIC_API_KEY`, `RCLONE_DRIVE_TOKEN` (the JSON).

## 3. Start the pod
**Pods → Deploy** → GPU **RTX 4090** (or RTX A5000) → template **RunPod PyTorch 2.4** →
**Edit Template**:
- Container disk: **60 GB**
- Environment variables:
  | Key | Value |
  |---|---|
  | `HF_TOKEN` | `{{ RUNPOD_SECRET_HF_TOKEN }}` |
  | `ANTHROPIC_API_KEY` | `{{ RUNPOD_SECRET_ANTHROPIC_API_KEY }}` |
  | `RCLONE_DRIVE_TOKEN` | `{{ RUNPOD_SECRET_RCLONE_DRIVE_TOKEN }}` |
- Container start command (paste as one line):
  ```
  bash -c 'curl -fsSL https://rclone.org/install.sh | bash && RCLONE_CONFIG_GDRIVE_TYPE=drive RCLONE_CONFIG_GDRIVE_TOKEN="$RCLONE_DRIVE_TOKEN" rclone copy gdrive:Shahname-tools /workspace/tools && bash /workspace/tools/run_all.sh'
  ```
→ **Deploy On-Demand**. Done: when `Shahname-out/` in Drive has `catalog.json` and `review/yield.txt`, it's finished.

## Cost (estimate)
- GPU: ~4–6 h × ~$0.69/h ≈ **$3–5**.
- Claude API (labelling ~95 h of transcript lines + titles): roughly **$40–80**, most of it output tokens.
