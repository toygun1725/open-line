#!/usr/bin/env python3
"""Build an interactive HTML preview comparing 3 cleaner spacing variants of the 1+4 chat header."""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "tools" / "chat_header_preview.html"

HTML = r"""<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Open Line · 1 + 4 Üst Bar · Ferah Yerleşim Seçenekleri</title>
<style>
  :root {
    --bg: #08090e;
    --panel: #131520;
    --border: #25283a;
    --text: #f3f4f6;
    --dim: #9aa0b4;
    --rose: #F0B4BB;
    --ice: #9BCBE7;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, 'SF Pro Display', 'Segoe UI', system-ui, sans-serif;
    background: radial-gradient(circle at 50% 0%, #191d2e 0%, #08090e 66%);
    color: var(--text);
    min-height: 100vh;
    padding: 26px 20px 64px;
    max-width: 1120px;
    margin: 0 auto;
  }
  .header { text-align: center; margin-bottom: 18px; }
  .label {
    font-size: 11px; letter-spacing: 2.3px; text-transform: uppercase;
    color: var(--rose); font-weight: 700; margin-bottom: 6px;
  }
  h1 { font-size: 25px; font-weight: 700; margin-bottom: 8px; }
  .sub { font-size: 14px; color: var(--dim); max-width: 660px; margin: 0 auto; line-height: 1.5; }

  .toolbar {
    display: flex; flex-wrap: wrap; justify-content: center; align-items: center; gap: 10px;
    background: var(--panel); border: 1px solid var(--border);
    padding: 12px 16px; border-radius: 16px; margin: 20px 0 28px;
  }
  .group { display: flex; align-items: center; gap: 6px; padding: 0 6px; }
  .group + .group { border-left: 1px solid var(--border); padding-left: 14px; }
  .g-lbl { font-size: 11px; color: var(--dim); text-transform: uppercase; letter-spacing: 0.7px; margin-right: 2px; }
  .pill {
    padding: 6px 12px; border-radius: 999px; border: 1px solid var(--border);
    background: #1a1d2b; color: var(--text); font-size: 12px; font-weight: 500;
    cursor: pointer; transition: all .15s;
  }
  .pill:hover { border-color: #424966; }
  .pill.on { background: #f3f4f6; color: #0b0d14; border-color: #f3f4f6; font-weight: 700; }
  .pill.on-rose { background: var(--rose); color: #1a0d12; border-color: var(--rose); font-weight: 700; }
  .pill.on-ice { background: var(--ice); color: #0a1824; border-color: var(--ice); font-weight: 700; }
  .pill.on-green { background: #4ade80; color: #062110; border-color: #4ade80; font-weight: 700; }
  .pill.on-amber { background: #fbbf24; color: #241604; border-color: #fbbf24; font-weight: 700; }
  .pill.on-red { background: #f87171; color: #240707; border-color: #f87171; font-weight: 700; }

  .grid {
    display: grid; grid-template-columns: repeat(auto-fit, minmax(393px, 1fr)); gap: 20px;
    justify-items: center;
  }
  .v-card {
    width: 393px; max-width: 100%;
    background: var(--panel); border: 2px solid var(--border); border-radius: 24px;
    padding: 14px; cursor: pointer; transition: all .2s;
  }
  .v-card:hover { border-color: #3e4564; transform: translateY(-2px); }
  .v-card.selected { border-color: var(--rose); box-shadow: 0 0 24px rgba(240,180,187,0.16); }
  .v-head { display: flex; justify-content: space-between; align-items: flex-start; gap: 8px; margin-bottom: 10px; padding: 0 2px; }
  .v-title { font-size: 14.5px; font-weight: 700; }
  .v-desc { font-size: 11.5px; color: var(--dim); margin-top: 2px; line-height: 1.4; }
  .badge {
    font-size: 10px; font-weight: 700; padding: 3px 7px; border-radius: 6px;
    background: rgba(74, 222, 128, 0.14); color: #4ade80; text-transform: uppercase; flex-shrink: 0;
  }

  .phone-slice {
    border-radius: 20px; padding: 11px 11px 15px;
    border: 1px solid rgba(255,255,255,0.08);
    overflow: hidden;
  }
  .rose-night { background: radial-gradient(circle at 20% 0%, #3d212e 0%, #1a1016 55%, #120b0f 100%); }
  .rose-day { background: linear-gradient(165deg, #c699a2 0%, #9b6c77 52%, #6d4753 100%); }
  .ice-night { background: radial-gradient(circle at 25% 0%, #1b364d 0%, #0d1a26 58%, #09121b 100%); }
  .ice-day { background: linear-gradient(165deg, #8cb4cf 0%, #5b85a4 52%, #395c78 100%); }

  .bar {
    border-radius: 22px;
    background: rgba(38, 24, 32, 0.76);
    backdrop-filter: blur(20px);
    border: 1px solid rgba(255,255,255,0.24);
    box-shadow: 0 10px 26px rgba(0,0,0,0.30);
    color: #fff;
    padding: 10px 10px 11px;
  }
  .ice-bg .bar { background: rgba(18, 36, 52, 0.78); }
  .day-bg .bar { background: rgba(68, 40, 52, 0.70); }
  .ice-bg.day-bg .bar { background: rgba(25, 52, 74, 0.70); }

  .nav-btn {
    width: 32px; height: 32px; border-radius: 50%;
    background: rgba(255,255,255,0.10);
    display: flex; align-items: center; justify-content: center;
    color: #fff; flex-shrink: 0; border: none;
  }

  .sample-chat { margin-top: 12px; display: flex; flex-direction: column; gap: 7px; padding: 0 2px; }
  .b-in {
    align-self: flex-start; max-width: 86%; padding: 9px 13px;
    border-radius: 15px 15px 15px 4px; font-size: 13px; line-height: 1.4;
    background: rgba(255,255,255,0.11); color: rgba(255,255,255,0.92);
    border: 1px solid rgba(255,255,255,0.08);
    font-family: Georgia, serif;
  }
  .ice-bg .b-in { font-family: 'SF Mono', Consolas, monospace; font-size: 12px; }
  .day-bg .b-in { background: rgba(255,255,255,0.88); color: #24171c; border-color: rgba(255,255,255,0.5); }
  .b-out {
    align-self: flex-end; max-width: 74%; padding: 8px 12px;
    border-radius: 15px 15px 4px 15px; font-size: 12.5px; font-weight: 500;
    background: rgba(240, 180, 187, 0.25); color: #fff;
    border: 1px solid rgba(240, 180, 187, 0.35);
  }
  .ice-bg .b-out { background: rgba(155, 203, 231, 0.24); border-color: rgba(155, 203, 231, 0.38); }

  @keyframes critPulse {
    0%, 100% { opacity: 1; transform: scale(1); }
    50% { opacity: 0.55; transform: scale(1.06); }
  }
  .pulse { animation: critPulse 1.3s ease-in-out infinite; }
  .footer { text-align: center; margin-top: 24px; font-size: 13px; color: var(--dim); }
</style>
</head>
<body>
  <div class="header">
    <div class="label">Open Line · 1 + 4 Ferah Yerleşim Karşılaştırması</div>
    <h1>Durum Göstergesini Ferahlatan 3 Versiyon</h1>
    <p class="sub">Dış kapsül kalabalığını kaldırıp nefes alan 3 farklı yerleşim (<strong>393 pt</strong> iPhone genişliğinde). Üstten hikâyeyi ve durumu değiştirerek kıyaslayın.</p>
  </div>

  <div class="toolbar">
    <div class="group">
      <span class="g-lbl">Hikâye</span>
      <button class="pill on-rose" id="tRose" onclick="setStory('rose')">☕ Masa 7</button>
      <button class="pill" id="tIce" onclick="setStory('ice')">🏔️ Kuzey Sırtı</button>
    </div>
    <div class="group">
      <span class="g-lbl">Mod</span>
      <button class="pill on" id="mNight" onclick="setMode('night')">🌙 Gece</button>
      <button class="pill" id="mDay" onclick="setMode('day')">☀️ Gündüz</button>
    </div>
    <div class="group">
      <span class="g-lbl">Durum</span>
      <button class="pill" id="sGreat" onclick="setMood(92)">Çok İyi</button>
      <button class="pill on-rose" id="sGood" onclick="setMood(68)">İyi</button>
      <button class="pill" id="sTense" onclick="setMood(42)">Gergin</button>
      <button class="pill" id="sCrit" onclick="setMood(20)">Kritik</button>
    </div>
    <div class="group">
      <span class="g-lbl">Aşama</span>
      <button class="pill" id="st1" onclick="setStage(1)">1/4</button>
      <button class="pill on" id="st2" onclick="setStage(2)">2/4</button>
      <button class="pill" id="st3" onclick="setStage(3)">3/4</button>
      <button class="pill" id="st4" onclick="setStage(4)">4/4</button>
    </div>
  </div>

  <div class="grid" id="grid"></div>
  <div class="footer">A, B veya C seçeneğini yazmanız yeterli — hemen <strong>ChronoWindowView.swift</strong> içine uygulayayım.</div>

<script>
let story = 'rose';
let mode = 'night';
let mood = 68;
let stage = 2;
let selected = 'A';

const CHEV_LEFT = '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><polyline points="15 18 9 12 15 6"/></svg>';
const GEAR = '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9c.26.6.85 1 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/></svg>';
const SPARK = '<svg width="13" height="13" viewBox="0 0 24 24" fill="currentColor"><path d="M12 2c.7 4.2 3.3 6.8 7.5 7.5-4.2.7-6.8 3.3-7.5 7.5-.7-4.2-3.3-6.8-7.5-7.5C8.7 8.8 11.3 6.2 12 2z"/></svg>';
const THERMO = '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><path d="M14 14.76V3.5a2.5 2.5 0 0 0-5 0v11.26a4.5 4.5 0 1 0 5 0z"/></svg>';

function gaugeSvg(pct, color, iconSvg, size = 28) {
  const r = 13, c = 2 * Math.PI * r;
  const dash = (pct / 100) * c;
  return `<div style="position:relative;width:${size}px;height:${size}px;display:inline-flex;align-items:center;justify-content:center;flex-shrink:0">
    <svg width="${size}" height="${size}" viewBox="0 0 34 34" style="transform:rotate(-90deg)">
      <circle cx="17" cy="17" r="${r}" fill="none" stroke="rgba(255,255,255,0.16)" stroke-width="3.2"/>
      <circle cx="17" cy="17" r="${r}" fill="none" stroke="${color}" stroke-width="3.2"
        stroke-linecap="round" stroke-dasharray="${dash.toFixed(1)} ${c.toFixed(1)}"/>
    </svg>
    <span style="position:absolute;color:${color};display:flex;align-items:center;justify-content:center">${iconSvg}</span>
  </div>`;
}

function stagesHtml(labels, accent) {
  return `<div style="display:grid;grid-template-columns:repeat(4,1fr);gap:7px;padding:0 4px">
    ${labels.map((lbl, idx) => {
      const step = idx + 1;
      const filled = step <= stage;
      const current = step === stage;
      return `<div style="text-align:center">
        <div style="height:5px;border-radius:999px;background:${filled ? accent : 'rgba(255,255,255,0.16)'};margin-bottom:4px"></div>
        <span style="font-size:10.5px;color:${current ? '#fff' : (filled ? 'rgba(255,255,255,0.82)' : 'rgba(255,255,255,0.48)')};font-weight:${current ? 700 : 500}">${lbl}</span>
      </div>`;
    }).join('')}
  </div>`;
}

function render() {
  const isIce = story === 'ice';
  const accent = isIce ? '#9BCBE7' : '#F0B4BB';
  const labels = isIce ? ['Barınak', 'Geçit', 'İstasyon', 'Kurtarma'] : ['Masa 7', 'Kahve', 'Pub', 'Dönüş'];
  const title = isIce ? 'Kuzey Sırtı' : 'Masa 7';
  const metricLabel = isIce ? 'Durum' : 'Ortam';
  const metricIcon = isIce ? THERMO : SPARK;

  let moodWord = 'İyi', moodColor = accent, isCrit = false;
  if (mood >= 80) { moodWord = 'Çok İyi'; moodColor = isIce ? '#7DD3FC' : '#86EFAC'; }
  else if (mood >= 55) { moodWord = 'İyi'; moodColor = accent; }
  else if (mood >= 35) { moodWord = 'Gergin'; moodColor = '#FBBF24'; }
  else { moodWord = 'Kritik'; moodColor = '#F87171'; isCrit = true; }

  const sliceClass = `${isIce ? 'ice' : 'rose'}-${mode} ${isIce ? 'ice-bg' : ''} ${mode === 'day' ? 'day-bg' : ''}`;
  const msgIn = isIce
    ? 'Fırtına şiddetlendi. 2.840 metrede sığınağın bataryası hızla düşüyor.'
    : 'Garson suyu buzlu mu dedi, heyecandan "size zahmet olmasın çok sıcak" dedim!!';
  const msgOut = isIce ? 'Sakin kal, sığınağın içinden çıkma.' : 'Boşver gül geç, ortamı yumuşatır.';

  const variants = [
    {
      id: 'A',
      title: 'A · Çerçevesiz Sade Halka + Tek Kelime',
      desc: 'Dış kapsül ve "ORTAM" üst etiketi kaldırıldı. Halka doğrudan cam üzerinde nefes alıyor, yanında sadece tek kelime durum var.',
      badge: 'Önerilen',
      bar: `
        <div class="bar">
          <div style="display:flex;align-items:center;gap:10px;margin-bottom:11px">
            <button class="nav-btn">${CHEV_LEFT}</button>
            <div style="flex:1;min-width:0;font-family:Georgia,serif;font-size:19px;font-weight:600">${title}</div>
            <div style="display:flex;align-items:center;gap:7px;margin-right:4px" class="${isCrit ? 'pulse' : ''}">
              ${gaugeSvg(mood, moodColor, metricIcon, 28)}
              <span style="font-size:12.5px;font-weight:700;color:${moodColor}">${moodWord}</span>
            </div>
            <button class="nav-btn">${GEAR}</button>
          </div>
          ${stagesHtml(labels, accent)}
        </div>
      `,
    },
    {
      id: 'B',
      title: 'B · Başlık + Altında Durum, Sağda Sadece Halka',
      desc: 'Başlığın altında sade "Ortam · İyi" yazısı; sağda ise metinsiz, temiz dairesel halka göstergesi duruyor. Sıfır sıkışıklık.',
      bar: `
        <div class="bar">
          <div style="display:flex;align-items:center;gap:10px;margin-bottom:11px">
            <button class="nav-btn">${CHEV_LEFT}</button>
            <div style="flex:1;min-width:0">
              <div style="font-family:Georgia,serif;font-size:18.5px;font-weight:600;line-height:1.1">${title}</div>
              <div style="font-size:11.5px;color:${moodColor};font-weight:600;margin-top:2px">${metricLabel} · ${moodWord}</div>
            </div>
            <div style="margin-right:2px" class="${isCrit ? 'pulse' : ''}">
              ${gaugeSvg(mood, moodColor, metricIcon, 32)}
            </div>
            <button class="nav-btn">${GEAR}</button>
          </div>
          ${stagesHtml(labels, accent)}
        </div>
      `,
    },
    {
      id: 'C',
      title: 'C · Ortalanmış Başlık + Alt Satırda Halka & Durum',
      desc: 'Üst satır klasik sade iOS başlığı (< · Masa 7 · ⚙). Halka ve "Ortam: İyi" ortalanmış küçük bir alt satırda nefes alıyor.',
      bar: `
        <div class="bar">
          <div style="display:flex;align-items:center;justify-content:space-between;margin-bottom:8px">
            <button class="nav-btn">${CHEV_LEFT}</button>
            <div style="text-align:center">
              <div style="font-family:Georgia,serif;font-size:19px;font-weight:600;line-height:1.1">${title}</div>
              <div style="display:inline-flex;align-items:center;gap:6px;margin-top:4px" class="${isCrit ? 'pulse' : ''}">
                ${gaugeSvg(mood, moodColor, metricIcon, 22)}
                <span style="font-size:11.5px;font-weight:600;color:${moodColor}">${metricLabel}: ${moodWord}</span>
              </div>
            </div>
            <button class="nav-btn">${GEAR}</button>
          </div>
          ${stagesHtml(labels, accent)}
        </div>
      `,
    },
  ];

  const grid = document.getElementById('grid');
  grid.innerHTML = '';
  variants.forEach(v => {
    const card = document.createElement('div');
    card.className = 'v-card' + (v.id === selected ? ' selected' : '');
    card.onclick = () => { selected = v.id; render(); };
    card.innerHTML = `
      <div class="v-head">
        <div>
          <div class="v-title">${v.title}</div>
          <div class="v-desc">${v.desc}</div>
        </div>
        ${v.badge ? `<span class="badge">${v.badge}</span>` : ''}
      </div>
      <div class="phone-slice ${sliceClass}">
        ${v.bar}
        <div class="sample-chat">
          <div class="b-in">${msgIn}</div>
          <div class="b-out">${msgOut}</div>
        </div>
      </div>
    `;
    grid.appendChild(card);
  });
}

function setStory(s) {
  story = s;
  document.getElementById('tRose').className = 'pill' + (s === 'rose' ? ' on-rose' : '');
  document.getElementById('tIce').className = 'pill' + (s === 'ice' ? ' on-ice' : '');
  updateMoodButtons();
  render();
}
function setMode(m) {
  mode = m;
  document.getElementById('mNight').className = 'pill' + (m === 'night' ? ' on' : '');
  document.getElementById('mDay').className = 'pill' + (m === 'day' ? ' on' : '');
  render();
}
function updateMoodButtons() {
  document.getElementById('sGreat').className = 'pill' + (mood >= 80 ? ' on-green' : '');
  document.getElementById('sGood').className = 'pill' + (mood >= 55 && mood < 80 ? (story === 'ice' ? ' on-ice' : ' on-rose') : '');
  document.getElementById('sTense').className = 'pill' + (mood >= 35 && mood < 55 ? ' on-amber' : '');
  document.getElementById('sCrit').className = 'pill' + (mood < 35 ? ' on-red' : '');
}
function setMood(v) { mood = v; updateMoodButtons(); render(); }
function setStage(n) {
  stage = n;
  [1,2,3,4].forEach(i => document.getElementById('st' + i).className = 'pill' + (i === n ? ' on' : ''));
  render();
}

render();
</script>
</body>
</html>
"""

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(HTML, encoding="utf-8")
print(f"Wrote {OUT} ({OUT.stat().st_size:,} bytes)")
