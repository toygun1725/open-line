#!/usr/bin/env python3
"""Generate 6 clean bubble-pop send-sound WAV candidates and build HTML preview."""
import base64
import json
import math
import pathlib
import struct
import wave

ROOT = pathlib.Path(__file__).resolve().parent.parent
CANDIDATES_DIR = ROOT / "assets" / "free" / "audio" / "send_candidates"
OUT = ROOT / "tools" / "send_sound_preview.html"
SAMPLE_RATE = 44100


def write_wav(path: pathlib.Path, samples: list[float]) -> None:
    """Write normalized mono 16-bit PCM WAV with click-free edge fades."""
    path.parent.mkdir(parents=True, exist_ok=True)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.85 / peak if peak > 0 else 1.0

    fade_len = min(int(0.004 * SAMPLE_RATE), len(samples) // 4)
    pcm = bytearray()
    n = len(samples)
    for i, s in enumerate(samples):
        env = 1.0
        if i < fade_len:
            env = i / max(1, fade_len)
        elif i >= n - fade_len:
            env = (n - 1 - i) / max(1, fade_len)
        val = max(-1.0, min(1.0, s * scale * env))
        pcm += struct.pack("<h", int(val * 32767))

    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(bytes(pcm))


def synth_sweep(
    duration: float,
    f_start: float,
    f_end: float,
    decay: float = 28.0,
    attack: float = 0.004,
    harmonic2: float = 0.18,
    curve: float = 1.6,
) -> list[float]:
    """Synthesize a smooth upward pitch-sweep bubble pop."""
    n = int(duration * SAMPLE_RATE)
    samples = []
    phase1 = 0.0
    phase2 = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        prog = (t / duration) ** curve
        freq = f_start + (f_end - f_start) * prog
        phase1 += 2.0 * math.pi * freq / SAMPLE_RATE
        phase2 += 2.0 * math.pi * (freq * 2.0) / SAMPLE_RATE

        att = min(1.0, t / attack) if attack > 0 else 1.0
        env = att * math.exp(-decay * t)
        sig = math.sin(phase1) + harmonic2 * math.sin(phase2)
        samples.append(sig * env)
    return samples


def mix_at(base: list[float], overlay: list[float], offset_sec: float, gain: float = 1.0) -> list[float]:
    """Mix overlay samples into base starting at offset_sec."""
    offset = int(offset_sec * SAMPLE_RATE)
    out = list(base)
    if offset + len(overlay) > len(out):
        out.extend([0.0] * (offset + len(overlay) - len(out)))
    for i, s in enumerate(overlay):
        out[offset + i] += s * gain
    return out


def generate_candidates() -> list[dict]:
    CANDIDATES_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Classic WhatsApp-style warm bloop
    s1 = synth_sweep(duration=0.11, f_start=340.0, f_end=920.0, decay=34.0, attack=0.005, harmonic2=0.14, curve=1.45)
    write_wav(CANDIDATES_DIR / "pop_classic_bloop.wav", s1)

    # 2. Deep water bubble (warmer, rounder)
    s2 = synth_sweep(duration=0.13, f_start=260.0, f_end=760.0, decay=28.0, attack=0.006, harmonic2=0.10, curve=1.7)
    write_wav(CANDIDATES_DIR / "pop_deep_bubble.wav", s2)

    # 3. Crisp airy pop (tight & snappy)
    s3 = synth_sweep(duration=0.085, f_start=430.0, f_end=1280.0, decay=44.0, attack=0.003, harmonic2=0.22, curve=1.35)
    write_wav(CANDIDATES_DIR / "pop_crisp_snap.wav", s3)

    # 4. Double micro-bubble (subtle 2-stage pop)
    p4a = synth_sweep(duration=0.065, f_start=330.0, f_end=780.0, decay=46.0, attack=0.003, harmonic2=0.12, curve=1.5)
    p4b = synth_sweep(duration=0.095, f_start=480.0, f_end=1150.0, decay=38.0, attack=0.004, harmonic2=0.16, curve=1.4)
    s4 = mix_at(p4a, p4b, offset_sec=0.038, gain=0.95)
    write_wav(CANDIDATES_DIR / "pop_double_bubble.wav", s4)

    # 5. Soft velvet pop (mellow, zero harshness)
    s5 = synth_sweep(duration=0.12, f_start=300.0, f_end=680.0, decay=30.0, attack=0.008, harmonic2=0.05, curve=1.6)
    write_wav(CANDIDATES_DIR / "pop_velvet_soft.wav", s5)

    # 6. Crystal droplet pop (bright harmonic sparkle)
    s6_main = synth_sweep(duration=0.115, f_start=420.0, f_end=1180.0, decay=32.0, attack=0.003, harmonic2=0.24, curve=1.5)
    s6_over = synth_sweep(duration=0.09, f_start=840.0, f_end=1760.0, decay=42.0, attack=0.004, harmonic2=0.08, curve=1.4)
    s6 = mix_at(s6_main, s6_over, offset_sec=0.006, gain=0.35)
    write_wav(CANDIDATES_DIR / "pop_crystal_drop.wav", s6)

    return [
        {
            "id": "pop_classic_bloop",
            "title": "Classic Bloop",
            "title_tr": "Klasik Balon (WhatsApp Tarzı)",
            "desc": "Smooth upward pitch sweep — closest to a classic messaging bubble pop.",
            "desc_tr": "Yukarı kayan yumuşak frekans — klasik mesajlaşma balon patlamasına en yakın ton.",
            "vibe": "WhatsApp Tarzı · Dengeli",
            "duration": "0.11s",
            "emoji": "🫧",
            "recommended": True,
        },
        {
            "id": "pop_deep_bubble",
            "title": "Deep Water Bubble",
            "title_tr": "Tok Su Balonu",
            "desc": "Lower, rounder resonance — feels like a full water drop popping.",
            "desc_tr": "Daha tok ve yuvarlak rezonans — dolgun bir su kabarcığı patlaması hissi.",
            "vibe": "Sıcak & Tok",
            "duration": "0.13s",
            "emoji": "💧",
        },
        {
            "id": "pop_crisp_snap",
            "title": "Crisp Bubble Snap",
            "title_tr": "Hızlı & Canlı Pop",
            "desc": "Tight, high-energy pop — snappy and immediate response.",
            "desc_tr": "Çok hızlı ve canlı patlama — dokunduğunuz anda net tepki verir.",
            "vibe": "Hızlı & Dinamik",
            "duration": "0.09s",
            "emoji": "⚡",
        },
        {
            "id": "pop_double_bubble",
            "title": "Double Micro-Bubble",
            "title_tr": "Çift Kabarcık",
            "desc": "Two rapid micro-pops rising in pitch — playful and tactile.",
            "desc_tr": "Peş peşe yükselen iki minik kabarcık — dokunsal ve akılda kalıcı.",
            "vibe": "Çift Dokunuş",
            "duration": "0.13s",
            "emoji": "✨",
        },
        {
            "id": "pop_velvet_soft",
            "title": "Velvet Pop",
            "title_tr": "Kadife Balon",
            "desc": "Ultra-gentle, muted pop — subtle and soothing for night chats.",
            "desc_tr": "Çok yumuşak, kulak yormayan patlama — gece sohbetleri için ideal.",
            "vibe": "Yumuşak & Sakin",
            "duration": "0.12s",
            "emoji": "🌙",
        },
        {
            "id": "pop_crystal_drop",
            "title": "Crystal Droplet",
            "title_tr": "Kristal Balon",
            "desc": "Bright harmonic overtone — clean, modern and slightly glassy.",
            "desc_tr": "Parlak üst harmonikli damla — modern, temiz ve hafif cam dokunuşlu.",
            "vibe": "Modern & Parlak",
            "duration": "0.12s",
            "emoji": "💎",
        },
    ]


def load_b64(name: str) -> str:
    wav = CANDIDATES_DIR / f"{name}.wav"
    return base64.b64encode(wav.read_bytes()).decode()


def build() -> None:
    sounds = generate_candidates()
    js_sounds = "const SOUNDS = {\n"
    for s in sounds:
        js_sounds += f'  "{s["id"]}": "data:audio/wav;base64,{load_b64(s["id"])}",\n'
    js_sounds += "};\n"

    # Also embed current pluck_001 if present so user can A/B compare
    pluck_path = ROOT / "OpenLine" / "Resources" / "Sounds" / "pluck_001.wav"
    if pluck_path.exists():
        pluck_b64 = base64.b64encode(pluck_path.read_bytes()).decode()
        js_sounds += f'SOUNDS["pluck_001"] = "data:audio/wav;base64,{pluck_b64}";\n'

    meta_json = json.dumps({s["id"]: s for s in sounds}, ensure_ascii=False)

    page = f"""<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Open Line · Balon Patlaması Gönderim Sesi</title>
<style>
  :root {{
    --bg: #0d0d12;
    --card: #16161e;
    --card-hover: #1e1e2a;
    --accent: #EB0A07;
    --accent-glow: rgba(235, 10, 7, 0.25);
    --text: #e8e6e3;
    --text-dim: #8a8a9a;
    --border: #2a2a3a;
    --green: #34c759;
    --radius: 14px;
  }}
  * {{ margin: 0; padding: 0; box-sizing: border-box; }}
  body {{
    font-family: -apple-system, BlinkMacSystemFont, 'SF Pro Display', 'Segoe UI', system-ui, sans-serif;
    background: var(--bg);
    color: var(--text);
    min-height: 100vh;
    padding: 24px;
  }}
  .header {{ text-align: center; margin-bottom: 24px; }}
  .header .label {{
    font-size: 11px; letter-spacing: 2.5px; text-transform: uppercase;
    color: var(--accent); font-weight: 600; margin-bottom: 8px;
  }}
  .header h1 {{ font-size: 26px; font-weight: 700; margin-bottom: 6px; }}
  .header p {{
    font-size: 14px; color: var(--text-dim); max-width: 560px; margin: 0 auto; line-height: 1.5;
  }}
  .controls {{
    display: flex; justify-content: center; gap: 10px; margin-bottom: 20px; flex-wrap: wrap;
  }}
  .pill {{
    padding: 7px 16px; border-radius: 20px; border: 1px solid var(--border);
    background: var(--card); color: var(--text); font-size: 13px; cursor: pointer;
    transition: all .2s; user-select: none;
  }}
  .pill:hover {{ background: var(--card-hover); }}
  .pill.active {{ background: var(--accent); border-color: var(--accent); color: #fff; }}
  .volume-control {{
    display: flex; align-items: center; gap: 8px; justify-content: center; margin-bottom: 24px;
  }}
  .volume-control label {{ font-size: 13px; color: var(--text-dim); }}
  .volume-control input[type=range] {{
    -webkit-appearance: none; width: 140px; height: 4px; border-radius: 2px;
    background: var(--border); outline: none;
  }}
  .volume-control input[type=range]::-webkit-slider-thumb {{
    -webkit-appearance: none; width: 16px; height: 16px; border-radius: 50%;
    background: var(--accent); cursor: pointer;
  }}
  .grid {{
    display: grid; grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
    gap: 16px; max-width: 980px; margin: 0 auto 28px;
  }}
  .card {{
    background: var(--card); border: 2px solid var(--border); border-radius: var(--radius);
    padding: 20px; cursor: pointer; transition: all .25s ease; position: relative;
  }}
  .card:hover {{ background: var(--card-hover); border-color: #3a3a4a; transform: translateY(-2px); }}
  .card.selected {{ border-color: var(--accent); box-shadow: 0 0 20px var(--accent-glow); }}
  .card.recommended::after {{
    content: 'ÖNERİLEN'; position: absolute; top: 12px; right: 12px; font-size: 10px;
    font-weight: 700; letter-spacing: 1px; color: var(--green);
    background: rgba(52, 199, 89, 0.15); padding: 3px 8px; border-radius: 6px;
  }}
  .card-top {{ display: flex; align-items: center; gap: 14px; margin-bottom: 12px; }}
  .card-emoji {{
    font-size: 30px; width: 48px; height: 48px; display: flex; align-items: center;
    justify-content: center; background: rgba(255,255,255,0.05); border-radius: 12px; flex-shrink: 0;
  }}
  .card-title {{ font-size: 17px; font-weight: 600; line-height: 1.2; }}
  .card-vibe {{ font-size: 12px; color: var(--text-dim); margin-top: 2px; }}
  .card-desc {{ font-size: 13px; color: var(--text-dim); line-height: 1.5; margin-bottom: 14px; }}
  .card-footer {{ display: flex; align-items: center; justify-content: space-between; }}
  .card-duration {{ font-size: 12px; color: var(--text-dim); font-family: 'SF Mono', 'Consolas', monospace; }}
  .play-btn {{
    display: flex; align-items: center; gap: 6px; padding: 8px 18px; border-radius: 10px;
    border: none; background: rgba(255,255,255,0.08); color: var(--text);
    font-size: 13px; font-weight: 500; cursor: pointer; transition: all .2s;
  }}
  .play-btn:hover {{ background: rgba(255,255,255,0.14); }}
  .play-btn.playing {{ background: var(--accent); color: #fff; }}
  .chat-preview {{
    max-width: 420px; margin: 0 auto 24px; background: var(--card);
    border-radius: var(--radius); padding: 16px; border: 1px solid var(--border);
  }}
  .chat-preview h3 {{
    font-size: 13px; font-weight: 600; text-align: center; margin-bottom: 12px; color: var(--text-dim);
  }}
  .chat-bubble {{
    max-width: 82%; padding: 10px 14px; border-radius: 16px; font-size: 14px; line-height: 1.4; margin-bottom: 8px;
  }}
  .bubble-incoming {{
    background: rgba(255,255,255,0.08); border-bottom-left-radius: 4px; margin-right: auto;
  }}
  .bubble-outgoing {{
    background: var(--accent); color: #fff; border-bottom-right-radius: 4px;
    margin-left: auto; cursor: pointer; transition: transform .15s;
  }}
  .bubble-outgoing:hover {{ transform: scale(1.02); }}
  .bubble-outgoing:active {{ transform: scale(0.97); }}
  @keyframes sendPop {{
    0% {{ transform: scale(0.9); opacity: 0.5; }}
    60% {{ transform: scale(1.03); }}
    100% {{ transform: scale(1); opacity: 1; }}
  }}
  .bubble-sent {{ animation: sendPop .28s ease-out; }}
  .footer {{ text-align: center; padding: 16px; color: var(--text-dim); font-size: 12px; line-height: 1.6; }}
  .result-box {{
    display: none; max-width: 420px; margin: 0 auto 20px;
    background: rgba(52, 199, 89, 0.1); border: 1px solid var(--green);
    border-radius: var(--radius); padding: 14px; text-align: center; font-size: 14px; color: var(--green);
  }}
  .result-box.visible {{ display: block; }}
</style>
</head>
<body>

<div class="header">
  <div class="label">Open Line · Balon Patlaması Gönderim Sesi</div>
  <h1 id="pageTitle">6 Balon Patlaması Seçeneği</h1>
  <p id="pageDesc">WhatsApp tarzı balon patlaması (bubble pop) hissi veren 6 farklı özel ses. Kartlara tıklayarak seçip dinleyebilir, aşağıdaki sohbet balonlarıyla test edebilirsiniz.</p>
</div>

<div class="controls">
  <div class="pill active" data-lang="tr" onclick="setLang('tr')">🇹🇷 Türkçe</div>
  <div class="pill" data-lang="en" onclick="setLang('en')">🇬🇧 English</div>
  <div class="pill" onclick="playSound('pluck_001')">🎸 Mevcut Sesi Dinle (pluck_001)</div>
</div>

<div class="volume-control">
  <label>🔈</label>
  <input type="range" id="volumeSlider" min="0" max="100" value="75">
  <label>🔊</label>
  <span id="volumeLabel" style="font-size:12px;color:var(--text-dim);min-width:36px">75%</span>
</div>

<div class="grid" id="soundGrid"></div>

<div class="chat-preview">
  <h3 id="chatTitle">💬 Sohbet Önizlemesi — balonlara tıklayarak test edin</h3>
  <div class="chat-bubble bubble-incoming" id="incomingMsg">Simay'la ilk buluşmam bugün. Mert de "sen bana yaz" demişti.</div>
  <div class="chat-bubble bubble-outgoing" id="reply1" onclick="testSend(this)">
    <span id="reply1Text">Sorun değil, iyi şanslar.</span>
  </div>
  <div class="chat-bubble bubble-incoming" id="incomingMsg2" style="margin-top:4px">Köfte yedik ikimiz de.</div>
  <div class="chat-bubble bubble-outgoing" id="reply2" onclick="testSend(this)" style="margin-top:4px">
    <span id="reply2Text">İyi bari. Nasıl gidiyor?</span>
  </div>
</div>

<div class="result-box" id="resultBox"><strong id="resultText"></strong></div>

<div class="footer">
  Open Line özel sentezlenmiş CC0 balon sesleri (44.1 kHz / 16-bit WAV) · RomiToy Games
</div>

<script>
{js_sounds}
const SOUND_META = {meta_json};

let currentLang = 'tr';
let selectedId = 'pop_classic_bloop';
let audioCtx = null;
let volume = 0.75;
const audioCache = {{}};

function getAudioCtx() {{
  if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)();
  return audioCtx;
}}

async function playSound(id) {{
  const url = SOUNDS[id];
  if (!url) return;
  if (!audioCache[id]) {{
    const resp = await fetch(url);
    const buf = await resp.arrayBuffer();
    audioCache[id] = await getAudioCtx().decodeAudioData(buf);
  }}
  const ctx = getAudioCtx();
  const source = ctx.createBufferSource();
  source.buffer = audioCache[id];
  const gain = ctx.createGain();
  gain.gain.value = volume;
  source.connect(gain);
  gain.connect(ctx.destination);
  source.start(0);

  const btn = document.querySelector(`[data-play="${{id}}"]`);
  if (btn) {{
    btn.classList.add('playing');
    setTimeout(() => btn.classList.remove('playing'), 300);
  }}
}}

function selectCard(id) {{
  selectedId = id;
  renderGrid();
  playSound(id);
  const m = SOUND_META[id];
  const name = currentLang === 'tr' ? m.title_tr : m.title;
  const box = document.getElementById('resultBox');
  document.getElementById('resultText').textContent =
    currentLang === 'tr'
      ? `Seçili: "${{name}}" (${{id}}.wav) — Beğendiğiniz sesi bana yazın, hemen oyuna ekleyeyim.`
      : `Selected: "${{name}}" (${{id}}.wav) — Let me know your pick to add it to the game.`;
  box.classList.add('visible');
}}

function testSend(el) {{
  playSound(selectedId || 'pop_classic_bloop');
  el.classList.remove('bubble-sent');
  void el.offsetWidth;
  el.classList.add('bubble-sent');
}}

function setLang(lang) {{
  currentLang = lang;
  document.querySelectorAll('.pill[data-lang]').forEach(p => {{
    p.classList.toggle('active', p.dataset.lang === lang);
  }});
  document.getElementById('pageTitle').textContent =
    lang === 'tr' ? '6 Balon Patlaması Seçeneği' : '6 Bubble-Pop Send Sounds';
  document.getElementById('pageDesc').textContent =
    lang === 'tr'
      ? 'WhatsApp tarzı balon patlaması (bubble pop) hissi veren 6 farklı özel ses. Kartlara tıklayarak seçip dinleyebilir, aşağıdaki sohbet balonlarıyla test edebilirsiniz.'
      : '6 custom WhatsApp-style bubble pop send sounds. Click any card to preview and test with the chat bubbles below.';
  document.getElementById('chatTitle').textContent =
    lang === 'tr' ? '💬 Sohbet Önizlemesi — balonlara tıklayarak test edin' : '💬 Chat Preview — click bubbles to test';
  renderGrid();
}}

function renderGrid() {{
  const grid = document.getElementById('soundGrid');
  grid.innerHTML = '';
  Object.keys(SOUND_META).forEach(id => {{
    const m = SOUND_META[id];
    const title = currentLang === 'tr' ? m.title_tr : m.title;
    const desc = currentLang === 'tr' ? m.desc_tr : m.desc;
    const card = document.createElement('div');
    card.className = 'card' + (m.recommended ? ' recommended' : '') + (id === selectedId ? ' selected' : '');
    card.dataset.id = id;
    card.onclick = (e) => {{
      if (e.target.closest('.play-btn')) return;
      selectCard(id);
    }};
    card.innerHTML = `
      <div class="card-top">
        <div class="card-emoji">${{m.emoji}}</div>
        <div>
          <div class="card-title">${{title}}</div>
          <div class="card-vibe">${{m.vibe}} · ${{m.duration}}</div>
        </div>
      </div>
      <div class="card-desc">${{desc}}</div>
      <div class="card-footer">
        <span class="card-duration">${{id}}.wav</span>
        <button class="play-btn" data-play="${{id}}" onclick="event.stopPropagation(); selectCard('${{id}}')">
          ▶ ${{currentLang === 'tr' ? 'Dinle' : 'Play'}}
        </button>
      </div>
    `;
    grid.appendChild(card);
  }});
}}

document.getElementById('volumeSlider').addEventListener('input', (e) => {{
  volume = e.target.value / 100;
  document.getElementById('volumeLabel').textContent = e.target.value + '%';
}});

renderGrid();
</script>
</body>
</html>"""

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(page, encoding="utf-8")
    print(f"Wrote {OUT} ({OUT.stat().st_size:,} bytes)")


if __name__ == "__main__":
    build()
