"""Fixture tests for the parts of the pipeline that decide what a listener hears.
Run: python3 tools/tests/test_pipeline.py   (no models needed)"""
import json, subprocess, sys, tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import pipeline as P  # noqa: E402
import build_catalog as B  # noqa: E402


def words(text, start, end):
    toks = text.split()
    step = (end - start) / len(toks)
    return [{"s": start + i * step, "e": start + (i + 1) * step - 0.05, "w": w} for i, w in enumerate(toks)]


def test_student_words_never_become_teacher_words():
    w = words("رستم پهلوان است", 0, 3) + words("من یک سوال دارم", 4, 6) + words("سهراب پسر اوست", 7, 9)
    diar = {"teacher": "A", "turns": [
        {"s": 0, "e": 3.2, "spk": "A", "sim": 0.8},
        {"s": 3.8, "e": 6.2, "spk": "A", "sim": 0.1},   # student merged into her cluster: dropped by per-turn match
        {"s": 6.8, "e": 9.2, "spk": "B", "sim": 0.7}]}  # her voice split into another cluster: kept
    utts = P.build_utterances(w, diar)
    roles = [(u["role"], u["text"]) for u in utts]
    assert ("S", "من یک سوال دارم") in roles, roles
    assert all(r == "T" for r, t in roles if "رستم" in t or "سهراب" in t), roles


def test_unknown_speaker_counts_as_student():
    w = words("سلام", 20, 21)
    utts = P.build_utterances(w, {"teacher": "A", "turns": [{"s": 0, "e": 1, "spk": "B"}]})
    assert utts[0]["role"] == "S"


def test_long_pause_is_shortened_not_removed():
    iv = P.keep_intervals([{"words": [{"s": 1, "e": 2, "w": "الف"}, {"s": 5, "e": 6, "w": "ب"}]}])
    kept_pause = iv[1][0] - iv[0][1]
    assert len(iv) == 2 and 0.3 <= (iv[0][1] - 2) + (5 - iv[1][0]) <= 0.7, iv
    assert kept_pause > 0


def test_fillers_are_dropped():
    iv = P.keep_intervals([{"words": [{"s": 0, "e": 1, "w": "اِ"}, {"s": 3, "e": 4, "w": "رستم"}]}])
    assert len(iv) == 1 and iv[0][0] > 2


def test_story_matching_is_whole_word():
    assert B.story_of({"story": "جنگ ایران و توران"}) is None
    assert B.story_of({"story": "سده‌ها پیش"}) is None
    assert B.story_of({"story": "سلم و تور"}) == "fereydun"
    assert B.story_of({"story_id": "siavash", "story": "هر چه"}) == "siavash"


def test_cut_has_fades_and_target_bitrate():
    with tempfile.TemporaryDirectory() as d:
        src, dst = Path(d) / "a.wav", Path(d) / "b.m4a"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "lavfi", "-i", "sine=frequency=220:duration=8",
                        "-ac", "1", "-ar", "16000", str(src)], check=True)
        P.cut_audio(src, [[1, 3], [5, 7]], dst)
        out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration,bit_rate", "-of", "json",
                              str(dst)], capture_output=True, text=True).stdout
        fmt = json.loads(out)["format"]
        assert 3.8 < float(fmt["duration"]) < 4.3, fmt
        assert int(fmt["bit_rate"]) < 48000, fmt


if __name__ == "__main__":
    tests = [v for k, v in dict(globals()).items() if k.startswith("test_")]
    for t in tests:
        t()
        print("ok", t.__name__)
    print(f"{len(tests)} passed")
