#!/usr/bin/env python3
"""Build an interactive HTML preview with 6 distinctive Liquid Glass button designs."""
import base64
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
FONT_PATH = ROOT / "OpenLine" / "Resources" / "Fonts" / "PlusJakartaSans-Variable.ttf"
OUT = ROOT / "tools" / "button_design_preview.html"


def build() -> None:
    font_css = ""
    if FONT_PATH.exists():
        b64 = base64.b64encode(FONT_PATH.read_bytes()).decode("ascii")
        font_css = f"""
  @font-face {{
    font-family: 'Plus Jakarta Sans';
    src: url('data:font/ttf;base64,{b64}') format('truetype');
    font-weight: 400 700;
    font-display: swap;
  }}"""

    html = f"""<!DOCTYPE html>
<html lang="tr">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Open Line · Liquid Glass Buton Varyasyonları (6 Özgün Tasarım)</title>
<style>
  {font_css}
  :root {{
    --bg: #08090f;
    --panel: #131520;
    --border: #25293b;
    --text: #f3f4f6;
    --dim: #9aa0b4;
    --rose: #F0B4BB;
    --ice: #9BCBE7;
  }}
  * {{ box-sizing: border-box; margin: 0; padding: 0; }}
  body {{
    font-family: 'Plus Jakarta Sans', -apple-system, BlinkMacSystemFont, system-ui, sans-serif;
    background: radial-gradient(circle at 50% 0%, #191e30 0%, #08090f 68%);
    color: var(--text);
    min-height: 100vh;
    padding: 26px 20px 64px;
    max-width: 1240px;
    margin: 0 auto;
  }}
  .header {{ text-align: center; margin-bottom: 18px; }}
  .label {{
    font-size: 11px; letter-spacing: 2.3px; text-transform: uppercase;
    color: var(--rose); font-weight: 700; margin-bottom: 6px;
  }}
  h1 {{ font-size: 27px; font-weight: 700; margin-bottom: 8px; }}
  .sub {{ font-size: 14px; color: var(--dim); max-width: 720px; margin: 0 auto; line-height: 1.5; }}

  .toolbar {{
    display: flex; flex-wrap: wrap; justify-content: center; align-items: center; gap: 10px;
    background: var(--panel); border: 1px solid var(--border);
    padding: 12px 16px; border-radius: 16px; margin: 20px 0 28px;
  }}
  .group {{ display: flex; align-items: center; gap: 6px; padding: 0 6px; }}
  .group + .group {{ border-left: 1px solid var(--border); padding-left: 14px; }}
  .g-lbl {{ font-size: 11px; color: var(--dim); text-transform: uppercase; letter-spacing: 0.7px; margin-right: 2px; }}
  .pill {{
    padding: 6px 13px; border-radius: 999px; border: 1px solid var(--border);
    background: #1a1d2b; color: var(--text); font-size: 12.5px; font-weight: 600;
    cursor: pointer; transition: all .15s; font-family: inherit;
  }}
  .pill:hover {{ border-color: #424966; }}
  .pill.on {{ background: #f3f4f6; color: #0b0d14; border-color: #f3f4f6; }}
  .pill.on-rose {{ background: var(--rose); color: #1a0d12; border-color: var(--rose); }}
  .pill.on-ice {{ background: var(--ice); color: #0a1824; border-color: var(--ice); }}

  .grid {{
    display: grid; grid-template-columns: repeat(auto-fit, minmax(390px, 1fr)); gap: 20px;
    justify-items: center;
  }}
  .v-card {{
    width: 100%; max-width: 410px;
    background: var(--panel); border: 2px solid var(--border); border-radius: 24px;
    padding: 15px; transition: border-color .2s, box-shadow .2s;
  }}
  .v-card.selected {{ border-color: var(--rose); box-shadow: 0 0 26px rgba(240,180,187,0.16); }}
  .v-head {{
    display: flex; justify-content: space-between; align-items: flex-start; gap: 8px;
    margin-bottom: 12px; cursor: pointer;
  }}
  .v-title {{ font-size: 15px; font-weight: 700; }}
  .v-desc {{ font-size: 11.5px; color: var(--dim); margin-top: 3px; line-height: 1.42; }}
  .badge {{
    font-size: 10px; font-weight: 700; padding: 3px 8px; border-radius: 6px;
    background: rgba(74, 222, 128, 0.14); color: #4ade80; text-transform: uppercase; flex-shrink: 0;
  }}

  .phone {{
    border-radius: 20px; padding: 14px 13px; border: 1px solid rgba(255,255,255,0.08);
    display: flex; flex-direction: column; gap: 14px;
  }}
  .rose-night {{ background: radial-gradient(circle at 20% 0%, #3d212e 0%, #1a1016 55%, #120b0f 100%); }}
  .rose-day {{ background: linear-gradient(165deg, #f3e4e6 0%, #e7cfd4 55%, #d9bac1 100%); }}
  .ice-night {{ background: radial-gradient(circle at 25% 0%, #1b364d 0%, #0d1a26 58%, #09121b 100%); }}
  .ice-day {{ background: linear-gradient(165deg, #e5eff6 0%, #d2e3ef 55%, #bdd5e6 100%); }}

  .sec-lbl {{
    font-size: 10px; text-transform: uppercase; letter-spacing: 1px;
    color: rgba(255,255,255,0.48); font-weight: 700; margin-bottom: 6px;
  }}
  .day-mode .sec-lbl {{ color: rgba(34, 22, 28, 0.52); }}

  .wait-card {{
    border-radius: 18px; padding: 12px; display: flex; flex-direction: column; gap: 8px;
    backdrop-filter: blur(16px);
  }}
  .night-mode .wait-card {{
    background: rgba(255,255,255,0.055); border: 1px solid rgba(255,255,255,0.12);
  }}
  .day-mode .wait-card {{
    background: rgba(255,255,255,0.68); border: 1px solid rgba(90,50,65,0.14);
  }}
  .wait-top {{ display: flex; justify-content: space-between; align-items: center; font-size: 12px; margin-bottom: 2px; }}
  .night-mode .wait-top {{ color: rgba(255,255,255,0.88); }}
  .day-mode .wait-top {{ color: #2b1a21; }}
  .wait-time {{ font-weight: 700; font-variant-numeric: tabular-nums; }}

  button {{ font-family: 'Plus Jakarta Sans', sans-serif; cursor: pointer; user-select: none; -webkit-tap-highlight-color: transparent; }}
  .spring {{ transition: transform .15s cubic-bezier(.22,1,.36,1), filter .15s, box-shadow .15s; }}
  .spring:active {{ transform: scale(0.968); filter: brightness(0.93); }}

  /* === 1. STACKED GLASS ROWS (TAM GENİŞLİK SATIRLAR) === */
  .d1-choices {{ display: flex; flex-direction: column; gap: 7px; }}
  .d1-choice {{
    width: 100%; padding: 12px 14px; border-radius: 16px;
    display: flex; align-items: center; justify-content: space-between; gap: 10px;
    text-align: left; font-size: 14px; font-weight: 500; line-height: 1.32;
    background: linear-gradient(135deg, rgba(255,255,255,0.15), rgba(255,255,255,0.06));
    border: 1px solid rgba(255,255,255,0.22);
    box-shadow: inset 0 1px 0 rgba(255,255,255,0.28), 0 5px 14px rgba(0,0,0,0.18);
    color: #fff;
  }}
  .day-mode .d1-choice {{
    background: linear-gradient(135deg, rgba(255,255,255,0.94), rgba(255,255,255,0.76));
    border-color: rgba(255,255,255,0.9); color: #24151c;
    box-shadow: inset 0 1px 0 #fff, 0 4px 12px rgba(60,30,40,0.08);
  }}
  .d1-send {{
    width: 26px; height: 26px; border-radius: 50%; flex-shrink: 0;
    background: rgba(var(--accent-rgb), 0.22); color: var(--accent);
    display: flex; align-items: center; justify-content: center; font-size: 12px; font-weight: 700;
  }}
  .day-mode .d1-send {{ background: rgba(var(--accent-deep-rgb), 0.14); color: var(--accent-deep); }}
  .d1-act1 {{
    min-height: 46px; border-radius: 14px; padding: 0 14px; border: none;
    display: flex; align-items: center; justify-content: space-between;
    background: var(--primary-grad); color: #fff; font-size: 13.5px; font-weight: 600;
    box-shadow: inset 0 1px 0 rgba(255,255,255,0.34), 0 6px 16px rgba(0,0,0,0.22);
  }}
  .d1-chip {{
    padding: 3px 9px; border-radius: 999px; font-size: 11.5px; font-weight: 700;
    background: rgba(0,0,0,0.24); color: #fff;
  }}
  .d1-act2 {{
    min-height: 44px; border-radius: 14px; padding: 0 14px;
    display: flex; align-items: center; justify-content: space-between;
    background: rgba(255,255,255,0.08); border: 1px solid rgba(255,255,255,0.18);
    color: #fff; font-size: 13px; font-weight: 600;
  }}
  .day-mode .d1-act2 {{ background: rgba(255,255,255,0.62); border-color: rgba(80,45,58,0.16); color: #24151c; }}

  /* === 2. EDGE-LIT PRISM GLASS (SOL IŞIK ŞERİTLİ CAM) === */
  .d2-choices {{ display: grid; grid-template-columns: 1fr 1fr; gap: 8px; align-items: stretch; }}
  .d2-choice {{
    padding: 12px 12px 12px 15px; border-radius: 16px; position: relative; overflow: hidden;
    text-align: left; display: flex; align-items: center; font-size: 13.8px; font-weight: 500; line-height: 1.32;
    background: linear-gradient(155deg, rgba(255,255,255,0.13), rgba(255,255,255,0.05));
    border: 1px solid rgba(255,255,255,0.18); color: #fff;
    box-shadow: inset 0 1px 0 rgba(255,255,255,0.24), 0 6px 15px rgba(0,0,0,0.20);
  }}
  .day-mode .d2-choice {{
    background: rgba(255,255,255,0.88); border-color: rgba(255,255,255,0.9); color: #24151c;
  }}
  .d2-choice::before {{
    content: ""; position: absolute; left: 0; top: 10px; bottom: 10px; width: 3.5px;
    border-radius: 0 4px 4px 0; background: var(--accent);
    box-shadow: 0 0 10px var(--accent);
  }}
  .day-mode .d2-choice::before {{ background: var(--accent-deep); box-shadow: none; }}
  .d2-act1 {{
    min-height: 46px; border-radius: 14px; border: 1px solid rgba(var(--accent-rgb), 0.55);
    background: linear-gradient(135deg, rgba(var(--accent-rgb), 0.34), rgba(var(--accent-rgb), 0.16));
    box-shadow: inset 0 1px 0 rgba(255,255,255,0.35), 0 6px 18px rgba(0,0,0,0.22);
    color: #fff; font-size: 13.5px; font-weight: 700;
    display: flex; align-items: center; justify-content: center; gap: 8px;
  }}
  .day-mode .d2-act1 {{ background: var(--primary-grad); border: none; }}

  /* === 3. VISIONOS DOUBLE-WELL (ÇİFT KATMANLI YUVA) === */
  .d3-well {{
    padding: 5px; border-radius: 21px;
    background: rgba(0,0,0,0.26); border: 1px solid rgba(255,255,255,0.08);
    display: grid; grid-template-columns: 1fr 1fr; gap: 6px; align-items: stretch;
  }}
  .day-mode .d3-well {{ background: rgba(90,45,60,0.08); border-color: rgba(90,45,60,0.10); }}
  .d3-choice {{
    padding: 12px 11px; border-radius: 16px; border: 1px solid rgba(255,255,255,0.24);
    background: linear-gradient(180deg, rgba(255,255,255,0.17), rgba(255,255,255,0.07));
    box-shadow: inset 0 1.5px 0 rgba(255,255,255,0.34), 0 4px 10px rgba(0,0,0,0.22);
    color: #fff; font-size: 13.8px; font-weight: 500; line-height: 1.3; text-align: center;
    display: flex; align-items: center; justify-content: center;
  }}
  .day-mode .d3-choice {{
    background: linear-gradient(180deg, #ffffff, #f8eff1); color: #24151c;
    box-shadow: 0 3px 8px rgba(60,30,40,0.08);
  }}
  .d3-act-well {{
    padding: 4px; border-radius: 18px; background: rgba(0,0,0,0.22);
    display: flex; flex-direction: column; gap: 5px;
  }}
  .day-mode .d3-act-well {{ background: rgba(90,45,60,0.07); }}

  /* === 4. LIQUID CAPSULES & SPLIT ICON (YÜZEN KAPSÜL + İKON YUVASI) === */
  .d4-choices {{ display: grid; grid-template-columns: 1fr 1fr; gap: 8px; align-items: stretch; }}
  .d4-choice {{
    padding: 12px 13px; border-radius: 24px;
    background: radial-gradient(circle at 50% 0%, rgba(var(--accent-rgb), 0.24), rgba(255,255,255,0.06) 75%);
    border: 1px solid rgba(var(--accent-rgb), 0.40);
    box-shadow: inset 0 1.5px 0 rgba(255,255,255,0.36), 0 6px 16px rgba(0,0,0,0.20);
    color: #fff; font-size: 13.8px; font-weight: 500; line-height: 1.3; text-align: center;
    display: flex; align-items: center; justify-content: center;
  }}
  .day-mode .d4-choice {{
    background: radial-gradient(circle at 50% 0%, #ffffff, rgba(255,245,247,0.82));
    border-color: rgba(var(--accent-deep-rgb), 0.28); color: #24151c;
  }}
  .d4-act {{
    min-height: 46px; border-radius: 999px; padding: 5px 14px 5px 6px;
    display: flex; align-items: center; gap: 10px; border: none;
    background: var(--primary-grad); color: #fff; font-size: 13.5px; font-weight: 600;
    box-shadow: inset 0 1px 0 rgba(255,255,255,0.34), 0 6px 16px rgba(0,0,0,0.22);
  }}
  .d4-ico {{
    width: 34px; height: 34px; border-radius: 50%; background: rgba(255,255,255,0.20);
    display: flex; align-items: center; justify-content: center; font-size: 13px; flex-shrink: 0;
  }}
  .d4-act2 {{
    min-height: 44px; border-radius: 999px; padding: 4px 14px 4px 6px;
    display: flex; align-items: center; gap: 10px;
    background: rgba(255,255,255,0.08); border: 1px solid rgba(255,255,255,0.18);
    color: #fff; font-size: 13px; font-weight: 600;
  }}
  .day-mode .d4-act2 {{ background: rgba(255,255,255,0.68); border-color: rgba(80,45,58,0.16); color: #24151c; }}
  .day-mode .d4-act2 .d4-ico {{ background: rgba(var(--accent-deep-rgb), 0.12); color: var(--accent-deep); }}

  /* === 5. DRAFT SPEECH BUBBLE GLASS (TASLAK MESAJ BALONU) === */
  .d5-choices {{ display: grid; grid-template-columns: 1fr 1fr; gap: 8px; align-items: stretch; }}
  .d5-choice {{
    padding: 12px 12px 16px; border-radius: 20px 20px 5px 20px; position: relative;
    background: linear-gradient(145deg, rgba(var(--accent-rgb), 0.22), rgba(255,255,255,0.06));
    border: 1px solid rgba(var(--accent-rgb), 0.36);
    box-shadow: inset 0 1px 0 rgba(255,255,255,0.30), 0 6px 14px rgba(0,0,0,0.18);
    color: #fff; font-size: 13.8px; font-weight: 500; line-height: 1.3; text-align: left;
    display: flex; flex-direction: column; justify-content: space-between; gap: 8px;
  }}
  .day-mode .d5-choice {{
    background: linear-gradient(145deg, #ffffff, rgba(255,240,243,0.85));
    border-color: rgba(var(--accent-deep-rgb), 0.26); color: #24151c;
  }}
  .d5-hint {{
    align-self: flex-end; font-size: 10px; font-weight: 700; letter-spacing: .3px;
    color: var(--accent); opacity: 0.9;
  }}
  .day-mode .d5-hint {{ color: var(--accent-deep); }}

  /* === 6. TOP-GLOW SHIMMER GLASS (ÜST IŞIK HÜZMELİ CAM) === */
  .d6-choices {{ display: grid; grid-template-columns: 1fr 1fr; gap: 9px; align-items: stretch; }}
  .d6-choice {{
    padding: 13px 12px; border-radius: 18px; position: relative; overflow: hidden;
    background: rgba(255,255,255,0.08);
    border: 1px solid rgba(255,255,255,0.18);
    box-shadow: 0 8px 20px rgba(0,0,0,0.22);
    color: #fff; font-size: 13.8px; font-weight: 500; line-height: 1.32; text-align: center;
    display: flex; align-items: center; justify-content: center;
  }}
  .day-mode .d6-choice {{
    background: rgba(255,255,255,0.88); border-color: rgba(255,255,255,0.95); color: #24151c;
  }}
  .d6-choice::after {{
    content: ""; position: absolute; top: 0; left: 18%; right: 18%; height: 2px;
    border-radius: 999px; background: linear-gradient(90deg, transparent, var(--accent), transparent);
  }}
  .day-mode .d6-choice::after {{ background: linear-gradient(90deg, transparent, var(--accent-deep), transparent); }}

  .footer {{ text-align: center; margin-top: 26px; font-size: 13px; color: var(--dim); line-height: 1.6; }}
</style>
</head>
<body>
  <div class="header">
    <div class="label">Open Line · Liquid Glass Buton Varyasyonları</div>
    <h1>Liquid Glass Üzerine 6 Farklı Buton Formu</h1>
    <p class="sub">Hepsi <strong>Liquid Glass</strong> cam dokusunu ve yaylı basma hissini korur; ancak <strong>şekil, yerleşim ve aksiyon rozetleri</strong> birbirinden tamamen farklıdır.</p>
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
  </div>

  <div class="grid" id="grid"></div>

  <div class="footer">
    Beğendiğiniz formun numarasını (<strong>1–6</strong>) veya karışımını (ör. <em>"1'in alt alta cevapları + 4'ün yuvarlak ikonlu aksiyonları"</em>) yazmanız yeterli.
  </div>

<script>
let story = 'rose';
let mode = 'night';
let selected = 1;

function render() {{
  const isIce = story === 'ice';
  const isDay = mode === 'day';

  const vars = isIce
    ? `--accent:#9BCBE7; --accent-rgb:155,203,231; --accent-deep:#255a7d; --accent-deep-rgb:37,90,125; --primary-grad:linear-gradient(135deg,#3d7ca6,#255475);`
    : `--accent:#F0B4BB; --accent-rgb:240,180,187; --accent-deep:#8f374b; --accent-deep-rgb:143,55,75; --primary-grad:linear-gradient(135deg,#b54c64,#842f44);`;

  const opt1 = isIce ? 'Sığınağa gir.' : 'İyi bari, sakin ol.';
  const opt2 = isIce
    ? 'Önce feneri yak, batarya durumunu hemen kontrol et.'
    : 'Boşver gül geç, bu gaf ortamı bayağı yumuşatır zaten.';
  const waitTitle = isIce ? 'Emre geçide tırmanıyor' : 'Atacan ile Simay kahve söylüyor';
  const phoneCls = `${{isIce ? 'ice' : 'rose'}}-${{mode}} ${{isDay ? 'day-mode' : 'night-mode'}}`;

  const cards = [
    {{
      id: 1,
      title: '1 · Tam Genişlik Cam Satırlar + Rozetli Aksiyon',
      desc: 'Cevaplar iki dar kutuya sıkışmak yerine alt alta ferah satırlar hâlinde dizilir; sağda gönderim ikonu ve aksiyonlarda fiyat/süre hapı bulunur.',
      badge: 'Çok Ferah',
      body: `
        <div>
          <div class="sec-lbl">Cevap Seçenekleri</div>
          <div class="d1-choices">
            <button type="button" class="d1-choice spring"><span>${{opt1}}</span><span class="d1-send">↑</span></button>
            <button type="button" class="d1-choice spring"><span>${{opt2}}</span><span class="d1-send">↑</span></button>
          </div>
        </div>
        <div>
          <div class="sec-lbl">Aksiyonlar</div>
          <div class="wait-card">
            <div class="wait-top"><span>${{waitTitle}}</span><span class="wait-time">14:32</span></div>
            <button type="button" class="d1-act1 spring"><span>▶ Reklam izle</span><span class="d1-chip">-15 dk</span></button>
            <button type="button" class="d1-act2 spring"><span>⏭ Tam Erişim ile geç</span><span class="d1-chip" style="background:rgba(var(--accent-rgb),0.22);color:${{isDay ? 'var(--accent-deep)' : 'var(--accent)'}}">$4.99</span></button>
          </div>
        </div>
      `,
    }},
    {{
      id: 2,
      title: '2 · Sol Işık Şeritli Cam (Edge-Lit Glass)',
      desc: 'Yan yana cam kartların sol kenarında parlayan ince tema çizgisi ve yarı saydam cam birincil aksiyon.',
      body: `
        <div>
          <div class="sec-lbl">Cevap Seçenekleri</div>
          <div class="d2-choices">
            <button type="button" class="d2-choice spring"><span>${{opt1}}</span></button>
            <button type="button" class="d2-choice spring"><span>${{opt2}}</span></button>
          </div>
        </div>
        <div>
          <div class="sec-lbl">Aksiyonlar</div>
          <div class="wait-card">
            <div class="wait-top"><span>${{waitTitle}}</span><span class="wait-time">14:32</span></div>
            <button type="button" class="d2-act1 spring"><span>▶</span><span>Reklam izle · 15 dk kısalt</span></button>
            <button type="button" class="d1-act2 spring" style="justify-content:center;gap:7px"><span>⏭ Tam Erişim ile geç · $4.99</span></button>
          </div>
        </div>
      `,
    }},
    {{
      id: 3,
      title: '3 · Çift Katmanlı Yuva (VisionOS / Oyuk Cam)',
      desc: 'Cevap tuşları koyu cam bir tepsi (well) içinde havada asılı durur; çok derinlikli ve özgün Apple hissi verir.',
      body: `
        <div>
          <div class="sec-lbl">Cevap Seçenekleri</div>
          <div class="d3-well">
            <button type="button" class="d3-choice spring"><span>${{opt1}}</span></button>
            <button type="button" class="d3-choice spring"><span>${{opt2}}</span></button>
          </div>
        </div>
        <div>
          <div class="sec-lbl">Aksiyonlar</div>
          <div class="wait-card">
            <div class="wait-top"><span>${{waitTitle}}</span><span class="wait-time">14:32</span></div>
            <div class="d3-act-well">
              <button type="button" class="d1-act1 spring" style="justify-content:center;gap:7px;border-radius:14px"><span>▶ Reklam izle · 15 dk kısalt</span></button>
              <button type="button" class="d1-act2 spring" style="justify-content:center;gap:7px;border-radius:14px;border:none"><span>⏭ Tam Erişim ile geç · $4.99</span></button>
            </div>
          </div>
        </div>
      `,
    }},
    {{
      id: 4,
      title: '4 · Yüzen Kapsüller + Dairesel İkon Yuvası',
      desc: 'Köşesiz oval cam kapsüller ve sol tarafında dairesel ikon rozeti taşıyan hap aksiyon butonları.',
      badge: 'Modern iOS',
      body: `
        <div>
          <div class="sec-lbl">Cevap Seçenekleri</div>
          <div class="d4-choices">
            <button type="button" class="d4-choice spring"><span>${{opt1}}</span></button>
            <button type="button" class="d4-choice spring"><span>${{opt2}}</span></button>
          </div>
        </div>
        <div>
          <div class="sec-lbl">Aksiyonlar</div>
          <div class="wait-card">
            <div class="wait-top"><span>${{waitTitle}}</span><span class="wait-time">14:32</span></div>
            <button type="button" class="d4-act spring"><span class="d4-ico">▶</span><span>Reklam izle · 15 dk kısalt</span></button>
            <button type="button" class="d4-act2 spring"><span class="d4-ico">⏭</span><span>Tam Erişim ile geç · $4.99</span></button>
          </div>
        </div>
      `,
    }},
    {{
      id: 5,
      title: '5 · Taslak Mesaj Balonu Camı',
      desc: 'Sağ alt köşesi konuşma balonu gibi sivri cam kartlar ve altında küçük "Gönder ↗" imzası.',
      body: `
        <div>
          <div class="sec-lbl">Cevap Seçenekleri</div>
          <div class="d5-choices">
            <button type="button" class="d5-choice spring"><span>${{opt1}}</span><span class="d5-hint">Gönder ↗</span></button>
            <button type="button" class="d5-choice spring"><span>${{opt2}}</span><span class="d5-hint">Gönder ↗</span></button>
          </div>
        </div>
        <div>
          <div class="sec-lbl">Aksiyonlar</div>
          <div class="wait-card">
            <div class="wait-top"><span>${{waitTitle}}</span><span class="wait-time">14:32</span></div>
            <button type="button" class="d1-act1 spring"><span>▶ Reklam izle</span><span class="d1-chip">-15 dk</span></button>
            <button type="button" class="d1-act2 spring"><span>⏭ Tam Erişim ile geç</span><span class="d1-chip" style="background:rgba(var(--accent-rgb),0.22);color:${{isDay ? 'var(--accent-deep)' : 'var(--accent)'}}">$4.99</span></button>
          </div>
        </div>
      `,
    }},
    {{
      id: 6,
      title: '6 · Üst Işık Hüzmeli Cam (Top-Glow Shimmer)',
      desc: 'Üst kenarında ince parlayan tema ışığı taşıyan sade cam kartlar ve yuvarlak kapsül aksiyonlar.',
      body: `
        <div>
          <div class="sec-lbl">Cevap Seçenekleri</div>
          <div class="d6-choices">
            <button type="button" class="d6-choice spring"><span>${{opt1}}</span></button>
            <button type="button" class="d6-choice spring"><span>${{opt2}}</span></button>
          </div>
        </div>
        <div>
          <div class="sec-lbl">Aksiyonlar</div>
          <div class="wait-card">
            <div class="wait-top"><span>${{waitTitle}}</span><span class="wait-time">14:32</span></div>
            <button type="button" class="d4-act spring" style="justify-content:center;padding:0 16px"><span>▶ Reklam izle · 15 dk kısalt</span></button>
            <button type="button" class="d4-act2 spring" style="justify-content:center;padding:0 16px"><span>⏭ Tam Erişim ile geç · $4.99</span></button>
          </div>
        </div>
      `,
    }},
  ];

  const grid = document.getElementById('grid');
  grid.innerHTML = '';
  cards.forEach(c => {{
    const el = document.createElement('div');
    el.className = 'v-card' + (c.id === selected ? ' selected' : '');
    el.innerHTML = `
      <div class="v-head" onclick="selectStyle(${{c.id}})">
        <div>
          <div class="v-title">${{c.title}}</div>
          <div class="v-desc">${{c.desc}}</div>
        </div>
        ${{c.badge ? `<span class="badge">${{c.badge}}</span>` : ''}}
      </div>
      <div class="phone ${{phoneCls}}" style="${{vars}}">
        ${{c.body}}
      </div>
    `;
    grid.appendChild(el);
  }});
}}

function selectStyle(id) {{ selected = id; render(); }}
function setStory(s) {{
  story = s;
  document.getElementById('tRose').className = 'pill' + (s === 'rose' ? ' on-rose' : '');
  document.getElementById('tIce').className = 'pill' + (s === 'ice' ? ' on-ice' : '');
  render();
}}
function setMode(m) {{
  mode = m;
  document.getElementById('mNight').className = 'pill' + (m === 'night' ? ' on' : '');
  document.getElementById('mDay').className = 'pill' + (m === 'day' ? ' on' : '');
  render();
}}

render();
</script>
</body>
</html>"""

    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(html, encoding="utf-8")
    print(f"Wrote {OUT} ({OUT.stat().st_size:,} bytes)")


if __name__ == "__main__":
    build()
