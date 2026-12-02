#!/usr/bin/env python3
"""
Builds the self-contained playable Açık Hat (Open Line) Multi-Story Player
(`tools/story_player.html`) from OpenLine/Resources/Story/catalog.json
and assets/free/audio/*.wav.
"""

from __future__ import annotations

import base64
import io
import json
import re
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STORY_DIR = ROOT / "OpenLine" / "Resources" / "Story"
FONT_DIR = ROOT / "OpenLine" / "Resources" / "Fonts"
TEMPLATE_PATH = ROOT / "scripts" / "story_player_template.html"
WORKSPACE_OUT = ROOT / "tools" / "story_player.html"

FONTS = {
    "plexSerif": ("IBM Plex Serif", "IBMPlexSerif-Regular.ttf"),
    "plusJakarta": ("Plus Jakarta Sans", "PlusJakartaSans-Variable.ttf"),
    "atkinson": ("Atkinson Hyperlegible Next", "AtkinsonHyperlegibleNext-Variable.ttf"),
    "lora": ("Lora", "Lora-Variable.ttf"),
    "manrope": ("Manrope", "Manrope-Regular.ttf"),
    "plexMono": ("IBM Plex Mono", "IBMPlexMono-Regular.ttf"),
}


def load_story_bundle() -> dict:
    with (STORY_DIR / "catalog.json").open("r", encoding="utf-8") as f:
        catalog = json.load(f)

    stories: dict[str, dict] = {}
    for entry in catalog.get("stories", []):
        sid = entry["id"]
        if entry.get("comingSoon"):
            stories[sid] = {
                "manifest": {
                    "storyId": sid,
                    "version": "0.0.0",
                    "startNodeId": "",
                    "checkpoints": [],
                    "variables": {entry["metricVar"]: {"type": "int", "default": 100}},
                },
                "nodes": {},
            }
            continue
        folder = STORY_DIR / entry["folder"]
        with (folder / "manifest.json").open("r", encoding="utf-8") as f:
            manifest = json.load(f)
        nodes: dict[str, dict] = {}
        for act_file in sorted(folder.glob("act*.json")):
            with act_file.open("r", encoding="utf-8") as f:
                data = json.load(f)
            for node in data.get("nodes", []):
                nodes[node["id"]] = node
        stories[sid] = {"manifest": manifest, "nodes": nodes}

    bundle = {"catalog": catalog, "stories": stories}
    script = ROOT / "docs/senaryolar/masa-7.md"
    if script.exists():
        bundle["tableRead"] = load_first_act(script)
    return bundle


def load_first_act(script: Path) -> dict:
    """Compile the local Turkish playtest from the approved screenplay."""
    source = script.read_text(encoding="utf-8")
    start = source.index('<a id="act1_opening"></a>')
    end = source.index("**1. Perde sonu.**", start)
    nodes = {}
    current = None

    def make_node(node_id):
        if node_id in nodes:
            raise ValueError(f"Duplicate scene {node_id}")
        nodes[node_id] = {"items": []}
        return nodes[node_id]

    for line in source[start:end].splitlines():
        if anchor := re.fullmatch(r'<a id="([\w-]+)"></a>', line):
            current = make_node(anchor[1])
        elif not line or line.startswith("#"):
            continue
        elif link := re.fullmatch(r"(- |Devam → )\[(.+)\]\(#([\w-]+)\)", line):
            if link[1] == "- ":
                transition = current.setdefault("transition", {"type": "choice", "options": []})
                transition["options"].append({"label": {"tr": link[2]}, "target": link[3]})
            else:
                current["transition"] = {"type": "next", "target": link[3]}
        else:
            speaker = re.fullmatch(r"> \*\*(Atacan|Ekran)\*\* · (.+)", line)
            if line.startswith((">", "-", "Devam")) and not speaker:
                raise ValueError(f"Unknown screenplay line: {line}")
            kind = "message" if speaker and speaker[1] == "Atacan" else "system"
            body = speaker[2] if speaker else line.strip("*")
            current["items"].append({"type": kind, "text": {"tr": body}, "typingDelaySec": 0.45})
    current["transition"] = {"type": "ending", "endingId": "act_one_read",
                             "title": {"tr": "1. Perde sonu"}, "summary": {"tr": ""}}
    for node_id, node in nodes.items():
        transition = node["transition"]
        if transition["type"] == "choice":
            labels = [opt["label"]["tr"].strip() for opt in transition["options"]]
            if len(labels) != 2 or not all(labels) or labels[0] == labels[1]:
                raise ValueError(f"{node_id}: each choice needs exactly two distinct replies")
        for edge in transition.get("options", [transition]):
            if "target" in edge and edge["target"] not in nodes:
                raise ValueError(f"Unknown playtest target {edge['target']}")
    return nodes


def wav_to_compact_b64(path: Path) -> str:
    if not path.exists():
        return ""
    with wave.open(str(path), "rb") as w:
        nch = w.getnchannels()
        sw = w.getsampwidth()
        fr = w.getframerate()
        frames = w.readframes(w.getnframes())
    if sw == 2:
        fmt = "<" + ("h" * (len(frames) // 2))
        samples = struct.unpack(fmt, frames)
        mono = [sum(samples[i : i + nch]) // nch for i in range(0, len(samples), nch)]
        flt = [s / 32768.0 for s in mono]
    elif sw == 1:
        samples = list(frames)
        mono = [sum(samples[i : i + nch]) // nch for i in range(0, len(samples), nch)]
        flt = [(s - 128) / 128.0 for s in mono]
    else:
        return ""

    target_fr = 16000
    target_len = max(1, int(len(flt) * target_fr / fr))
    res = []
    for i in range(target_len):
        pos = i * (len(flt) - 1) / max(1, target_len - 1)
        idx = int(pos)
        frac = pos - idx
        val = flt[idx] + (flt[min(idx + 1, len(flt) - 1)] - flt[idx]) * frac
        res.append(max(0, min(255, int(round((val + 1.0) * 127.5)))))

    buf = io.BytesIO()
    with wave.open(buf, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(1)
        out.setframerate(target_fr)
        out.writeframes(bytes(res))
    return base64.b64encode(buf.getvalue()).decode("ascii")


def main() -> int:
    bundle = load_story_bundle()
    bundle_json = json.dumps(bundle, ensure_ascii=False, separators=(",", ":"))
    audio_dir = ROOT / "assets" / "free" / "audio"
    click_b64 = json.dumps(wav_to_compact_b64(audio_dir / "click2.wav"))
    switch_b64 = json.dumps(wav_to_compact_b64(audio_dir / "switch2.wav"))
    sounds = {
        "warmIn": [wav_to_compact_b64(audio_dir / n) for n in ("drop_002.wav", "drop_004.wav")],
        "warmOut": wav_to_compact_b64(audio_dir / "pop_crisp_snap.wav"),
        "iceIn": [wav_to_compact_b64(audio_dir / n) for n in ("select_002.wav", "select_004.wav", "tick_001.wav")],
        "iceOut": wav_to_compact_b64(audio_dir / "pop_crisp_snap.wav"),
        "glitch": wav_to_compact_b64(audio_dir / "glitch_001.wav"),
        "alert": wav_to_compact_b64(audio_dir / "error_004.wav"),
        "skip": wav_to_compact_b64(audio_dir / "maximize_006.wav"),
        "posEnd": wav_to_compact_b64(audio_dir / "confirmation_002.wav"),
        "negEnd": wav_to_compact_b64(audio_dir / "minimize_006.wav"),
        "chatEnter": wav_to_compact_b64(audio_dir / "maximize_008.wav"),
        "chatExit": wav_to_compact_b64(audio_dir / "minimize_008.wav"),
    }
    sounds_json = json.dumps(sounds, separators=(",", ":"))

    html = TEMPLATE_PATH.read_text(encoding="utf-8")
    font_css = []
    for family, filename in FONTS.values():
        encoded = base64.b64encode((FONT_DIR / filename).read_bytes()).decode("ascii")
        font_css.append(
            f'@font-face {{ font-family: "{family}"; font-weight: 400 700; '
            f'src: url("data:font/ttf;base64,{encoded}") format("truetype"); }}'
        )
    wallpapers = [
        "data:image/webp;base64," + base64.b64encode(
            (ROOT / "assets" / "wallpapers" / f"{hour:02d}.webp").read_bytes()
        ).decode("ascii")
        for hour in range(24)
    ]
    wordmark_path = ROOT / "OpenLine" / "Resources" / "Assets.xcassets" / "OpenLineWordmark.imageset" / "OpenLineWordmark.png"
    wordmark_uri = (
        "data:image/png;base64," + base64.b64encode(wordmark_path.read_bytes()).decode("ascii")
        if wordmark_path.exists()
        else ""
    )
    door_path = ROOT / "OpenLine" / "Resources" / "Assets.xcassets" / "DoorWallpaper.imageset" / "DoorWallpaper.png"
    door_wallpaper_uri = ""
    if door_path.exists():
        from PIL import Image
        buf = io.BytesIO()
        with Image.open(door_path) as door_img:
            door_img.convert("RGB").save(buf, format="WEBP", quality=84)
        door_wallpaper_uri = "data:image/webp;base64," + base64.b64encode(buf.getvalue()).decode("ascii")
    chat_warm_path = ROOT / "OpenLine" / "Resources" / "Assets.xcassets" / "ChatBgWarmRose.imageset" / "ChatBgWarmRose.jpg"
    chat_warm_uri = ""
    if chat_warm_path.exists():
        from PIL import Image
        buf_warm = io.BytesIO()
        with Image.open(chat_warm_path) as warm_img:
            warm_img.convert("RGB").save(buf_warm, format="WEBP", quality=82)
        chat_warm_uri = "data:image/webp;base64," + base64.b64encode(buf_warm.getvalue()).decode("ascii")
    chat_warm_night_path = ROOT / "OpenLine" / "Resources" / "Assets.xcassets" / "ChatBgWarmRoseNight.imageset" / "ChatBgWarmRoseNight.jpg"
    chat_warm_night_uri = ""
    if chat_warm_night_path.exists():
        from PIL import Image
        buf_warm_night = io.BytesIO()
        with Image.open(chat_warm_night_path) as warm_night_img:
            warm_night_img.convert("RGB").save(buf_warm_night, format="WEBP", quality=82)
        chat_warm_night_uri = "data:image/webp;base64," + base64.b64encode(buf_warm_night.getvalue()).decode("ascii")
    html = html.replace("/*__PREVIEW_STORY__*/", (ROOT / "scripts/preview_story.js").read_text(encoding="utf-8"))
    html = html.replace("/*__PREVIEW_UI__*/", (ROOT / "scripts/preview_ui.js").read_text(encoding="utf-8"))
    html = html.replace("/*__PREVIEW_WALLPAPER__*/", (ROOT / "scripts/preview_wallpaper.js").read_text(encoding="utf-8"))
    html = html.replace("/*__PREVIEW_WALLPAPER_CSS__*/", (ROOT / "scripts/preview_wallpaper.css").read_text(encoding="utf-8"))
    html = html.replace("/*__PREVIEW_FONTS_CSS__*/", "\n".join(font_css), 1)
    html = html.replace("/*__PREVIEW_FONTS__*/{}", json.dumps({key: value[0] for key, value in FONTS.items()}), 1)
    html = html.replace("/*__WALLPAPERS__*/[]", json.dumps(wallpapers, separators=(",", ":")), 1)
    html = html.replace('/*__DOOR_WALLPAPER__*/""', json.dumps(door_wallpaper_uri), 1)
    html = html.replace('/*__CHAT_BG_WARM_ROSE__*/""', json.dumps(chat_warm_uri), 1)
    html = html.replace('/*__CHAT_BG_WARM_ROSE_NIGHT__*/""', json.dumps(chat_warm_night_uri), 1)
    html = html.replace('/*__WORDMARK__*/""', json.dumps(wordmark_uri), 1)
    html = html.replace("/*__STORY_BUNDLE_JSON__*/null", bundle_json, 1)
    html = html.replace('/*__CLICK_B64__*/""', click_b64, 1)
    html = html.replace('/*__SWITCH_B64__*/""', switch_b64, 1)
    html = html.replace("/*__SOUNDS_JSON__*/{}", sounds_json, 1)

    WORKSPACE_OUT.parent.mkdir(parents=True, exist_ok=True)
    WORKSPACE_OUT.write_text(html, encoding="utf-8", newline="\n")
    review = html.replace("/*__REVIEW_MODE__*/false", "true")
    review = review.replace("/*__REVIEW_CSS__*/", (ROOT / "scripts/screen_review.css").read_text(encoding="utf-8"))
    review = review.replace("/*__REVIEW_JS__*/", (ROOT / "scripts/screen_review.js").read_text(encoding="utf-8"))
    review = review.replace("<body>", '<body class="review">')
    WORKSPACE_OUT.with_name("screen_review.html").write_text(review, encoding="utf-8", newline="\n")
    print(f"Wrote {WORKSPACE_OUT.with_name('screen_review.html')}")
    total_nodes = sum(len(s["nodes"]) for s in bundle["stories"].values())
    print(f"Wrote {WORKSPACE_OUT} ({len(html.encode('utf-8'))} bytes, {len(bundle['stories'])} stories, {total_nodes} nodes)")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
