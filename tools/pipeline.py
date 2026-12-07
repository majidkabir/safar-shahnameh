#!/usr/bin/env python3
"""
Shahnameh class-recording cleanup pipeline.

For every audio file in --in:
  1. normalize   -> 16 kHz mono wav
  2. transcribe  -> Persian words with timestamps (faster-whisper large-v3)
  3. diarize     -> who speaks when (pyannote 3.1); teacher = speaker with most talk time
  4. label       -> Claude marks each teacher utterance: analysis / classroom / personal,
                    flags student names, tags story + characters, rewrites student questions
  5. clips       -> clean standalone clips of the teacher's analysis only
                    (student voices, names, fillers and long pauses removed, loudness normalized)
  6. tts dataset -> short clean teacher-only segments + text, for training her voice model later

Every stage is cached per file under OUT/work/<name>/, so the run can be stopped and resumed.

Usage:
  python pipeline.py --in ~/shahname/audio --out ~/shahname/out --device cpu
  python pipeline.py --in ... --out ... --device cuda        # on a rented GPU
  python pipeline.py --in ... --out ... --only 'New Recording 3.m4a'
"""
import argparse
import json
import os
import re
import subprocess
import sys
import time
from pathlib import Path

AUDIO_EXT = {".m4a", ".ogg", ".oga", ".opus", ".mp3", ".wav", ".aac", ".flac", ".webm", ".mp4"}
FILLERS = {"اِ", "اه", "ام", "اوم", "ممم", "مم", "هوم", "اِم", "آه"}
CLAUDE_MODEL = os.environ.get("CLAUDE_MODEL", "claude-sonnet-5-5")

# ---------------------------------------------------------------- helpers

def log(*a):
    print(time.strftime("%H:%M:%S"), *a, flush=True)


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(f"command failed: {' '.join(cmd[:6])}...\n{r.stderr[-2000:]}")
    return r


def load_json(p):
    return json.loads(Path(p).read_text(encoding="utf-8"))


def save_json(p, obj):
    tmp = Path(str(p) + ".tmp")
    tmp.write_text(json.dumps(obj, ensure_ascii=False, indent=1), encoding="utf-8")
    tmp.replace(p)


def safe_name(s):
    return re.sub(r"[^\w\-. ]", "_", s).strip().replace(" ", "_")

# ---------------------------------------------------------------- 1. normalize

def stage_normalize(src, work):
    wav = work / "audio16k.wav"
    if not wav.exists():
        log("  normalize")
        run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(src),
             "-ac", "1", "-ar", "16000", "-c:a", "pcm_s16le", str(wav)])
    return wav

# ---------------------------------------------------------------- 2. transcribe

_whisper = None

def stage_transcribe(wav, work, device):
    out = work / "words.json"
    if out.exists():
        return load_json(out)
    global _whisper
    if _whisper is None:
        from faster_whisper import WhisperModel
        compute = "float16" if device == "cuda" else "int8"
        _whisper = WhisperModel("large-v3", device=device, compute_type=compute,
                                cpu_threads=os.cpu_count() or 4)
    log("  transcribe (this is the slow step)")
    segs, _info = _whisper.transcribe(str(wav), language="fa", beam_size=5,
                                      vad_filter=True, word_timestamps=True,
                                      condition_on_previous_text=False)
    words = []
    for s in segs:
        for w in (s.words or []):
            t = w.word.strip()
            if t:
                words.append({"s": round(w.start, 3), "e": round(w.end, 3), "w": t})
    save_json(out, words)
    return words

# ---------------------------------------------------------------- 3. diarize

_diar = None

def stage_diarize(wav, work, device):
    out = work / "turns.json"
    if out.exists():
        return load_json(out)
    global _diar
    if _diar is None:
        import torch
        from pyannote.audio import Pipeline
        tok = os.environ.get("HF_TOKEN")
        if not tok:
            sys.exit("HF_TOKEN is not set (see README step 3)")
        _diar = Pipeline.from_pretrained("pyannote/speaker-diarization-3.1", use_auth_token=tok)
        _diar.to(torch.device(device))
    log("  diarize")
    d = _diar(str(wav))
    turns = [{"s": round(t.start, 3), "e": round(t.end, 3), "spk": spk}
             for t, _, spk in d.itertracks(yield_label=True)]
    save_json(out, turns)
    return turns


def build_utterances(words, turns):
    """Give every word a speaker, then group words into utterances."""
    talk = {}
    for t in turns:
        talk[t["spk"]] = talk.get(t["spk"], 0) + t["e"] - t["s"]
    teacher = max(talk, key=talk.get) if talk else None

    def speaker_at(s, e):
        best, ov = None, 0.0
        for t in turns:
            o = min(e, t["e"]) - max(s, t["s"])
            if o > ov:
                best, ov = t["spk"], o
        if best is None:  # word fell in a gap: take the nearest turn
            mid = (s + e) / 2
            near = min(turns, key=lambda t: min(abs(mid - t["s"]), abs(mid - t["e"])), default=None)
            best = near["spk"] if near else teacher
        return best

    utts, cur = [], None
    for w in words:
        spk = speaker_at(w["s"], w["e"])
        role = "T" if spk == teacher else "S"
        new = (cur is None or cur["role"] != role or w["s"] - cur["e"] > 1.5
               or (cur["text"].endswith((".", "؟", "?", "!")) and cur["e"] - cur["s"] > 6)
               or cur["e"] - cur["s"] > 25)
        if new:
            cur = {"id": len(utts), "role": role, "s": w["s"], "e": w["e"], "text": w["w"], "words": [w]}
            utts.append(cur)
        else:
            cur["e"] = w["e"]
            cur["text"] += " " + w["w"]
            cur["words"].append(w)
    return utts

# ---------------------------------------------------------------- 4. label with Claude

LABEL_PROMPT = """You are cleaning transcripts of an online Persian class where one teacher analyses the Shahnameh.
Lines marked T are the teacher, lines marked S are students. Transcripts are automatic and may contain errors.

For EVERY line return one JSON object:
- "id": the line id
- "label": "analysis" (teacher explaining/analysing Shahnameh, its stories, characters, verses, meaning, history)
           "classroom" (logistics, greetings, "can you hear me", attendance, technical issues, homework admin, small talk)
           "personal"  (talking to or about a specific student, answering a student by name, private matters)
           For S lines use "question" if the student asks a real content question about the Shahnameh, otherwise "classroom".
- "names": true if the line contains a student's or other private person's name (NOT Shahnameh characters or poets/scholars)
- "story": short Persian name of the Shahnameh story being discussed (e.g. "رستم و سهراب"), or "" if unclear
- "characters": list of Shahnameh characters mentioned, in Persian
- "question": ONLY for S lines labelled "question": the student's question rewritten as one clear, neutral Persian
              question with no names, e.g. "چرا رستم سهراب را نشناخت؟". Otherwise omit.

Reply with ONLY a JSON array, no other text.

Lines:
"""


def stage_label(utts, work, chunk=100):
    out = work / "labels.json"
    labels = load_json(out) if out.exists() else {}
    import anthropic
    client = None
    for i in range(0, len(utts), chunk):
        part = utts[i:i + chunk]
        if all(str(u["id"]) in labels for u in part):
            continue
        if client is None:
            client = anthropic.Anthropic()
        log(f"  label lines {i}-{i + len(part) - 1} of {len(utts)}")
        body = "\n".join(f'{u["id"]} [{u["role"]}] {u["text"]}' for u in part)
        for attempt in range(4):
            try:
                msg = client.messages.create(model=CLAUDE_MODEL, max_tokens=16000,
                                             messages=[{"role": "user", "content": LABEL_PROMPT + body}])
                txt = "".join(b.text for b in msg.content if b.type == "text").strip()
                txt = txt[txt.find("["): txt.rfind("]") + 1]
                for item in json.loads(txt):
                    labels[str(item["id"])] = item
                break
            except Exception as ex:  # bad JSON or API hiccup: retry
                log(f"    retry {attempt + 1}: {ex}")
                time.sleep(5 * (attempt + 1))
        save_json(out, labels)
    return labels

# ---------------------------------------------------------------- 5. clips

def keep_intervals(utt_list, pad=0.12, join_gap=0.6):
    """Teacher-word intervals without fillers; long pauses shrink to nothing."""
    iv = []
    for u in utt_list:
        for w in u["words"]:
            if w["w"].strip("‌.،؟?!") in FILLERS:
                continue
            s, e = max(0.0, w["s"] - pad), w["e"] + pad
            if iv and s - iv[-1][1] <= join_gap:
                iv[-1][1] = max(iv[-1][1], e)
            else:
                iv.append([s, e])
    return iv


def cut_audio(src_wav, intervals, dst, sr=None, codec="aac"):
    sel = "+".join(f"between(t,{s:.3f},{e:.3f})" for s, e in intervals)
    af = (f"aselect='{sel}',asetpts=N/SR/TB,afftdn=nf=-25,"
          f"loudnorm=I=-16:TP=-1.5:LRA=11")
    cmd = ["ffmpeg", "-y", "-loglevel", "error", "-i", str(src_wav), "-af", af, "-ac", "1"]
    if sr:
        cmd += ["-ar", str(sr)]
    cmd += (["-c:a", "aac", "-b:a", "64k"] if codec == "aac" else ["-c:a", "pcm_s16le"])
    cmd.append(str(dst))
    run(cmd)


def stage_clips(src_name, wav, utts, labels, out_dir, min_len=8, max_len=240):
    clips_dir = out_dir / "clips"
    clips_dir.mkdir(parents=True, exist_ok=True)
    base = safe_name(Path(src_name).stem)
    lab = lambda u: labels.get(str(u["id"]), {})

    groups, cur, pending_q = [], None, None
    for u in utts:
        L = lab(u)
        if u["role"] == "S":
            if L.get("label") == "question" and L.get("question"):
                pending_q = L["question"]
            if cur:  # a student spoke: close the current clip
                groups.append(cur); cur = None
            continue
        good = L.get("label") == "analysis" and not L.get("names")
        if not good:
            if cur:
                groups.append(cur); cur = None
            continue
        story = L.get("story", "")
        if cur and (cur["story"] and story and story != cur["story"] or u["e"] - cur["s"] > max_len):
            groups.append(cur); cur = None
        if cur is None:
            cur = {"s": u["s"], "utts": [], "story": story, "chars": set(), "question": pending_q}
            pending_q = None
        cur["utts"].append(u)
        cur["story"] = cur["story"] or story
        cur["chars"].update(L.get("characters") or [])
    if cur:
        groups.append(cur)

    index = []
    for n, g in enumerate(groups):
        iv = keep_intervals(g["utts"])
        dur = sum(e - s for s, e in iv)
        if dur < min_len:
            continue
        name = f"{base}__{n:03d}.m4a"
        dst = clips_dir / name
        if not dst.exists():
            cut_audio(wav, iv, dst)
        index.append({
            "clip": f"clips/{name}", "source": src_name,
            "start": round(g["utts"][0]["s"], 2), "end": round(g["utts"][-1]["e"], 2),
            "duration": round(dur, 1), "story": g["story"], "characters": sorted(g["chars"]),
            "intro_question": g["question"],
            "text": " ".join(w["w"] for u in g["utts"] for w in u["words"]
                             if w["w"].strip("‌.،؟?!") not in FILLERS),
        })
    return index

# ---------------------------------------------------------------- 6. TTS dataset

def stage_tts(src_name, wav, utts, labels, out_dir):
    ds = out_dir / "tts_dataset" / "wavs"
    ds.mkdir(parents=True, exist_ok=True)
    base = safe_name(Path(src_name).stem)
    rows = []
    for u in utts:
        L = labels.get(str(u["id"]), {})
        if u["role"] != "T" or L.get("names") or L.get("label") == "personal":
            continue
        dur = u["e"] - u["s"]
        if not 3 <= dur <= 15:
            continue
        name = f"{base}__{u['id']:05d}"
        dst = ds / f"{name}.wav"
        if not dst.exists():
            cut_audio(wav, [[max(0, u["s"] - 0.1), u["e"] + 0.15]], dst, sr=24000, codec="wav")
        rows.append(f"{name}|{u['text']}")
    return rows

# ---------------------------------------------------------------- main

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--in", dest="inp", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--device", default="cpu", choices=["cpu", "cuda"])
    ap.add_argument("--only", default=None, help="process just this one file name")
    ap.add_argument("--stop-after", default=None, choices=["transcribe", "diarize", "label"])
    a = ap.parse_args()

    inp, out = Path(a.inp).expanduser(), Path(a.out).expanduser()
    files = sorted(p for p in inp.rglob("*") if p.suffix.lower() in AUDIO_EXT)
    if a.only:
        files = [p for p in files if p.name == a.only]
    log(f"{len(files)} audio files")

    all_clips, all_tts = [], []
    for i, src in enumerate(files, 1):
        log(f"[{i}/{len(files)}] {src.name}")
        work = out / "work" / safe_name(str(src.relative_to(inp)))
        work.mkdir(parents=True, exist_ok=True)
        try:
            wav = stage_normalize(src, work)
            words = stage_transcribe(wav, work, a.device)
            if a.stop_after == "transcribe":
                continue
            turns = stage_diarize(wav, work, a.device)
            utts = build_utterances(words, turns)
            save_json(work / "utterances.json", utts)
            if a.stop_after == "diarize":
                continue
            labels = stage_label(utts, work)
            if a.stop_after == "label":
                continue
            all_clips += stage_clips(src.name, wav, utts, labels, out)
            all_tts += stage_tts(src.name, wav, utts, labels, out)
        except Exception as ex:
            log(f"  FAILED: {ex}")

    if all_clips:
        with open(out / "clips.jsonl", "w", encoding="utf-8") as f:
            for c in all_clips:
                f.write(json.dumps(c, ensure_ascii=False) + "\n")
        (out / "tts_dataset" / "metadata.csv").write_text("\n".join(all_tts) + "\n", encoding="utf-8")
        mins = sum(c["duration"] for c in all_clips) / 60
        log(f"done: {len(all_clips)} clips ({mins:.0f} min of clean analysis), "
            f"{len(all_tts)} voice-training segments")


if __name__ == "__main__":
    main()
