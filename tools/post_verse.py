#!/usr/bin/env python3
"""
Posts today's verse (same choice as the app) with her explanation clip to a Telegram channel.
For listeners inside Iran, Telegram (used via VPN) is where they already are.

  TELEGRAM_BOT_TOKEN=... python tools/post_verse.py --catalog ~/site/catalog.json --channel @channel --site-dir ~/site
Cron (08:00 Tehran time, every day): 30 4 * * *  (UTC)
"""
import argparse, datetime, json, os, urllib.request, uuid
from pathlib import Path


def verse_of_day(cat, day):
    verses = cat["verses"]
    # Same rule as the app: days since 1 Jan 2000, modulo the verse count.
    return verses[(day - datetime.date(2000, 1, 1)).days % len(verses)]


def post(token, method, fields, file_field=None, file_path=None):
    boundary = uuid.uuid4().hex
    body = b""
    for k, v in fields.items():
        body += f'--{boundary}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode()
    if file_path:
        body += (f'--{boundary}\r\nContent-Disposition: form-data; name="{file_field}"; '
                 f'filename="{Path(file_path).name}"\r\nContent-Type: audio/mp4\r\n\r\n').encode()
        body += Path(file_path).read_bytes() + b"\r\n"
    body += f"--{boundary}--\r\n".encode()
    req = urllib.request.Request(f"https://api.telegram.org/bot{token}/{method}", data=body,
                                 headers={"Content-Type": f"multipart/form-data; boundary={boundary}"})
    return json.load(urllib.request.urlopen(req))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalog", required=True)
    ap.add_argument("--channel", required=True)
    ap.add_argument("--site-dir", required=True, help="folder served as the site root (holds clips/ and episodes/)")
    a = ap.parse_args()
    cat = json.loads(Path(a.catalog).read_text(encoding="utf-8"))
    tehran = datetime.timezone(datetime.timedelta(hours=3, minutes=30))  # Iran has no DST since 2022
    v = verse_of_day(cat, datetime.datetime.now(tehran).date())
    text = f"بیت روز\n\n{v['first']}\n{v['second']}\n\nفردوسی · سفر شاهنامه"
    token = os.environ["TELEGRAM_BOT_TOKEN"]
    clip = v.get("clip")
    audio = Path(a.site_dir) / clip["file"] if clip else None  # catalog paths are relative to the site root
    if audio and audio.exists():
        post(token, "sendAudio", {"chat_id": a.channel, "caption": text, "title": "بیت روز"}, "audio", audio)
    else:
        post(token, "sendMessage", {"chat_id": a.channel, "text": text})


if __name__ == "__main__":
    main()
