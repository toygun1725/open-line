#!/usr/bin/env python3
"""Build an interactive HTML preview for Live Activity progress-bar dot styles."""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "tools" / "live_activity_dot_preview.html"

HTML = """<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Open Line · Live Activity İlerleme Noktası Önizleme</title>
<style>
  :root {
    --bg: #08090d;
    --panel: #13151d;
    --border: #252836;
    --text: #f3f4f6;
    --dim: #9ca3af;
    --accent: #F0B4BB;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, 'SF Pro Display', 'Segoe UI', system-ui, sans-serif;
    background: radial-gradient(circle at 50% 0%, #171a26 0%, #08090d 70%);
    color: var(--text);
    min-height: 100vh;
    padding: 28px 20px 56px;
    max-width: 1020px;
    margin: 0 auto;
  }
  .header { text-align: center; margin-bottom: 22px; }
  .label {
    font-size: 11px; letter-spacing: 2.2px; text-transform: uppercase;
    color: #F0B4BB; font-weight: 700; margin-bottom: 6px;
  }
  h1 { font-size: 26px; font-weight: 700; margin-bottom: 8px; }
  .sub { font-size: 14px; color: var(--dim); max-width: 640px; margin: 0 auto; line-height: 1.5; }

  .controls {
    display: flex; justify-content: center; align-items: center; gap: 14px;
    flex-wrap: wrap; margin: 22px 0 28px;
    background: var(--panel); border: 1px solid var(--border);
    padding: 12px 18px; border-radius: 14px;
  }
  .pill {
    padding: 7px 14px; border-radius: 999px; border: 1px solid var(--border);
    background: #1b1e29; color: var(--text); font-size: 13px; cursor: pointer; transition: all .15s;
  }
  .pill.active { background: #F0B4BB; border-color: #F0B4BB; color: #1a0f13; font-weight: 600; }
  .pill.ice.active { background: #9BCBE7; border-color: #9BCBE7; color: #0c1822; font-weight: 600; }
  .slider-wrap { display: flex; align-items: center; gap: 8px; font-size: 12px; color: var(--dim); }
  .slider-wrap input { accent-color: #F0B4BB; width: 110px; cursor: pointer; }

  .grid {
    display: grid; grid-template-columns: repeat(auto-fit, minmax(420px, 1fr)); gap: 20px;
  }
  .option-card {
    background: var(--panel); border: 2px solid var(--border); border-radius: 18px;
    padding: 18px; cursor: pointer; transition: all .2s; position: relative;
  }
  .option-card:hover { border-color: #3b4058; transform: translateY(-2px); }
  .option-card.selected { border-color: #F0B4BB; box-shadow: 0 0 24px rgba(240,180,187,0.18); }
  .option-head {
    display: flex; justify-content: space-between; align-items: center; margin-bottom: 12px;
  }
  .option-title { font-size: 15px; font-weight: 700; }
  .option-desc { font-size: 12px; color: var(--dim); margin-top: 2px; }
  .badge {
    font-size: 10px; font-weight: 700; padding: 3px 8px; border-radius: 6px;
    background: rgba(52, 199, 89, 0.14); color: #34c759; text-transform: uppercase;
  }

  /* iOS Lock Screen Live Activity Mock */
  .la-widget {
    border-radius: 24px;
    padding: 16px 18px 15px;
    background: linear-gradient(155deg, rgba(44, 32, 39, 0.94), rgba(28, 22, 27, 0.96));
    border: 1px solid rgba(255,255,255,0.11);
    box-shadow: 0 14px 36px rgba(0,0,0,0.45);
  }
  .la-widget.ice {
    background: linear-gradient(155deg, rgba(25, 39, 52, 0.94), rgba(16, 24, 33, 0.96));
  }
  .la-top {
    display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 12px;
  }
  .la-left { display: flex; align-items: center; gap: 11px; }
  .la-icon {
    width: 34px; height: 34px; border-radius: 50%;
    background: rgba(240, 180, 187, 0.16); color: #F0B4BB;
    display: flex; align-items: center; justify-content: center; font-size: 16px;
  }
  .la-widget.ice .la-icon { background: rgba(155, 203, 231, 0.16); color: #9BCBE7; }
  .la-name { font-size: 16px; font-weight: 700; color: #fff; line-height: 1.15; }
  .la-sub { font-size: 12px; color: rgba(255,255,255,0.68); margin-top: 2px; }
  .la-right { text-align: right; }
  .la-timer-label { font-size: 11px; color: rgba(255,255,255,0.65); }
  .la-timer { font-size: 20px; font-weight: 700; color: #F0B4BB; font-variant-numeric: tabular-nums; line-height: 1.1; }
  .la-widget.ice .la-timer { color: #9BCBE7; }

  .la-msg {
    font-size: 16px; font-weight: 700; color: #fff; margin-bottom: 14px;
    letter-spacing: -0.2px;
  }

  /* 4-Stage Progress Bar */
  .stages { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; }
  .stage-col { display: flex; flex-direction: column; align-items: center; gap: 6px; }
  .track {
    width: 100%; height: 6px; border-radius: 999px;
    background: rgba(240, 180, 187, 0.24); position: relative; overflow: visible;
  }
  .la-widget.ice .track { background: rgba(155, 203, 231, 0.24); }
  .fill {
    height: 100%; border-radius: 999px; background: #F0B4BB; position: relative;
  }
  .la-widget.ice .fill { background: #9BCBE7; }
  .stage-lbl { font-size: 11px; color: rgba(255,255,255,0.58); }
  .stage-lbl.active { color: #fff; font-weight: 600; }

  /* Progress Tip Dots */
  .dot {
    position: absolute;
    top: 50%;
    transform: translate(-50%, -50%);
    border-radius: 50%;
    pointer-events: none;
  }
  .dot-solid {
    background: #F0B4BB;
    box-shadow: 0 0 8px rgba(240, 180, 187, 0.7);
  }
  .la-widget.ice .dot-solid {
    background: #9BCBE7;
    box-shadow: 0 0 8px rgba(155, 203, 231, 0.7);
  }
  .dot-ring {
    background: #ffffff;
    border: 2.5px solid #F0B4BB;
    box-shadow: 0 1px 6px rgba(0,0,0,0.45);
  }
  .la-widget.ice .dot-ring {
    border-color: #9BCBE7;
  }
  .dot-contrast {
    background: #E11D48;
    border: 1.5px solid #ffd8dd;
    box-shadow: 0 0 10px rgba(225, 29, 72, 0.65);
  }
  .la-widget.ice .dot-contrast {
    background: #0EA5E9;
    border: 1.5px solid #e0f2fe;
    box-shadow: 0 0 10px rgba(14, 165, 233, 0.65);
  }
  .dot-halo {
    background: #ffffff;
    box-shadow: 0 0 0 3px rgba(240, 180, 187, 0.45), 0 0 10px rgba(240, 180, 187, 0.75);
  }
  .la-widget.ice .dot-halo {
    box-shadow: 0 0 0 3px rgba(155, 203, 231, 0.45), 0 0 10px rgba(155, 203, 231, 0.75);
  }

  .note {
    margin-top: 24px; text-align: center; font-size: 12px; color: var(--dim); line-height: 1.6;
  }
</style>
</head>
<body>
  <div class="header">
    <div class="label">Open Line · Live Activity İlerleme Çubuğu</div>
    <h1>İlerleme Ucunda Nokta Seçenekleri</h1>
    <p class="sub">Çizgi kalınlığı <strong>6 pt</strong>. Aşağıdaki 4 farklı nokta stilini boyut ve ilerleme yüzdesini kaydırarak hem Masa 7 hem Kuzey Sırtı için test edebilirsiniz.</p>
  </div>

  <div class="controls">
    <button class="pill active" id="btnRose" onclick="setTheme('rose')">☕ Masa 7</button>
    <button class="pill ice" id="btnIce" onclick="setTheme('ice')">🏔️ Kuzey Sırtı</button>
    <div class="slider-wrap">
      <span>Nokta Boyutu:</span>
      <input type="range" id="dotSize" min="8" max="14" value="10">
      <strong id="dotSizeTxt">10 pt</strong>
    </div>
    <div class="slider-wrap">
      <span>İlerleme:</span>
      <input type="range" id="prog" min="12" max="92" value="78">
      <strong id="progTxt">78%</strong>
    </div>
  </div>

  <div class="grid" id="grid"></div>

  <p class="note">Beğendiğiniz seçeneği (1, 2, 3 veya 4) ve nokta boyutunu (örn. "1 iyi, 10 pt") yazmanız yeterli.</p>

<script>
const OPTIONS = [
  {
    id: 'solid',
    num: 1,
    title: '1 · Aynı Renk Yumuşak Nokta',
    desc: 'Çubukla aynı tema renginde, hafif parıltılı temiz nokta.',
    dotClass: 'dot-solid',
    badge: 'Önerilen',
  },
  {
    id: 'ring',
    num: 2,
    title: '2 · Beyaz Merkezli Halka',
    desc: 'İçi beyaz, dışı tema renginde çerçeveli — yüksek kontrast.',
    dotClass: 'dot-ring',
  },
  {
    id: 'contrast',
    num: 3,
    title: '3 · Koyu Vurgu Noktası',
    desc: 'Çizdiğiniz örnekteki gibi belirgin kızıl / parlak mavi vurgu.',
    dotClass: 'dot-contrast',
  },
  {
    id: 'halo',
    num: 4,
    title: '4 · Işıklı Hale (Glow)',
    desc: 'Beyaz çekirdek etrafında yarı saydam tema rengi halesi.',
    dotClass: 'dot-halo',
  },
];

let theme = 'rose';
let selected = 'solid';
let dotSize = 10;
let progress = 78;

function setTheme(t) {
  theme = t;
  document.getElementById('btnRose').classList.toggle('active', t === 'rose');
  document.getElementById('btnIce').classList.toggle('active', t === 'ice');
  render();
}

function render() {
  const isIce = theme === 'ice';
  const labels = isIce ? ['Barınak', 'Geçit', 'İstasyon', 'Kurtarma'] : ['Masa 7', 'Kahve', 'Pub', 'Dönüş'];
  const title = isIce ? 'Kuzey Sırtı' : 'Masa 7';
  const sub = isIce ? 'Emre · Durum: İyi' : 'Atacan · Ortam: İyi';
  const timerLbl = isIce ? 'Tırmanış sürüyor' : 'Masada kalıyorlar';
  const msg = isIce ? 'Emre rüzgâra karşı ilerliyor' : 'Atacan ile Simay sohbeti uzattı';
  const icon = isIce ? '🏔️' : '☕';

  const grid = document.getElementById('grid');
  grid.innerHTML = '';

  OPTIONS.forEach(opt => {
    const card = document.createElement('div');
    card.className = 'option-card' + (opt.id === selected ? ' selected' : '');
    card.onclick = () => { selected = opt.id; render(); };

    card.innerHTML = `
      <div class="option-head">
        <div>
          <div class="option-title">${opt.title}</div>
          <div class="option-desc">${opt.desc}</div>
        </div>
        ${opt.badge ? `<span class="badge">${opt.badge}</span>` : ''}
      </div>
      <div class="la-widget ${isIce ? 'ice' : ''}">
        <div class="la-top">
          <div class="la-left">
            <div class="la-icon">${icon}</div>
            <div>
              <div class="la-name">${title}</div>
              <div class="la-sub">${sub}</div>
            </div>
          </div>
          <div class="la-right">
            <div class="la-timer-label">${timerLbl}</div>
            <div class="la-timer">4:46</div>
          </div>
        </div>
        <div class="la-msg">${msg}</div>
        <div class="stages">
          <div class="stage-col">
            <div class="track"><div class="fill" style="width:100%"></div></div>
            <span class="stage-lbl">${labels[0]}</span>
          </div>
          <div class="stage-col">
            <div class="track">
              <div class="fill" style="width:${progress}%"></div>
              <span class="dot ${opt.dotClass}" style="left:${progress}%; width:${dotSize}px; height:${dotSize}px;"></span>
            </div>
            <span class="stage-lbl active">${labels[1]}</span>
          </div>
          <div class="stage-col">
            <div class="track"></div>
            <span class="stage-lbl">${labels[2]}</span>
          </div>
          <div class="stage-col">
            <div class="track"></div>
            <span class="stage-lbl">${labels[3]}</span>
          </div>
        </div>
      </div>
    `;
    grid.appendChild(card);
  });
}

document.getElementById('dotSize').addEventListener('input', e => {
  dotSize = Number(e.target.value);
  document.getElementById('dotSizeTxt').textContent = dotSize + ' pt';
  render();
});

document.getElementById('prog').addEventListener('input', e => {
  progress = Number(e.target.value);
  document.getElementById('progTxt').textContent = progress + '%';
  render();
});

render();
</script>
</body>
</html>
"""

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(HTML, encoding="utf-8")
print(f"Wrote {OUT} ({OUT.stat().st_size:,} bytes)")
