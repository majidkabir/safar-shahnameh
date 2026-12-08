"""Build the audio branch folder: joined episodes from overrides.json, and only the asides the app shows.

  python3 tools/episodes/join_audio.py PIPELINE_EPISODES_DIR OUT_DIR
"""
import json, pathlib, shutil, subprocess, sys

src, out = map(pathlib.Path, sys.argv[1:3])
ov = json.loads((pathlib.Path(__file__).parent / "overrides.json").read_text())
out.mkdir(parents=True, exist_ok=True)
gone = {x for g in ov["join"] for x in g}
for f in sorted(src.glob("*.m4a")):
    name = f.stem
    if name in gone or (name.startswith("aside.") and name not in ov["asides"]):
        continue
    shutil.copy(f, out / f.name)
for g in ov["join"]:
    ins = [x for n in g for x in ("-i", str(src / f"{n}.m4a"))]
    graph = "".join(f"[{i}:a]" for i in range(len(g))) + f"concat=n={len(g)}:v=0:a=1[a]"
    # re-encoded, not stream-copied: copying keeps each file's AAC priming padding, an audible gap
    subprocess.run(["ffmpeg", "-v", "error", "-y", *ins, "-filter_complex", graph, "-map", "[a]",
                    "-c:a", "aac", "-b:a", "40k", "-ar", "24000", "-ac", "1", "-movflags", "+faststart",
                    str(out / f"{g[0]}.joined.m4a")], check=True)
print(len(list(out.glob("*.m4a"))), "files")
