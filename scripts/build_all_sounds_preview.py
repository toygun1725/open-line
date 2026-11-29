#!/usr/bin/env python3
"""Build a self-contained HTML preview of all WAV sounds with matching UI screenshots."""
import base64
import json
import pathlib
import wave

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOUNDS_DIR = ROOT / "OpenLine" / "Resources" / "Sounds"
SHOTS_DIR = ROOT / "tools" / "design-review"
OUT = ROOT / "tools" / "all_sounds_preview.html"

SCREENSHOTS = {
    "masa7": ("masa-7-two-choices.png", "Masa 7 · Sohbet & Cevaplar"),
    "kuzey": ("kuzey-sirti.png", "Kuzey Sırtı · Uydu Sohbeti"),
    "notif": ("bildirim-temalari.png", "Kilit Ekranı & Bildirimler"),
    "home": ("midday-centered.png", "Ana Menü · Hat Seçimi"),
    "settings": ("settings.png", "Ayarlar & Tercihler"),
    "night": ("night.png", "Gece Görünümü"),
}

SOUND_CATALOG = [
    {
        "file": "pop_crisp_snap.wav",
        "category": "Giden Mesaj & Navigasyon",
        "title": "Mesaj Gönderim (Aktif)",
        "usage": "playOutgoingReply() · Cevap balonuna dokununca · vol 0.45",
        "screen": "masa7",
        "active": True,
    },
    {
        "file": "maximize_008.wav",
        "category": "Giden Mesaj & Navigasyon",
        "title": "Sohbete Giriş",
        "usage": "playChatEnter() · Ana menüden sohbete girerken · vol 0.44",
        "screen": "home",
        "active": True,
    },
    {
        "file": "minimize_008.wav",
        "category": "Giden Mesaj & Navigasyon",
        "title": "Sohbetten Çıkış",
        "usage": "playChatExit() · Sohbetten ana menüye dönerken · vol 0.44",
        "screen": "home",
        "active": True,
    },
    {
        "file": "click2.wav",
        "category": "Giden Mesaj & Navigasyon",
        "title": "Genel Dokunuş",
        "usage": "playClick() · Ayarlar & buton tıklamaları · vol 0.40",
        "screen": "settings",
        "active": True,
    },
    {
        "file": "switch2.wav",
        "category": "Giden Mesaj & Navigasyon",
        "title": "Sekme / Anahtar Geçişi",
        "usage": "playSwitch() & genel yedek · vol 0.48",
        "screen": "settings",
        "active": True,
    },
    {
        "file": "drop_002.wav",
        "category": "Gelen Mesaj · Masa 7",
        "title": "Masa 7 Gelen #1 (İlk 2 Mesaj)",
        "usage": "playIncomingMessage(.warmRose) · İlk 2 mesajda · vol 0.42",
        "screen": "masa7",
        "active": True,
    },
    {
        "file": "drop_004.wav",
        "category": "Gelen Mesaj · Masa 7",
        "title": "Masa 7 Gelen #2 (Son Mesaj)",
        "usage": "playIncomingMessage(.warmRose) · 3. ve sonraki mesajlarda · vol 0.42",
        "screen": "masa7",
        "active": True,
    },
    {
        "file": "select_002.wav",
        "category": "Gelen Mesaj · Kuzey Sırtı",
        "title": "Kuzey Sırtı Gelen #1",
        "usage": "playIncomingMessage(.iceBlue) · vol 0.40",
        "screen": "kuzey",
        "active": True,
    },
    {
        "file": "select_004.wav",
        "category": "Gelen Mesaj · Kuzey Sırtı",
        "title": "Kuzey Sırtı Gelen #2",
        "usage": "playIncomingMessage(.iceBlue) · vol 0.40",
        "screen": "kuzey",
        "active": True,
    },
    {
        "file": "tick_001.wav",
        "category": "Gelen Mesaj · Kuzey Sırtı",
        "title": "Kuzey Sırtı Gelen #3",
        "usage": "playIncomingMessage(.iceBlue) · vol 0.40",
        "screen": "kuzey",
        "active": True,
    },
    {
        "file": "notif_warm_rose.wav",
        "category": "Bildirimler (Kilit Ekranı)",
        "title": "Masa 7 Bildirim Sesi",
        "usage": "iOS Local Notification · warm_rose",
        "screen": "notif",
        "active": True,
    },
    {
        "file": "notif_ice_blue.wav",
        "category": "Bildirimler (Kilit Ekranı)",
        "title": "Kuzey Sırtı Bildirim Sesi",
        "usage": "iOS Local Notification · ice_blue",
        "screen": "notif",
        "active": True,
    },
    {
        "file": "maximize_006.wav",
        "category": "Sistem & Final",
        "title": "Bekleme Atlama / -15 dk",
        "usage": "playSkipWait() · Reklam/Tam Erişim bekleme geçişi · vol 0.45",
        "screen": "masa7",
        "active": True,
    },
    {
        "file": "confirmation_002.wav",
        "category": "Sistem & Final",
        "title": "Başarı / Perde Açılışı / İyi Final",
        "usage": "playActUnlocked() · playEnding(false) · playSystemAlert(.success)",
        "screen": "masa7",
        "active": True,
    },
    {
        "file": "minimize_006.wav",
        "category": "Sistem & Final",
        "title": "Kötü Final",
        "usage": "playEnding(isNegative: true) · vol 0.50",
        "screen": "night",
        "active": True,
    },
    {
        "file": "error_004.wav",
        "category": "Sistem & Final",
        "title": "Kritik Sistem Uyarısı",
        "usage": "playSystemAlert(.critical) · vol 0.42",
        "screen": "kuzey",
        "active": True,
    },
    {
        "file": "glitch_001.wav",
        "category": "Sistem & Final",
        "title": "Parazit / Uyarı #1",
        "usage": "glitchLevel >= 2 & playSystemAlert(.warning) · vol 0.26–0.30",
        "screen": "kuzey",
        "active": True,
    },
    {
        "file": "glitch_003.wav",
        "category": "Sistem & Final",
        "title": "Parazit #2",
        "usage": "glitchLevel >= 2 · vol 0.30",
        "screen": "kuzey",
        "active": True,
    },
    {
        "file": "drop_003.wav",
        "category": "Yedek / Eski Sesler",
        "title": "Eski Masa 7 Gelen #2",
        "usage": "Kaldırıldı — artık kullanılmıyor",
        "screen": "masa7",
        "active": False,
    },
    {
        "file": "glass_004.wav",
        "category": "Yedek / Eski Sesler",
        "title": "Eski Masa 7 Gelen #3",
        "usage": "Yerine drop_004.wav getirildi — artık kullanılmıyor",
        "screen": "masa7",
        "active": False,
    },
    {
        "file": "pluck_001.wav",
        "category": "Yedek / Eski Sesler",
        "title": "Eski Masa 7 Gönderim",
        "usage": "Eski playOutgoingReply(.warmRose) — artık kullanılmıyor",
        "screen": "masa7",
        "active": False,
    },
    {
        "file": "switch_002.wav",
        "category": "Yedek / Eski Sesler",
        "title": "Eski Kuzey Sırtı Gönderim",
        "usage": "Eski playOutgoingReply(.iceBlue) — artık kullanılmıyor",
        "screen": "kuzey",
        "active": False,
    },
    {
        "file": "click1.wav",
        "category": "Yedek / Eski Sesler",
        "title": "Yedek Tıklama",
        "usage": "playIncomingMessage() havuzu boşsa yedek",
        "screen": "home",
        "active": False,
    },
    {
        "file": "rollover1.wav",
        "category": "Yedek / Eski Sesler",
        "title": "Yedek Rollover",
        "usage": "playIncomingMessage() havuzu boşsa yedek",
        "screen": "home",
        "active": False,
    },
]


def wav_duration(path: pathlib.Path) -> str:
    try:
        with wave.open(str(path), "rb") as wf:
            return f"{wf.getnframes() / wf.getframerate():.2f}s"
    except Exception:
        return "?"


def load_screenshots() -> dict:
    shots = {}
    for key, (filename, caption) in SCREENSHOTS.items():
        p = SHOTS_DIR / filename
        if p.exists():
            b64 = base64.b64encode(p.read_bytes()).decode()
            shots[key] = {
                "src": f"data:image/png;base64,{b64}",
                "caption": caption,
            }
    return shots


def build() -> None:
    audio_map = {}
    items = []
    seen = set()

    for entry in SOUND_CATALOG:
        p = SOUNDS_DIR / entry["file"]
        if not p.exists():
            continue
        seen.add(entry["file"])
        audio_map[entry["file"]] = "data:audio/wav;base64," + base64.b64encode(p.read_bytes()).decode()
        items.append({
            **entry,
            "duration": wav_duration(p),
            "size_kb": round(p.stat().st_size / 1024, 1),
        })

    for p in sorted(SOUNDS_DIR.glob("*.wav")):
        if p.name not in seen:
            audio_map[p.name] = "data:audio/wav;base64," + base64.b64encode(p.read_bytes()).decode()
            items.append({
                "file": p.name,
                "category": "Diğer",
                "title": p.stem,
                "usage": "Klasörde bulunan ek ses dosyası",
                "screen": "home",
                "active": False,
                "duration": wav_duration(p),
                "size_kb": round(p.stat().st_size / 1024, 1),
            })

    shots_json = json.dumps(load_screenshots(), ensure_ascii=False)
    audio_json = json.dumps(audio_map)
    items_json = json.dumps(items, ensure_ascii=False)

    html = f"""<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Open Line · Tüm Oyun Sesleri ve Ekranları ({len(items)} Ses)</title>
<style>
  :root {{
    --bg: #0b0b10;
    --card: #15151e;
    --card-hover: #1c1c28;
    --accent: #EB0A07;
    --text: #eceae6;
    --dim: #8f8fa0;
    --border: #262636;
    --green: #34c759;
    --muted: #6c6c7a;
  }}
  * {{ box-sizing: border-box; margin: 0; padding: 0; }}
  body {{
    font-family: -apple-system, BlinkMacSystemFont, 'SF Pro Display', 'Segoe UI', system-ui, sans-serif;
    background: var(--bg);
    color: var(--text);
    padding: 28px 20px 56px;
    max-width: 1180px;
    margin: 0 auto;
  }}
  .header {{ text-align: center; margin-bottom: 22px; }}
  .label {{
    font-size: 11px; letter-spacing: 2.2px; text-transform: uppercase;
    color: var(--accent); font-weight: 700; margin-bottom: 6px;
  }}
  h1 {{ font-size: 27px; font-weight: 700; margin-bottom: 6px; }}
  .sub {{ font-size: 14px; color: var(--dim); }}
  .toolbar {{
    display: flex; justify-content: center; align-items: center; gap: 12px;
    flex-wrap: wrap; margin: 20px 0 28px;
  }}
  .vol-wrap {{ display: flex; align-items: center; gap: 8px; font-size: 13px; color: var(--dim); margin-left: 8px; }}
  input[type=range] {{ accent-color: var(--accent); width: 135px; cursor: pointer; }}
  .filter-btn {{
    padding: 7px 15px; border-radius: 999px; border: 1px solid var(--border);
    background: var(--card); color: var(--text); font-size: 12px; cursor: pointer; transition: all .15s;
  }}
  .filter-btn.active {{ background: var(--accent); border-color: var(--accent); color: #fff; }}
  .section {{ margin-bottom: 32px; }}
  .section-title {{
    font-size: 13px; font-weight: 700; text-transform: uppercase; letter-spacing: 1.2px;
    color: var(--dim); margin-bottom: 14px;
    border-left: 3px solid var(--accent); padding-left: 10px;
  }}
  .grid {{
    display: grid; grid-template-columns: repeat(auto-fill, minmax(350px, 1fr)); gap: 14px;
  }}
  .card {{
    background: var(--card); border: 1px solid var(--border); border-radius: 14px;
    padding: 12px; display: flex; align-items: stretch; gap: 14px;
    cursor: pointer; transition: all .18s;
  }}
  .card:hover {{ background: var(--card-hover); border-color: #3d3d52; transform: translateY(-1px); }}
  .card.playing {{ border-color: var(--accent); box-shadow: 0 0 18px rgba(235, 10, 7, 0.30); }}
  .thumb-wrap {{
    flex-shrink: 0; width: 72px; border-radius: 10px; overflow: hidden;
    border: 1px solid rgba(255,255,255,0.1); background: #09090d; position: relative;
    cursor: zoom-in;
  }}
  .thumb-wrap img {{
    width: 100%; height: 128px; object-fit: cover; object-position: top center; display: block;
    transition: transform .2s;
  }}
  .thumb-wrap:hover img {{ transform: scale(1.05); }}
  .thumb-zoom {{
    position: absolute; bottom: 4px; right: 4px; font-size: 10px; padding: 2px 5px;
    border-radius: 4px; background: rgba(0,0,0,0.65); color: #fff;
  }}
  .card-body {{
    flex: 1; min-width: 0; display: flex; flex-direction: column; justify-content: space-between;
    padding: 2px 0;
  }}
  .title-row {{ display: flex; align-items: center; gap: 8px; margin-bottom: 4px; flex-wrap: wrap; }}
  .title {{ font-size: 15px; font-weight: 600; }}
  .badge {{
    font-size: 10px; font-weight: 700; padding: 2px 6px; border-radius: 5px;
    text-transform: uppercase; letter-spacing: .5px;
  }}
  .badge.active {{ background: rgba(52, 199, 89, 0.14); color: var(--green); }}
  .badge.legacy {{ background: rgba(140, 140, 160, 0.14); color: var(--muted); }}
  .screen-tag {{ font-size: 11px; color: #c7c5d2; margin-bottom: 4px; }}
  .usage {{ font-size: 12px; color: var(--dim); line-height: 1.38; margin-bottom: 8px; }}
  .bottom-row {{ display: flex; align-items: center; justify-content: space-between; gap: 8px; }}
  .meta {{ font-size: 11px; color: var(--muted); font-family: 'SF Mono', Consolas, monospace; }}
  .play-btn {{
    padding: 7px 14px; border-radius: 9px; border: none;
    background: rgba(255,255,255,0.09); color: var(--text); font-size: 12px; font-weight: 600;
    cursor: pointer; transition: all .15s; flex-shrink: 0;
  }}
  .card:hover .play-btn {{ background: rgba(255,255,255,0.16); }}
  .card.playing .play-btn {{ background: var(--accent); color: #fff; }}

  /* Lightbox */
  .lightbox {{
    display: none; position: fixed; inset: 0; background: rgba(0,0,0,0.82);
    backdrop-filter: blur(8px); z-index: 999; align-items: center; justify-content: center;
    padding: 24px; cursor: zoom-out;
  }}
  .lightbox.open {{ display: flex; }}
  .lightbox-inner {{ text-align: center; max-width: 92vw; max-height: 92vh; }}
  .lightbox-inner img {{
    max-height: 82vh; max-width: 88vw; border-radius: 18px;
    box-shadow: 0 20px 60px rgba(0,0,0,0.6); border: 1px solid rgba(255,255,255,0.14);
  }}
  .lightbox-cap {{ margin-top: 12px; font-size: 14px; color: #ddd; }}
</style>
</head>
<body>
  <div class="header">
    <div class="label">Open Line · Ses ve Ekran Envanteri</div>
    <h1>Oyundaki Tüm Sesler ({len(items)} WAV)</h1>
    <p class="sub">Karta tıklayarak sesi dinleyin, sol taraftaki ekran görüntüsüne tıklayarak ilgili oyun ekranını büyütün.</p>
  </div>

  <div class="toolbar">
    <button class="filter-btn active" onclick="setFilter('all', this)">Tümü ({len(items)})</button>
    <button class="filter-btn" onclick="setFilter('active', this)">Aktif Kullanılanlar</button>
    <button class="filter-btn" onclick="setFilter('legacy', this)">Yedek / Eski</button>
    <div class="vol-wrap">
      <span>🔈</span>
      <input type="range" id="vol" min="0" max="100" value="75">
      <span id="volTxt">75%</span>
    </div>
  </div>

  <div id="root"></div>

  <div class="lightbox" id="lightbox" onclick="closeLightbox()">
    <div class="lightbox-inner">
      <img id="lbImg" src="" alt="">
      <div class="lightbox-cap" id="lbCap"></div>
    </div>
  </div>

<script>
const SHOTS = {shots_json};
const AUDIO_DATA = {audio_json};
const ITEMS = {items_json};

let filterMode = 'all';
let volume = 0.75;
let ctx = null;
const cache = {{}};

function getCtx() {{
  if (!ctx) ctx = new (window.AudioContext || window.webkitAudioContext)();
  return ctx;
}}

async function playFile(file, cardEl) {{
  const uri = AUDIO_DATA[file];
  if (!uri) return;
  if (!cache[file]) {{
    const res = await fetch(uri);
    const buf = await res.arrayBuffer();
    cache[file] = await getCtx().decodeAudioData(buf);
  }}
  const c = getCtx();
  const src = c.createBufferSource();
  src.buffer = cache[file];
  const gain = c.createGain();
  gain.gain.value = volume;
  src.connect(gain);
  gain.connect(c.destination);
  src.start(0);

  if (cardEl) {{
    cardEl.classList.add('playing');
    setTimeout(() => cardEl.classList.remove('playing'), Math.max(260, cache[file].duration * 1000));
  }}
}}

function openLightbox(shotKey, e) {{
  e.stopPropagation();
  const s = SHOTS[shotKey];
  if (!s) return;
  document.getElementById('lbImg').src = s.src;
  document.getElementById('lbCap').textContent = s.caption;
  document.getElementById('lightbox').classList.add('open');
}}

function closeLightbox() {{
  document.getElementById('lightbox').classList.remove('open');
}}

function setFilter(mode, btn) {{
  filterMode = mode;
  document.querySelectorAll('.filter-btn').forEach(b => b.classList.remove('active'));
  btn.classList.add('active');
  render();
}}

function render() {{
  const root = document.getElementById('root');
  root.innerHTML = '';

  const filtered = ITEMS.filter(it => {{
    if (filterMode === 'active') return it.active;
    if (filterMode === 'legacy') return !it.active;
    return true;
  }});

  const groups = new Map();
  for (const it of filtered) {{
    if (!groups.has(it.category)) groups.set(it.category, []);
    groups.get(it.category).push(it);
  }}

  for (const [cat, list] of groups.entries()) {{
    const sec = document.createElement('div');
    sec.className = 'section';
    sec.innerHTML = `<div class="section-title">${{cat}} (${{list.length}})</div>`;
    const grid = document.createElement('div');
    grid.className = 'grid';

    for (const it of list) {{
      const shot = SHOTS[it.screen] || SHOTS.home;
      const card = document.createElement('div');
      card.className = 'card';
      card.onclick = () => playFile(it.file, card);
      card.innerHTML = `
        <div class="thumb-wrap" onclick="openLightbox('${{it.screen}}', event)" title="Ekranı büyüt">
          <img src="${{shot ? shot.src : ''}}" alt="${{shot ? shot.caption : ''}}">
          <span class="thumb-zoom">🔍</span>
        </div>
        <div class="card-body">
          <div>
            <div class="title-row">
              <span class="title">${{it.title}}</span>
              <span class="badge ${{it.active ? 'active' : 'legacy'}}">${{it.active ? 'Aktif' : 'Yedek / Eski'}}</span>
            </div>
            <div class="screen-tag">📱 ${{shot ? shot.caption : ''}}</div>
            <div class="usage">${{it.usage}}</div>
          </div>
          <div class="bottom-row">
            <span class="meta">${{it.file}} · ${{it.duration}}</span>
            <button class="play-btn" type="button">▶ Dinle</button>
          </div>
        </div>
      `;
      grid.appendChild(card);
    }}
    sec.appendChild(grid);
    root.appendChild(sec);
  }}
}}

document.getElementById('vol').addEventListener('input', (e) => {{
  volume = e.target.value / 100;
  document.getElementById('volTxt').textContent = e.target.value + '%';
}});

document.addEventListener('keydown', (e) => {{
  if (e.key === 'Escape') closeLightbox();
}});

render();
</script>
</body>
</html>"""

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(html, encoding="utf-8")
    print(f"Wrote {OUT} ({OUT.stat().st_size:,} bytes, {len(items)} sounds)")


if __name__ == "__main__":
    build()
