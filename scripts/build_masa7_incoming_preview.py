#!/usr/bin/env python3
"""Build an interactive HTML preview for 6 Masa 7 final incoming sound candidates."""
import base64
import json
import pathlib
import wave

ROOT = pathlib.Path(__file__).resolve().parent.parent
CAND_DIR = ROOT / "assets" / "free" / "audio" / "masa7_incoming_candidates"
SOUNDS_DIR = ROOT / "OpenLine" / "Resources" / "Sounds"
OUT = ROOT / "tools" / "masa7_incoming_sound_preview.html"

CANDIDATES = [
    {
        "id": "drop_001",
        "title": "Hafif Damla (Drop 001)",
        "vibe": "Sıcak & Uyumlu · En Doğal Eşleşme",
        "desc": "drop_002 ile aynı aileden, biraz daha yumuşak ve tizliği dengeli damla sesi.",
        "emoji": "💧",
        "recommended": True,
    },
    {
        "id": "drop_004",
        "title": "Derin Damla (Drop 004)",
        "vibe": "Dolgun & Kapanış Hissi",
        "desc": "Daha tok ve yankılı su damlası — 3. mesajda doğal bir nokta koyma hissi verir.",
        "emoji": "🫧",
    },
    {
        "id": "glass_001",
        "title": "Yumuşak Cam (Glass 001)",
        "vibe": "Zarif & Kısa",
        "desc": "Eski glass_004'e göre çok daha kısa ve kibar bir cam dokunuşu.",
        "emoji": "🥂",
    },
    {
        "id": "glass_005",
        "title": "İnce Kristal (Glass 005)",
        "vibe": "Ultra Kısa & Temiz",
        "desc": "Çok kısa, dikkat dağıtmayan ince kristal tınısı.",
        "emoji": "✨",
    },
    {
        "id": "bong_001",
        "title": "Yumuşak Çınlama (Bong 001)",
        "vibe": "Sıcak Vurgu",
        "desc": "Kısa ve sıcak marimba/bong dokunuşu — son mesajı hafifçe öne çıkarır.",
        "emoji": "🔔",
    },
    {
        "id": "pluck_002",
        "title": "Akustik Tıngırdama (Pluck 002)",
        "vibe": "Samimi & Sohbet Havası",
        "desc": "Yumuşak akustik tel tınısı — Masa 7'nin sıcak atmosferine uyumlu.",
        "emoji": "🎸",
    },
]


def wav_dur(path: pathlib.Path) -> str:
    try:
        with wave.open(str(path), "rb") as wf:
            return f"{wf.getnframes() / wf.getframerate():.2f}s"
    except Exception:
        return "?"


def b64_uri(path: pathlib.Path) -> str:
    return "data:audio/wav;base64," + base64.b64encode(path.read_bytes()).decode()


def build() -> None:
    audio_map = {}
    items = []
    for c in CANDIDATES:
        p = CAND_DIR / f"{c['id']}.wav"
        audio_map[c["id"]] = b64_uri(p)
        items.append({**c, "duration": wav_dur(p)})

    # Reference sounds
    for ref in ("drop_002", "glass_004"):
        rp = SOUNDS_DIR / f"{ref}.wav"
        if rp.exists():
            audio_map[ref] = b64_uri(rp)

    page = f"""<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Open Line · Masa 7 Son Gelen Mesaj Sesi</title>
<style>
  :root {{
    --bg: #0f0b0e;
    --card: #1a1318;
    --card-hover: #241921;
    --accent: #e06c75;
    --rose: #EB0A07;
    --text: #f3ecee;
    --dim: #a6959b;
    --border: #33242d;
    --green: #34c759;
  }}
  * {{ box-sizing: border-box; margin: 0; padding: 0; }}
  body {{
    font-family: -apple-system, BlinkMacSystemFont, 'SF Pro Display', 'Segoe UI', system-ui, sans-serif;
    background: var(--bg); color: var(--text); padding: 28px 20px 56px; max-width: 1020px; margin: 0 auto;
  }}
  .header {{ text-align: center; margin-bottom: 24px; }}
  .label {{ font-size: 11px; letter-spacing: 2.2px; text-transform: uppercase; color: var(--accent); font-weight: 700; margin-bottom: 6px; }}
  h1 {{ font-size: 26px; font-weight: 700; margin-bottom: 8px; }}
  .sub {{ font-size: 14px; color: var(--dim); max-width: 620px; margin: 0 auto; line-height: 1.5; }}
  .toolbar {{
    display: flex; justify-content: center; align-items: center; gap: 10px; flex-wrap: wrap; margin: 20px 0 26px;
  }}
  .pill {{
    padding: 8px 16px; border-radius: 999px; border: 1px solid var(--border);
    background: var(--card); color: var(--text); font-size: 13px; cursor: pointer; transition: all .15s;
  }}
  .pill:hover {{ background: var(--card-hover); }}
  .pill.primary {{ background: var(--accent); border-color: var(--accent); color: #160c10; font-weight: 600; }}
  .grid {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(300px, 1fr)); gap: 14px; margin-bottom: 28px; }}
  .card {{
    background: var(--card); border: 2px solid var(--border); border-radius: 14px;
    padding: 18px; cursor: pointer; transition: all .2s; position: relative;
  }}
  .card:hover {{ background: var(--card-hover); transform: translateY(-2px); }}
  .card.selected {{ border-color: var(--accent); box-shadow: 0 0 20px rgba(224,108,117,0.22); }}
  .card.recommended::after {{
    content: 'ÖNERİLEN'; position: absolute; top: 12px; right: 12px; font-size: 10px; font-weight: 700;
    color: var(--green); background: rgba(52,199,89,0.14); padding: 3px 8px; border-radius: 6px;
  }}
  .top {{ display: flex; align-items: center; gap: 12px; margin-bottom: 10px; }}
  .emoji {{ font-size: 28px; width: 46px; height: 46px; display: flex; align-items: center; justify-content: center; background: rgba(255,255,255,0.05); border-radius: 11px; }}
  .title {{ font-size: 16px; font-weight: 600; }}
  .vibe {{ font-size: 12px; color: var(--dim); margin-top: 2px; }}
  .desc {{ font-size: 13px; color: var(--dim); line-height: 1.45; margin-bottom: 14px; }}
  .footer-row {{ display: flex; align-items: center; justify-content: space-between; gap: 8px; }}
  .meta {{ font-size: 11px; color: var(--dim); font-family: 'SF Mono', Consolas, monospace; }}
  .btn-group {{ display: flex; gap: 8px; }}
  .btn {{
    padding: 7px 12px; border-radius: 9px; border: none; background: rgba(255,255,255,0.08);
    color: var(--text); font-size: 12px; font-weight: 600; cursor: pointer;
  }}
  .btn:hover {{ background: rgba(255,255,255,0.15); }}
  .btn.seq {{ background: rgba(224,108,117,0.18); color: #ffb3ba; }}
  .sim-box {{
    max-width: 440px; margin: 0 auto; background: var(--card); border: 1px solid var(--border);
    border-radius: 16px; padding: 18px;
  }}
  .sim-head {{ font-size: 13px; font-weight: 600; color: var(--dim); text-align: center; margin-bottom: 14px; }}
  .bubble {{
    background: rgba(255,255,255,0.07); border: 1px solid rgba(255,255,255,0.08);
    padding: 10px 14px; border-radius: 14px; border-bottom-left-radius: 4px;
    font-size: 14px; line-height: 1.4; margin-bottom: 8px; opacity: 0.45; transition: all .2s;
  }}
  .bubble.lit {{ opacity: 1; border-color: var(--accent); background: rgba(224,108,117,0.14); }}
  .bubble small {{ display: block; font-size: 10px; color: var(--dim); margin-top: 4px; font-family: monospace; }}
  .sim-btn {{
    width: 100%; margin-top: 10px; padding: 11px; border-radius: 11px; border: none;
    background: var(--accent); color: #160c10; font-size: 14px; font-weight: 700; cursor: pointer;
  }}
</style>
</head>
<body>
  <div class="header">
    <div class="label">Open Line · Masa 7 Gelen Mesaj Sesi</div>
    <h1>Son Gelen Mesaj İçin 6 Seçenek</h1>
    <p class="sub">Yeni düzen: İlk 2 gelen mesajda <strong>drop_002</strong> çalar, <strong>drop_003</strong> kaldırılır. 3. (son) gelen mesajda ise aşağıdan seçeceğiniz ses çalar.</p>
  </div>

  <div class="toolbar">
    <button class="pill" onclick="playOne('drop_002')">1️⃣ İlk 2 Mesaj (drop_002)</button>
    <button class="pill" onclick="playOne('glass_004')">🕰️ Eski Son Ses (glass_004)</button>
    <div class="pill" style="cursor:default">🔈 <input type="range" id="vol" min="0" max="100" value="75" style="vertical-align:middle;accent-color:var(--accent)"> <span id="volTxt">75%</span></div>
  </div>

  <div class="grid" id="grid"></div>

  <div class="sim-box">
    <div class="sim-head">💬 3 Mesajlık Akış Simülasyonu (Masa 7)</div>
    <div class="bubble" id="b1">MERT LÜTFEN BAK. Ben Atacan, Masa 7'den gizlice yazıyorum.<small>1. mesaj → drop_002.wav</small></div>
    <div class="bubble" id="b2">Garson 'Suyu buzlu mu istersiniz?' dedi, heyecandan donduk kaldık!<small>2. mesaj → drop_002.wav</small></div>
    <div class="bubble" id="b3">Düğünde hattın çekmiyor diye buraya yazdım. Taktik ver!!<small id="b3tag">3. mesaj → seçili ses</small></div>
    <button class="sim-btn" onclick="playSequence(selectedId)">▶ 3 Mesajı Sırayla Dinle (1 → 2 → 3)</button>
  </div>

<script>
const AUDIO = {json.dumps(audio_map)};
const ITEMS = {json.dumps(items, ensure_ascii=False)};

let selectedId = 'drop_001';
let volume = 0.75;
let ctx = null;
const cache = {{}};

function getCtx() {{
  if (!ctx) ctx = new (window.AudioContext || window.webkitAudioContext)();
  return ctx;
}}

async function playOne(id) {{
  const uri = AUDIO[id];
  if (!uri) return;
  if (!cache[id]) {{
    const r = await fetch(uri);
    cache[id] = await getCtx().decodeAudioData(await r.arrayBuffer());
  }}
  const c = getCtx();
  const s = c.createBufferSource();
  s.buffer = cache[id];
  const g = c.createGain();
  g.gain.value = volume;
  s.connect(g);
  g.connect(c.destination);
  s.start(0);
}}

function selectCard(id) {{
  selectedId = id;
  document.getElementById('b3tag').textContent = `3. mesaj → ${{id}}.wav`;
  render();
  playOne(id);
}}

async function playSequence(finalId) {{
  selectedId = finalId;
  document.getElementById('b3tag').textContent = `3. mesaj → ${{finalId}}.wav`;
  render();
  const steps = [['b1', 'drop_002'], ['b2', 'drop_002'], ['b3', finalId]];
  ['b1','b2','b3'].forEach(k => document.getElementById(k).classList.remove('lit'));
  for (let i = 0; i < steps.length; i++) {{
    const [elId, snd] = steps[i];
    setTimeout(() => {{
      ['b1','b2','b3'].forEach(k => document.getElementById(k).classList.remove('lit'));
      document.getElementById(elId).classList.add('lit');
      playOne(snd);
    }}, i * 520);
  }}
}}

function render() {{
  const grid = document.getElementById('grid');
  grid.innerHTML = '';
  ITEMS.forEach(it => {{
    const card = document.createElement('div');
    card.className = 'card' + (it.recommended ? ' recommended' : '') + (it.id === selectedId ? ' selected' : '');
    card.onclick = () => selectCard(it.id);
    card.innerHTML = `
      <div class="top">
        <div class="emoji">${{it.emoji}}</div>
        <div>
          <div class="title">${{it.title}}</div>
          <div class="vibe">${{it.vibe}} · ${{it.duration}}</div>
        </div>
      </div>
      <div class="desc">${{it.desc}}</div>
      <div class="footer-row">
        <span class="meta">${{it.id}}.wav</span>
        <div class="btn-group">
          <button class="btn" type="button" onclick="event.stopPropagation(); selectCard('${{it.id}}')">▶ Tek</button>
          <button class="btn seq" type="button" onclick="event.stopPropagation(); playSequence('${{it.id}}')">1·2·3</button>
        </div>
      </div>
    `;
    grid.appendChild(card);
  }});
}}

document.getElementById('vol').addEventListener('input', e => {{
  volume = e.target.value / 100;
  document.getElementById('volTxt').textContent = e.target.value + '%';
}});

render();
</script>
</body>
</html>"""

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(page, encoding="utf-8")
    print(f"Wrote {OUT} ({OUT.stat().st_size:,} bytes)")


if __name__ == "__main__":
    build()
