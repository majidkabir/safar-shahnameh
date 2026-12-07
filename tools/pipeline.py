#!/usr/bin/env python3
"""
Shahnameh class-recording cleanup pipeline.

For every audio file in --in:
  1. normalize   -> 16 kHz mono wav
  2. transcribe  -> Persian words with timestamps (faster-whisper large-v3)
  3. diarize     -> who speaks when (pyannote 3.1); teacher = speaker matching --teacher-ref
  4. label       -> Claude marks each teacher utterance: analysis / classroom / personal,
                    flags student names, tags story + characters, rewrites student questions
  5. clips       -> clean standalone clips of the teacher's analysis only
                    (student voices, names, fillers and long pauses removed, loudness normalized)
  6. tts dataset -> (only with --tts-dataset) teacher-only segments + text for a voice model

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
# Hesitation sounds only. «آه»/«اه» are left alone: they appear in verse ("آه" as a sigh) and readings.
FILLERS = {"اِ", "ام", "اوم", "ممم", "مم", "هوم", "اِم"}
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

# Voice-match threshold; calibrate on hand-labelled audio with --teacher-threshold (student leak must be 0).
TEACHER_THRESHOLD = 0.45
_diar = None
_ref_emb = None
_turn_inf = None


def _cos(a, b):
    import numpy as np
    a, b = np.asarray(a, dtype=float).ravel(), np.asarray(b, dtype=float).ravel()
    return float(a @ b / (np.linalg.norm(a) * np.linalg.norm(b) + 1e-9))


def load_reference(ref_path, work_root, device):
    """Embedding of a ~2 minute clip of ONLY the teacher's voice (--teacher-ref)."""
    global _ref_emb, _turn_inf
    if _ref_emb is not None or not ref_path:
        return _ref_emb
    import torch
    from pyannote.audio import Inference, Model
    wav = work_root / "teacher_ref16k.wav"
    run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(ref_path), "-ac", "1", "-ar", "16000", str(wav)])
    model = Model.from_pretrained("pyannote/wespeaker-voxceleb-resnet34-LM", use_auth_token=os.environ.get("HF_TOKEN"))
    inf = Inference(model, window="whole")
    inf.to(torch.device(device))
    _ref_emb = inf(str(wav))
    _turn_inf = inf
    return _ref_emb


def make_auto_ref(src, out, device, seconds=120):
    """Builds a reference clip of the teacher from one recording: the speaker with the most talk time,
    using only her long uninterrupted turns. Saved to review/teacher_ref.wav so a human can listen once."""
    work = out / "work" / "_auto_ref"
    work.mkdir(parents=True, exist_ok=True)
    wav = stage_normalize(src, work)
    diar = stage_diarize(wav, work, device)
    teacher = diar["teacher"]
    turns = sorted((t for t in diar["turns"] if t["spk"] == teacher and t["e"] - t["s"] >= 6),
                   key=lambda t: t["e"] - t["s"], reverse=True)
    picked, total = [], 0.0
    for t in turns:
        if total >= seconds:
            break
        picked.append([t["s"] + 0.5, t["e"] - 0.5])
        total += t["e"] - t["s"] - 1
    if total < 30:
        sys.exit("auto reference: not enough long teacher turns; pass --teacher-ref instead")
    ref = out / "review" / "teacher_ref.wav"
    ref.parent.mkdir(parents=True, exist_ok=True)
    picked.sort()
    cut_audio(wav, picked, ref, sr=16000, codec="wav")
    for f in work.iterdir():
        f.unlink()
    log(f"auto reference: {total:.0f} s from {src.name} -> {ref} (listen once to confirm it is only her)")
    return ref


def stage_diarize(wav, work, device, ref_emb=None, min_sim=None):
    """Who speaks when, and which speaker is the teacher.
    With a reference clip the teacher is the speaker whose voice matches it best; without one
    (or if no speaker matches) it falls back to most talk time and flags the file for review."""
    out = work / "turns.json"
    if out.exists():
        return load_json(out)
    global _diar
    if _diar is None:
        import torch
        from pyannote.audio import Pipeline
        tok = os.environ.get("HF_TOKEN")
        if not tok:
            sys.exit("HF_TOKEN is not set (see PIPELINE.md step 3)")
        _diar = Pipeline.from_pretrained("pyannote/speaker-diarization-3.1", use_auth_token=tok)
        _diar.to(torch.device(device))
    log("  diarize")
    d, embeddings = _diar(str(wav), return_embeddings=True)
    turns = [{"s": round(t.start, 3), "e": round(t.end, 3), "spk": spk}
             for t, _, spk in d.itertracks(yield_label=True)]
    talk = {}
    for t in turns:
        talk[t["spk"]] = talk.get(t["spk"], 0) + t["e"] - t["s"]
    teacher, how, sim = (max(talk, key=talk.get) if talk else None), "talk-time", None
    min_sim = TEACHER_THRESHOLD if min_sim is None else min_sim
    if ref_emb is not None and talk:
        sims = {label: _cos(embeddings[i], ref_emb) for i, label in enumerate(d.labels())}
        best = max(sims, key=sims.get)
        if sims[best] >= min_sim:
            teacher, how, sim = best, "voice-match", round(sims[best], 3)
    # Per-turn check: a student merged into her cluster is dropped, her voice split into
    # another cluster is kept. Turns under 1 s keep the cluster decision.
    if ref_emb is not None and _turn_inf is not None:
        from pyannote.core import Segment
        for t in turns:
            if t["e"] - t["s"] >= 1.0:
                try:
                    t["sim"] = round(_cos(_turn_inf.crop(str(wav), Segment(t["s"], t["e"])), ref_emb), 3)
                except Exception:
                    pass
    result = {"teacher": teacher, "how": how, "similarity": sim, "turns": turns}
    if how != "voice-match":
        log("  ! teacher chosen by talk time: this file is listed for review")
    save_json(out, result)
    return result


def build_utterances(words, diar):
    """Give every word a speaker, then group words into utterances (T = teacher, S = anyone else)."""
    turns, teacher = diar["turns"], diar["teacher"]
    TEACHER_SIM = TEACHER_THRESHOLD

    def is_teacher(turn):
        if "sim" in turn:
            return turn["sim"] >= TEACHER_SIM
        return turn["spk"] == teacher

    def speaker_at(s, e):
        """'T' if the word is in one of her turns, else 'S' (unknown counts as student: safe side)."""
        best, ov = None, 0.0
        for t in turns:
            o = min(e, t["e"]) - max(s, t["s"])
            if o > ov:
                best, ov = t, o
        if best is None:  # word fell in a gap: take the nearest turn
            mid = (s + e) / 2
            best = min(turns, key=lambda t: min(abs(mid - t["s"]), abs(mid - t["e"])), default=None)
        return "T" if best is not None and is_teacher(best) else "S"

    utts, cur = [], None
    for w in words:
        role = speaker_at(w["s"], w["e"])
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
Lines marked T are the teacher. Student lines are hidden and shown only as "[S] (student speaks)".
Transcripts are automatic and may contain errors.

For EVERY line return one JSON object:
- "id": the line id
- "label": "analysis" (teacher explaining/analysing Shahnameh, its stories, characters, verses, meaning, history)
           "classroom" (logistics, greetings, "can you hear me", attendance, technical issues, homework admin, small talk)
           "aside"     (the teacher's own short story, memory or tangent that is interesting to a general listener
                        and mentions no student; e.g. how she first read the Shahnameh)
           "personal"  (talking to or about a specific student, answering a student by name, private matters)
           For [S] lines always use "classroom".
- "names": true if the line contains a student's or other private person's name (NOT Shahnameh characters or poets/scholars)
- "story": short Persian name of the Shahnameh story being discussed (e.g. "رستم و سهراب"), or "" if unclear
- "story_id": one id from this list, or "other": STORY_IDS
- "reads_verse": true if in this line the teacher reads or recites Shahnameh verse(s)
- "standalone": false if the line only makes sense with something said before it ("as I said", "this one",
               "so, continuing…"); true if a listener hearing it first would understand it
- "topic_start": true if the teacher starts a new sub-topic here (a new scene, character or idea)
- "characters": list of Shahnameh characters mentioned, in Persian
- "refs": for T lines that explicitly connect to ANOTHER Shahnameh story than the one being discussed
          (e.g. "this is like what happened to Siavash"), the Persian names of those other stories; else []

Reply with ONLY a JSON array, no other text.

Lines:
"""


STORY_IDS = ("kiumars hushang tahmuras jamshid zahhak fereydun zal-simorgh zal-rudabeh haft-khan rostam-sohrab "
             "siavash kaykhosrow bijan-manijeh rostam-esfandiar death-rostam eskandar ardashir bahram-gur anushirvan "
             "khosrow-shirin yazdgerd")
LABEL_PROMPT = LABEL_PROMPT.replace("STORY_IDS", STORY_IDS)

QUESTION_PROMPT = """A student in a Persian class on the Shahnameh said the line below.
If it is a real question about the Shahnameh's content, reply with that question rewritten as one clear, neutral
Persian sentence with NO names of people in the class (e.g. "چرا رستم سهراب را نشناخت؟"). Otherwise reply exactly: NONE

Line: """


def rewrite_questions(utts, labels, client):
    """Only the wording of a student line that comes right before her analysis is sent, one line at a time."""
    for i, u in enumerate(utts):
        key = str(u["id"])
        if u["role"] != "S" or labels.get(key, {}).get("checked"):
            continue
        nxt = utts[i + 1] if i + 1 < len(utts) else None
        if not nxt or nxt["role"] != "T" or labels.get(str(nxt["id"]), {}).get("label") != "analysis":
            labels[key] = {"id": u["id"], "label": "classroom", "checked": True}
            continue
        msg = client.messages.create(model=CLAUDE_MODEL, max_tokens=200,
                                     messages=[{"role": "user", "content": QUESTION_PROMPT + u["text"][:400]}])
        txt = "".join(b.text for b in msg.content if b.type == "text").strip()
        labels[key] = {"id": u["id"], "label": "question" if txt != "NONE" else "classroom",
                       "question": None if txt == "NONE" else txt, "checked": True}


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
        body = "\n".join(f'{u["id"]} [T] {u["text"]}' if u["role"] == "T" else f'{u["id"]} [S] (student speaks)'
                         for u in part)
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
        for u in part:  # still unlabelled after 4 tries: kept out of clips, but listed for review
            labels.setdefault(str(u["id"]), {"id": u["id"], "label": "unlabelled"})
        save_json(out, labels)
    if client is None:
        client = anthropic.Anthropic()
    rewrite_questions(utts, labels, client)
    save_json(out, labels)
    return labels

# ---------------------------------------------------------------- 5. clips

def keep_intervals(utt_list, pad=0.12, join_gap=0.6, keep_pause=0.2):
    """Teacher-word intervals without fillers. A long pause is shortened, not removed: about
    0.4 s of it stays (keep_pause on each side), so speech never sounds breathless."""
    iv = []
    for u in utt_list:
        for w in u["words"]:
            if w["w"].strip("‌.،؟?!") in FILLERS:
                continue
            s, e = max(0.0, w["s"] - pad), w["e"] + pad
            if iv and s - iv[-1][1] <= join_gap:
                iv[-1][1] = max(iv[-1][1], e)
            else:
                if iv:
                    gap = s - iv[-1][1]
                    iv[-1][1] += min(keep_pause, gap / 2)
                    s -= min(keep_pause, gap / 2)
                iv.append([s, e])
    return iv


FADE = 0.015  # 15 ms fade at every cut: no clicks


def _graph(intervals, tail):
    parts = []
    for i, (s, e) in enumerate(intervals):
        d = max(e - s, 2 * FADE)
        parts.append(f"[0:a]atrim={s:.3f}:{s + d:.3f},asetpts=PTS-STARTPTS,"
                     f"afade=t=in:d={FADE},afade=t=out:st={d - FADE:.3f}:d={FADE}[a{i}]")
    joined = "".join(f"[a{i}]" for i in range(len(intervals)))
    return ";".join(parts) + f";{joined}concat=n={len(intervals)}:v=0:a=1,{tail}[out]"


def _ffmpeg_graph(src, graph, out_args, tmp):
    """Runs a long filter graph from a file (ffmpeg 6: -filter_complex_script; 7+: -/filter_complex)."""
    tmp.write_text(graph)
    for flag in ("-filter_complex_script", "-/filter_complex"):
        r = subprocess.run(["ffmpeg", "-y", "-hide_banner", "-i", str(src), flag, str(tmp), "-map", "[out]"] + out_args,
                           capture_output=True, text=True)
        if r.returncode == 0:
            return r.stderr
    raise RuntimeError(r.stderr[-1500:])


def cut_audio(src_wav, intervals, dst, sr=None, codec="aac"):
    tmp = Path(str(dst) + ".graph.txt")
    base = "afftdn=nf=-25"
    # Two-pass loudness normalisation to -16 LUFS: measure, then apply the measured values.
    probe = _ffmpeg_graph(src_wav, _graph(intervals, base + ",loudnorm=I=-16:TP=-1.5:LRA=11:print_format=json"),
                          ["-f", "null", "-"], tmp)
    try:
        m = json.loads(probe[probe.rindex("{"): probe.rindex("}") + 1])
        norm = (f"loudnorm=I=-16:TP=-1.5:LRA=11:measured_I={m['input_i']}:measured_TP={m['input_tp']}:"
                f"measured_LRA={m['input_lra']}:measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true")
    except Exception:
        norm = "loudnorm=I=-16:TP=-1.5:LRA=11"
    out = ["-ac", "1"] + (["-ar", str(sr)] if sr else [])
    # 40 kbps mono AAC: ~18 MB per hour, clear for speech, fine on slow/VPN links.
    out += (["-ar", "24000", "-c:a", "aac", "-b:a", "40k"] if codec == "aac" else ["-c:a", "pcm_s16le"])
    _ffmpeg_graph(src_wav, _graph(intervals, base + "," + norm), out + [str(dst)], tmp)
    tmp.unlink(missing_ok=True)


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
        good = L.get("label") in ("analysis", "aside") and not L.get("names")
        if not good:
            if cur:
                groups.append(cur); cur = None
            continue
        story = L.get("story_id") if L.get("story_id") not in (None, "other") else L.get("story", "")
        kind = L.get("label")
        if cur and (cur["kind"] != kind or cur["story"] and story and story != cur["story"]
                    or u["e"] - cur["s"] > max_len):
            groups.append(cur); cur = None
        if cur is None:
            # A clip must open on a whole thought: skip lines that lean on what came before.
            if L.get("standalone") is False and not pending_q:
                continue
            cur = {"s": u["s"], "utts": [], "story": story, "chars": set(), "refs": set(),
                   "kind": kind, "question": pending_q if kind == "analysis" else None,
                   "topic_start": bool(L.get("topic_start")) or bool(pending_q)}
            pending_q = None
        cur["utts"].append(u)
        cur["story"] = cur["story"] or story
        cur["chars"].update(L.get("characters") or [])
        cur["refs"].update(L.get("refs") or [])
        if L.get("story_id") and L["story_id"] != "other":
            cur.setdefault("ids", []).append(L["story_id"])
        cur["verse"] = cur.get("verse", False) or bool(L.get("reads_verse"))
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
            "duration": round(dur, 1), "kind": g["kind"], "story": g["story"],
            "story_id": max(set(g.get("ids", [])), key=g.get("ids", []).count) if g.get("ids") else None,
            "has_verse": g.get("verse", False), "topic_start": g.get("topic_start", False),
            "characters": sorted(g["chars"]), "refs": sorted(g["refs"] - {g["story"]}),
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
    ap.add_argument("--teacher-ref", default=None,
                    help="~2 min audio of ONLY the teacher's voice; strongly recommended")
    ap.add_argument("--auto-ref", default=None,
                    help="build the teacher reference automatically from this recording (file name in --in)")
    ap.add_argument("--teacher-threshold", type=float, default=0.45,
                    help="voice-match similarity needed to count a turn as the teacher (calibrate it)")
    ap.add_argument("--keep-work", action="store_true",
                    help="keep intermediate files (they contain student data) for debugging")
    ap.add_argument("--tts-dataset", action="store_true",
                    help="also cut a voice-training dataset (only if the agreement covers voice cloning)")
    a = ap.parse_args()
    if a.stop_after and not a.keep_work:
        sys.exit("--stop-after leaves files with student data on disk: add --keep-work to confirm (debug only)")

    global TEACHER_THRESHOLD
    TEACHER_THRESHOLD = a.teacher_threshold
    inp, out = Path(a.inp).expanduser(), Path(a.out).expanduser()
    files = sorted(p for p in inp.rglob("*") if p.suffix.lower() in AUDIO_EXT)
    if a.only:
        files = [p for p in files if p.name == a.only]
    log(f"{len(files)} audio files")

    all_clips, all_tts, review_files = [], [], []
    if a.auto_ref and not a.teacher_ref:
        src = next((p for p in files if p.name == a.auto_ref), files[0] if files else None)
        a.teacher_ref = str(make_auto_ref(src, out, a.device)) if src else None
    ref_emb = load_reference(a.teacher_ref, out, a.device) if a.teacher_ref else None
    if ref_emb is None:
        log("! no --teacher-ref: the teacher is guessed by talk time; every file goes to review")
    for i, src in enumerate(files, 1):
        log(f"[{i}/{len(files)}] {src.name}")
        work = out / "work" / safe_name(str(src.relative_to(inp)))
        work.mkdir(parents=True, exist_ok=True)
        done_file = work / "clips.json"
        if done_file.exists():  # finished earlier; its student data is already deleted
            all_clips += load_json(done_file)
            continue
        try:
            wav = stage_normalize(src, work)
            words = stage_transcribe(wav, work, a.device)
            if a.stop_after == "transcribe":
                continue
            diar = stage_diarize(wav, work, a.device, ref_emb)
            if diar["how"] != "voice-match":
                review_files.append(src.name)
            utts = build_utterances(words, diar)
            save_json(work / "utterances.json", utts)
            if a.stop_after == "diarize":
                continue
            labels = stage_label(utts, work)
            if a.stop_after == "label":
                continue
            clips = stage_clips(src.name, wav, utts, labels, out)
            unl = [u for u in utts if u["role"] == "T" and labels.get(str(u["id"]), {}).get("label") == "unlabelled"]
            if unl:
                (out / "review").mkdir(exist_ok=True)
                with open(out / "review" / "unlabelled_lines.tsv", "a", encoding="utf-8") as f:
                    for u in unl:
                        f.write(f'{src.name}\t{u["s"]:.1f}\t{u["e"]:.1f}\n')
            if a.tts_dataset:
                all_tts += stage_tts(src.name, wav, utts, labels, out)
            save_json(done_file, clips)
            all_clips += clips
            if not a.keep_work:
                # Minimisation: everything that still contains student audio or words goes.
                for name in ("audio16k.wav", "words.json", "turns.json", "utterances.json", "labels.json"):
                    (work / name).unlink(missing_ok=True)
        except Exception as ex:
            log(f"  FAILED: {ex}")
            if not a.keep_work:  # a failed file must not leave student data behind either
                for name in ("audio16k.wav", "words.json", "turns.json", "utterances.json", "labels.json"):
                    (work / name).unlink(missing_ok=True)

    if all_clips:
        with open(out / "clips.jsonl", "w", encoding="utf-8") as f:
            for c in all_clips:
                f.write(json.dumps(c, ensure_ascii=False) + "\n")
        if all_tts:
            (out / "tts_dataset" / "metadata.csv").write_text("\n".join(all_tts) + "\n", encoding="utf-8")
        # Human checks: every clip that answers a student question, and files without a voice match.
        review = out / "review"
        review.mkdir(exist_ok=True)
        with open(review / "question_clips.tsv", "w", encoding="utf-8") as f:
            f.write("clip\tquestion\tsource\tstart\n")
            for c in all_clips:
                if c.get("intro_question"):
                    f.write(f'{c["clip"]}\t{c["intro_question"]}\t{c["source"]}\t{c["start"]}\n')
        (review / "files_without_voice_match.txt").write_text("\n".join(review_files) + "\n", encoding="utf-8")
        # Gate 0 coverage matrix: what the archive really holds, per story.
        cov = {}
        for c in all_clips:
            key = c.get("story_id") or ("(aside)" if c["kind"] == "aside" else "(unmatched)")
            r = cov.setdefault(key, {"clips": 0, "minutes": 0.0, "verse": 0, "questions": 0, "links": 0})
            r["clips"] += 1; r["minutes"] += c["duration"] / 60
            r["verse"] += c.get("has_verse", False); r["questions"] += bool(c.get("intro_question"))
            r["links"] += bool(c.get("refs"))
        with open(review / "coverage.tsv", "w", encoding="utf-8") as f:
            f.write("story\tclips\tminutes\tverse_clips\tquestion_clips\tclips_with_links\n")
            for k, r in sorted(cov.items(), key=lambda kv: -kv[1]["minutes"]):
                f.write(f'{k}\t{r["clips"]}\t{r["minutes"]:.0f}\t{r["verse"]}\t{r["questions"]}\t{r["links"]}\n')
        raw_h = sum(float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of",
                                          "csv=p=0", str(f)], capture_output=True, text=True).stdout or 0)
                    for f in files) / 3600
        clean_h = sum(c["duration"] for c in all_clips) / 3600
        (review / "yield.txt").write_text(f"raw hours: {raw_h:.1f}\nclean hours: {clean_h:.1f}\n"
                                          f"yield: {100 * clean_h / max(raw_h, 0.01):.0f}%\n", encoding="utf-8")
        mins = sum(c["duration"] for c in all_clips) / 60
        asides = sum(1 for c in all_clips if c["kind"] == "aside")
        log(f"done: {len(all_clips)} clips ({mins:.0f} min), {asides} asides, "
            f"{sum(1 for c in all_clips if c['refs'])} with links, {len(all_tts)} voice-training segments")


if __name__ == "__main__":
    main()
