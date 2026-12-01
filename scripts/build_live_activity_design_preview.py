#!/usr/bin/env python3
"""Build an interactive HTML preview with current Live Activity font-size tuner + 6 new designs."""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "tools" / "live_activity_designs_preview.html"

HTML = """<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Open Line · Live Activity Tasarım ve Yazı Boyutu Önizleme</title>
<style>
  :root {
    --bg: #07080c;
    --panel: #12141c;
    --border: #252836;
    --text: #f3f4f6;
    --dim: #9ca3af;
    --rose: #F0B4BB;
    --ice: #9BCBE7;
  }
  * { box-sizing: border-box; margin: 0; padding: 0; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, 'SF Pro Display', 'Segoe UI', system-ui, sans-serif;
    background: radial-gradient(circle at 50% 0%, #171b28 0%, #07080c 68%);
    color: var(--text);
    min-height: 100vh;
    padding: 28px 20px 64px;
    max-width: 1120px;
    margin: 0 auto;
  }
  .header { text-align: center; margin-bottom: 20px; }
  .label {
    font-size: 11px; letter-spacing: 2.2px; text-transform: uppercase;
    color: var(--rose); font-weight: 700; margin-bottom: 6px;
  }
  h1 { font-size: 27px; font-weight: 700; margin-bottom: 8px; }
  .sub { font-size: 14px; color: var(--dim); max-width: 680px; margin: 0 auto; line-height: 1.5; }

  .toolbar {
    display: flex; justify-content: center; align-items: center; gap: 10px; flex-wrap: wrap;
    margin: 20px 0 28px;
  }
  .pill {
    padding: 8px 16px; border-radius: 999px; border: 1px solid var(--border);
    background: var(--panel); color: var(--text); font-size: 13px; cursor: pointer; transition: all .15s;
  }
  .pill:hover { border-color: #3d435a; }
  .pill.active-rose { background: var(--rose); border-color: var(--rose); color: #190d11; font-weight: 600; }
  .pill.active-ice { background: var(--ice); border-color: var(--ice); color: #0b1822; font-weight: 600; }
  .pill.active-state { background: #34c759; border-color: #34c759; color: #07190c; font-weight: 600; }

  .section-title {
    font-size: 13px; font-weight: 700; text-transform: uppercase; letter-spacing: 1.2px;
    color: var(--dim); margin: 28px 0 14px;
    border-left: 3px solid var(--rose); padding-left: 10px;
  }

  /* Current Tuner Panel */
  .tuner-box {
    background: var(--panel); border: 1px solid var(--border); border-radius: 20px;
    padding: 20px; display: grid; grid-template-columns: 1.15fr 0.85fr; gap: 22px; align-items: center;
  }
  @media (max-width: 860px) { .tuner-box { grid-template-columns: 1fr; } }
  .sliders { display: grid; gap: 11px; }
  .s-row {
    display: grid; grid-template-columns: 135px 1fr 48px; align-items: center; gap: 10px;
    font-size: 12px; color: var(--dim);
  }
  .s-row input { accent-color: var(--rose); cursor: pointer; }
  .s-row strong { color: var(--text); text-align: right; font-variant-numeric: tabular-nums; }
  .reset-btn {
    margin-top: 6px; justify-self: start; padding: 6px 12px; border-radius: 8px;
    border: 1px solid var(--border); background: #1a1d28; color: var(--text); font-size: 12px; cursor: pointer;
  }
  .reset-btn:hover { background: #232736; }

  /* Designs Grid */
  .grid {
    display: grid; grid-template-columns: repeat(auto-fit, minmax(460px, 1fr)); gap: 18px;
  }
  @media (max-width: 520px) { .grid { grid-template-columns: 1fr; } }
  .design-card {
    background: var(--panel); border: 2px solid var(--border); border-radius: 20px;
    padding: 18px; cursor: pointer; transition: all .2s;
  }
  .design-card:hover { border-color: #3c425c; transform: translateY(-2px); }
  .design-card.selected { border-color: var(--rose); box-shadow: 0 0 24px rgba(240,180,187,0.16); }
  .d-head { display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: 12px; gap: 10px; }
  .d-title { font-size: 15px; font-weight: 700; }
  .d-desc { font-size: 12px; color: var(--dim); margin-top: 2px; line-height: 1.4; }
  .badge {
    font-size: 10px; font-weight: 700; padding: 3px 8px; border-radius: 6px;
    background: rgba(52, 199, 89, 0.14); color: #34c759; text-transform: uppercase; flex-shrink: 0;
  }

  /* Shared Live Activity Platter */
  .la {
    border-radius: 24px;
    padding: 16px 18px 15px;
    background: linear-gradient(155deg, rgba(44, 32, 39, 0.94), rgba(26, 20, 25, 0.97));
    border: 1px solid rgba(255,255,255,0.11);
    box-shadow: 0 14px 36px rgba(0,0,0,0.45);
    position: relative;
    overflow: hidden;
  }
  .la.ice {
    background: linear-gradient(155deg, rgba(22, 43, 61, 0.94), rgba(14, 24, 35, 0.97));
  }
  .la-bars { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; }
  .la-col { display: flex; flex-direction: column; align-items: center; gap: 5px; }
  .la-track {
    width: 100%; height: 7px; border-radius: 999px;
    background: rgba(240, 180, 187, 0.14); overflow: hidden;
  }
  .la.ice .la-track { background: rgba(155, 203, 231, 0.14); }
  .la-fill { height: 100%; border-radius: 999px; background: var(--rose); }
  .la.ice .la-fill { background: var(--ice); }
  .la-lbl { font-size: 11px; color: rgba(255,255,255,0.56); }
  .la-lbl.on { color: #fff; font-weight: 600; }

  .la-icon-circle {
    width: 32px; height: 32px; border-radius: 50%;
    background: rgba(240, 180, 187, 0.18); color: var(--rose);
    display: flex; align-items: center; justify-content: center; font-size: 15px; flex-shrink: 0;
  }
  .la.ice .la-icon-circle { background: rgba(155, 203, 231, 0.18); color: var(--ice); }

  .ready-pill {
    display: inline-block; padding: 4px 11px; border-radius: 999px;
    background: var(--rose); color: #190d11; font-size: 12px; font-weight: 700;
  }
  .la.ice .ready-pill { background: var(--ice); color: #0b1822; }

  .note { margin-top: 26px; text-align: center; font-size: 12px; color: var(--dim); line-height: 1.6; }
</style>
</head>
<body>
  <div class="header">
    <div class="label">Open Line · Live Activity Stüdyosu</div>
    <h1>Yazı Tipi Boyutu & 6 Yeni Tasarım</h1>
    <p class="sub">Üstte mevcut Live Activity tasarımının yazı boyutlarını canlı ayarlayabilir, altta 6 farklı alternatif düzeni Masa 7 ve Kuzey Sırtı için inceleyebilirsiniz.</p>
  </div>

  <div class="toolbar">
    <button class="pill active-rose" id="btnRose" onclick="setTheme('rose')">☕ Masa 7</button>
    <button class="pill" id="btnIce" onclick="setTheme('ice')">🏔️ Kuzey Sırtı</button>
    <button class="pill" id="btnState" onclick="toggleReady()">⏱️ Beklemede (4:46)</button>
  </div>

  <div class="section-title">1. Mevcut Tasarım · Yazı Tipi Boyutu Ayarı</div>
  <div class="tuner-box">
    <div id="currentPreview"></div>
    <div class="sliders">
      <div class="s-row">
        <span>Hikâye Başlığı</span>
        <input type="range" id="fsTitle" min="13" max="21" value="16">
        <strong id="vTitle">16 pt</strong>
      </div>
      <div class="s-row">
        <span>Alt Başlık (Ortam)</span>
        <input type="range" id="fsSub" min="10" max="15" value="12">
        <strong id="vSub">12 pt</strong>
      </div>
      <div class="s-row">
        <span>Ana Durum Metni</span>
        <input type="range" id="fsBody" min="13" max="20" value="16">
        <strong id="vBody">16 pt</strong>
      </div>
      <div class="s-row">
        <span>Sayaç (4:46)</span>
        <input type="range" id="fsTimer" min="16" max="26" value="20">
        <strong id="vTimer">20 pt</strong>
      </div>
      <div class="s-row">
        <span>Aşama Etiketleri</span>
        <input type="range" id="fsStage" min="9" max="14" value="11">
        <strong id="vStage">11 pt</strong>
      </div>
      <button class="reset-btn" onclick="resetFonts()">↺ Varsayılana Sıfırla</button>
    </div>
  </div>

  <div class="section-title">2. 6 Farklı Live Activity Tasarım Önerisi</div>
  <div class="grid" id="designsGrid"></div>

  <p class="note">Mevcut tasarımda istediğiniz pt değerlerini veya 6 tasarımdan beğendiğinizi söyleyin, doğrudan <strong>OpenLineLiveActivity.swift</strong> dosyasına uygulayayım.</p>

<script>
let theme = 'rose';
let isReady = false;
let selectedDesign = 1;

const fonts = { title: 16, sub: 12, body: 16, timer: 20, stage: 11 };

function setTheme(t) {
  theme = t;
  document.getElementById('btnRose').className = 'pill' + (t === 'rose' ? ' active-rose' : '');
  document.getElementById('btnIce').className = 'pill' + (t === 'ice' ? ' active-ice' : '');
  renderAll();
}

function toggleReady() {
  isReady = !isReady;
  const b = document.getElementById('btnState');
  b.className = 'pill' + (isReady ? ' active-state' : '');
  b.textContent = isReady ? '🟢 Yeni Mesaj Hazır' : '⏱️ Beklemede (4:46)';
  renderAll();
}

function resetFonts() {
  fonts.title = 16; fonts.sub = 12; fonts.body = 16; fonts.timer = 20; fonts.stage = 11;
  document.getElementById('fsTitle').value = 16;
  document.getElementById('fsSub').value = 12;
  document.getElementById('fsBody').value = 16;
  document.getElementById('fsTimer').value = 20;
  document.getElementById('fsStage').value = 11;
  renderAll();
}

function data() {
  const isIce = theme === 'ice';
  return {
    isIce,
    accent: isIce ? '#9BCBE7' : '#F0B4BB',
    rgb: isIce ? '155, 203, 231' : '240, 180, 187',
    title: isIce ? 'Kuzey Sırtı' : 'Masa 7',
    sub: isIce ? 'Emre · Durum: İyi' : 'Atacan · Ortam: İyi',
    timerLbl: isIce ? 'Tırmanış sürüyor' : 'Masada yemek',
    msg: isReady
      ? (isIce ? 'Emre hatta döndü — Yeni mesaj var' : 'Atacan hatta döndü — Yeni mesaj var')
      : (isIce ? 'Emre geçide doğru tırmanıyor' : 'Atacan ile Simay siparişi veriyor'),
    icon: isIce ? '🏔️' : '🍴',
    labels: isIce ? ['Barınak', 'Geçit', 'İstasyon', 'Kurtarma'] : ['Masa 7', 'Kahve', 'Pub', 'Dönüş'],
    pct: isReady ? 100 : 58,
  };
}

function barsHtml(d, stageSize = 11) {
  return `<div class="la-bars">
    ${d.labels.map((l, i) => {
      const w = i === 0 ? 100 : (i === 1 ? d.pct : 0);
      const on = i <= 1;
      return `<div class="la-col">
        <div class="la-track"><div class="la-fill" style="width:${w}%"></div></div>
        <span class="la-lbl ${on ? 'on' : ''}" style="font-size:${stageSize}px">${l}</span>
      </div>`;
    }).join('')}
  </div>`;
}

function renderCurrent() {
  const d = data();
  ['Title','Sub','Body','Timer','Stage'].forEach(k => {
    document.getElementById('v' + k).textContent = fonts[k.toLowerCase()] + ' pt';
  });

  const rightHtml = isReady
    ? `<span class="ready-pill">Yeni</span>`
    : `<div style="text-align:right">
        <div style="font-size:${Math.max(10, fonts.sub - 1)}px;color:rgba(255,255,255,0.65)">${d.timerLbl}</div>
        <div style="font-size:${fonts.timer}px;font-weight:700;color:${d.accent};font-variant-numeric:tabular-nums;line-height:1.1">${'4:46'}</div>
      </div>`;

  document.getElementById('currentPreview').innerHTML = `
    <div class="la ${d.isIce ? 'ice' : ''}">
      <div style="display:flex;justify-content:space-between;align-items:flex-start;margin-bottom:11px">
        <div style="display:flex;align-items:center;gap:10px">
          <div class="la-icon-circle">${d.icon}</div>
          <div>
            <div style="font-size:${fonts.title}px;font-weight:700;color:#fff;line-height:1.15">${d.title}</div>
            <div style="font-size:${fonts.sub}px;color:rgba(255,255,255,0.68);margin-top:2px">${d.sub}</div>
          </div>
        </div>
        ${rightHtml}
      </div>
      <div style="font-size:${fonts.body}px;font-weight:700;color:#fff;margin-bottom:13px">${d.msg}</div>
      ${barsHtml(d, fonts.stage)}
    </div>
  `;
}

function renderDesigns() {
  const d = data();
  const designs = [
    {
      id: 1,
      title: '1 · Minimal Kompakt',
      desc: 'Başlık ve durum tek kompakt üst bantta; mesaj ve çubuk daha ferah.',
      badge: 'Önerilen',
      html: `
        <div class="la ${d.isIce ? 'ice' : ''}">
          <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:10px">
            <div style="display:flex;align-items:center;gap:8px">
              <div class="la-icon-circle" style="width:26px;height:26px;font-size:13px">${d.icon}</div>
              <span style="font-size:14px;font-weight:700;color:#fff">${d.title}</span>
              <span style="font-size:12px;color:rgba(255,255,255,0.55)">· ${d.sub}</span>
            </div>
            ${isReady ? '<span class="ready-pill">Yeni</span>' : `<span style="font-size:17px;font-weight:700;color:${d.accent};font-variant-numeric:tabular-nums">4:46</span>`}
          </div>
          <div style="font-size:15px;font-weight:600;color:#fff;margin-bottom:12px">${d.msg}</div>
          ${barsHtml(d, 10.5)}
        </div>
      `,
    },
    {
      id: 2,
      title: '2 · Editoryal Hikâye Kartı',
      desc: 'Masa 7 ve hikâye atmosferi için serif başlık + yumuşak kapsül sayaç.',
      html: `
        <div class="la ${d.isIce ? 'ice' : ''}">
          <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:10px">
            <div>
              <div style="font-family:Georgia,serif;font-size:18px;font-weight:700;color:#fff">${d.title}</div>
              <div style="font-size:11.5px;color:rgba(255,255,255,0.65)">${d.sub}</div>
            </div>
            ${isReady
              ? '<span class="ready-pill">Yeni Mesaj</span>'
              : `<div style="padding:5px 11px;border-radius:12px;background:rgba(${d.rgb},0.14);border:1px solid rgba(${d.rgb},0.28);text-align:right">
                  <div style="font-size:9.5px;color:rgba(255,255,255,0.65)">${d.timerLbl}</div>
                  <div style="font-size:16px;font-weight:700;color:${d.accent};font-variant-numeric:tabular-nums">4:46</div>
                </div>`}
          </div>
          <div style="font-size:15.5px;font-weight:600;color:#fff;margin-bottom:12px">${d.msg}</div>
          ${barsHtml(d, 11)}
        </div>
      `,
    },
    {
      id: 3,
      title: '3 · Telsiz / Telemetri HUD',
      desc: 'Sol kenarda dikey tema şeridi ve monospace dijital sayaç kutusu.',
      html: `
        <div class="la ${d.isIce ? 'ice' : ''}" style="padding-left:22px">
          <div style="position:absolute;left:0;top:14px;bottom:14px;width:4px;border-radius:0 4px 4px 0;background:${d.accent}"></div>
          <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px">
            <div style="font-size:12px;letter-spacing:0.6px;text-transform:uppercase;color:${d.accent};font-weight:700">${d.title} · ${d.sub}</div>
            ${isReady ? '<span class="ready-pill">AKTİF</span>' : `<span style="font-family:'SF Mono',Consolas,monospace;font-size:16px;font-weight:700;color:#fff;background:rgba(255,255,255,0.08);padding:3px 9px;border-radius:8px">04:46</span>`}
          </div>
          <div style="font-size:16px;font-weight:700;color:#fff;margin-bottom:12px">${d.msg}</div>
          ${barsHtml(d, 10.5)}
        </div>
      `,
    },
    {
      id: 4,
      title: '4 · Split Glass (İki Bölmeli Cam)',
      desc: 'Üst bilgi şeridi hafif koyu, alt hikâye durumu ve çubuk ayrı yüzeyde.',
      html: `
        <div class="la ${d.isIce ? 'ice' : ''}" style="padding:0">
          <div style="display:flex;justify-content:space-between;align-items:center;padding:12px 18px;background:rgba(0,0,0,0.22);border-bottom:1px solid rgba(255,255,255,0.07)">
            <div style="display:flex;align-items:center;gap:9px">
              <div class="la-icon-circle" style="width:28px;height:28px;font-size:14px">${d.icon}</div>
              <div>
                <div style="font-size:14px;font-weight:700;color:#fff">${d.title}</div>
                <div style="font-size:11px;color:rgba(255,255,255,0.62)">${d.sub}</div>
              </div>
            </div>
            ${isReady ? '<span class="ready-pill">Yeni</span>' : `<div style="font-size:18px;font-weight:700;color:${d.accent};font-variant-numeric:tabular-nums">4:46</div>`}
          </div>
          <div style="padding:12px 18px 14px">
            <div style="font-size:15px;font-weight:600;color:#fff;margin-bottom:11px">${d.msg}</div>
            ${barsHtml(d, 11)}
          </div>
        </div>
      `,
    },
    {
      id: 5,
      title: '5 · Büyük Sayaç Odaklı (Hero Timer)',
      desc: 'Kalan süreyi uzaktan bile okunacak şekilde sağda öne çıkarır.',
      html: `
        <div class="la ${d.isIce ? 'ice' : ''}">
          <div style="display:flex;justify-content:space-between;align-items:center;gap:12px;margin-bottom:12px">
            <div style="min-width:0">
              <div style="font-size:12px;color:${d.accent};font-weight:600;margin-bottom:3px">${d.icon} ${d.title} · ${d.sub}</div>
              <div style="font-size:15.5px;font-weight:700;color:#fff;line-height:1.28">${d.msg}</div>
            </div>
            <div style="text-align:right;flex-shrink:0">
              ${isReady
                ? '<span class="ready-pill" style="font-size:13px;padding:6px 13px">Yeni</span>'
                : `<div style="font-size:26px;font-weight:800;color:${d.accent};font-variant-numeric:tabular-nums;line-height:1">4:46</div>
                   <div style="font-size:10px;color:rgba(255,255,255,0.58);margin-top:2px">${d.timerLbl}</div>`}
            </div>
          </div>
          ${barsHtml(d, 10.5)}
        </div>
      `,
    },
    {
      id: 6,
      title: '6 · Sinematik Alt Bant (Liquid Pill)',
      desc: 'Yuvarlatılmış kare ikon rozeti ve sadeleşmiş alt aşama şeridi.',
      html: `
        <div class="la ${d.isIce ? 'ice' : ''}">
          <div style="display:flex;align-items:center;gap:12px;margin-bottom:12px">
            <div style="width:40px;height:40px;border-radius:12px;background:rgba(${d.rgb},0.16);border:1px solid rgba(${d.rgb},0.28);display:flex;align-items:center;justify-content:center;font-size:18px;flex-shrink:0">${d.icon}</div>
            <div style="flex:1;min-width:0">
              <div style="display:flex;justify-content:space-between;align-items:baseline">
                <span style="font-size:15px;font-weight:700;color:#fff">${d.title}</span>
                ${isReady ? '<span class="ready-pill">Yeni</span>' : `<span style="font-size:16px;font-weight:700;color:${d.accent};font-variant-numeric:tabular-nums">4:46</span>`}
              </div>
              <div style="font-size:13.5px;color:rgba(255,255,255,0.88);margin-top:2px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">${d.msg}</div>
            </div>
          </div>
          ${barsHtml(d, 10.5)}
        </div>
      `,
    },
  ];

  const grid = document.getElementById('designsGrid');
  grid.innerHTML = '';
  designs.forEach(item => {
    const card = document.createElement('div');
    card.className = 'design-card' + (item.id === selectedDesign ? ' selected' : '');
    card.onclick = () => { selectedDesign = item.id; renderDesigns(); };
    card.innerHTML = `
      <div class="d-head">
        <div>
          <div class="d-title">${item.title}</div>
          <div class="d-desc">${item.desc}</div>
        </div>
        ${item.badge ? `<span class="badge">${item.badge}</span>` : ''}
      </div>
      ${item.html}
    `;
    grid.appendChild(card);
  });
}

function renderAll() {
  renderCurrent();
  renderDesigns();
}

['Title','Sub','Body','Timer','Stage'].forEach(k => {
  document.getElementById('fs' + k).addEventListener('input', e => {
    fonts[k.toLowerCase()] = Number(e.target.value);
    renderCurrent();
  });
});

renderAll();
</script>
</body>
</html>
"""

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(HTML, encoding="utf-8")
print(f"Wrote {OUT} ({OUT.stat().st_size:,} bytes)")
