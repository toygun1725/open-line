const $ = (id) => document.getElementById(id);
const catalog = BUNDLE.catalog;
const entries = catalog.stories;
const key = "openline.preview.v1";
const blank = () => ({ lang: "tr", paid: false, muted: false, ambienceMuted: false, font: "serif", replyFont: "serif", runs: {} });
function readSave() {
  try {
    const parsed = { ...blank(), ...JSON.parse(localStorage.getItem(key)) };
    for (const [id, run] of Object.entries(parsed.runs || {})) {
      const currentVersion = BUNDLE.stories[id]?.manifest?.version;
      if (!run || (currentVersion && run.version !== currentVersion)) {
        delete parsed.runs[id];
      }
    }
    return parsed;
  } catch {
    return blank();
  }
}
let frozenTime = null;
const previewNow = () => frozenTime ?? Date.now();
let state = reviewMode ? blank() : readSave(),
  scene = "play",
  active = null,
  expanded = null,
  modal = null,
  lastStamp = "",
  ad = null,
  restoreNote = "",
  islandExpanded = false;
const tr = (a, b) => (state.lang === "tr" ? a : b);
const loc = (o) => o?.[state.lang] || "";
const esc = (x) =>
  String(x).replace(
    /[&<>"']/g,
    (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c],
  );
const entry = (id) => entries.find((s) => s.id === id);
const visible = (run, now) => run?.events.filter((e) => e.at <= now) || [];
const msg = (e) => loc(e.text).replace(/\{(\w+)\}/g, (_, k) => e.vars?.[k] ?? "");
function save() {
  if (!reviewMode && scene === "play") {
    try {
      localStorage.setItem(key, JSON.stringify(state));
    } catch {}
  }
}
let lastSoundByTheme = {};
function sound(src, vol = 0.3) {
  if (!reviewMode && !state.muted && src) {
    const a = new Audio("data:audio/wav;base64," + src);
    a.volume = Math.min(1, vol * (0.93 + Math.random() * 0.12));
    a.playbackRate = 0.96 + Math.random() * 0.08;
    a.play().catch(() => {});
  }
}
function playIncomingCue(theme, glitchLevel = 0) {
  const pool = (theme === "ice_blue" ? SOUNDS.iceIn : SOUNDS.warmIn) || [];
  const filtered = pool.length > 1 ? pool.filter((s) => s !== lastSoundByTheme[theme]) : pool;
  const pick = filtered[Math.floor(Math.random() * filtered.length)] || CLICK;
  if (pick) lastSoundByTheme[theme] = pick;
  sound(pick, 0.32);
  if (glitchLevel >= 2 && SOUNDS.glitch) sound(SOUNDS.glitch, 0.22);
}
function playFeedbackForEvents(events) {
  if (!events.length || !active) return;
  const story = entry(active);
  let hasMsg = false, maxGlitch = 0, alertSev = null, endNeg = null;
  for (const ev of events) {
    if (ev.kind === "message") {
      hasMsg = true;
      maxGlitch = Math.max(maxGlitch, ev.glitchLevel ?? 0);
    } else if (ev.kind === "system" && ev.severity && ev.severity !== "info") {
      if (ev.severity === "critical" || !alertSev) alertSev = ev.severity;
    } else if (ev.kind === "ending") {
      endNeg = Boolean(story.endings?.[ev.endingId]?.isNegative);
    }
  }
  if (hasMsg) playIncomingCue(story.theme, maxGlitch);
  else if (alertSev === "critical" && SOUNDS.alert) sound(SOUNDS.alert, 0.32);
  else if (alertSev === "warning" && SOUNDS.glitch) sound(SOUNDS.glitch, 0.22);
  else if (alertSev === "success" && SOUNDS.posEnd) sound(SOUNDS.posEnd, 0.26);
  if (endNeg !== null) sound(endNeg ? (SOUNDS.negEnd || SWITCH) : (SOUNDS.posEnd || SWITCH), 0.38);
}
let ambCtx = null, ambGain = null, ambFilter = null, ambOsc = null, ambProfile = "";
function currentAmbienceProfile() {
  if (reviewMode || state.ambienceMuted || document.hidden) return "none";
  if (!active) return "nightMenu";
  const story = entry(active);
  const run = state.runs[active];
  const now = previewNow();
  const events = visible(run, now);
  if (story.theme === "ice_blue") {
    const val = events.findLast((e) => e.vars)?.vars?.[story.metricVar] ?? 100;
    return val < 35 ? "iceCritical" : "iceBlizzard";
  }
  const stage = events.reduce((cur, e) => (e.kind === "delay" ? Math.max(cur, e.spec.currentStage) : cur), 1);
  return stage >= 3 ? "warmPub" : "warmCafe";
}
function ensureAmbienceGraph() {
  if (ambCtx || reviewMode) return;
  const Ctx = window.AudioContext || window.webkitAudioContext;
  if (!Ctx) return;
  ambCtx = new Ctx();
  const len = ambCtx.sampleRate * 4;
  const buf = ambCtx.createBuffer(1, len, ambCtx.sampleRate);
  const data = buf.getChannelData(0);
  let last = 0;
  for (let i = 0; i < len; i++) {
    last = (last + 0.04 * (Math.random() * 2 - 1)) / 1.04;
    data[i] = last * 2.5;
  }
  const src = ambCtx.createBufferSource();
  src.buffer = buf;
  src.loop = true;
  ambFilter = ambCtx.createBiquadFilter();
  ambFilter.type = "lowpass";
  ambFilter.frequency.value = 320;
  ambOsc = ambCtx.createOscillator();
  ambOsc.type = "sine";
  ambOsc.frequency.value = 110;
  const oscGain = ambCtx.createGain();
  oscGain.gain.value = 0.06;
  ambGain = ambCtx.createGain();
  ambGain.gain.value = 0;
  src.connect(ambFilter);
  ambFilter.connect(ambGain);
  ambOsc.connect(oscGain);
  oscGain.connect(ambGain);
  ambGain.connect(ambCtx.destination);
  src.start();
  ambOsc.start();
}
function syncAmbience(fromGesture = false) {
  const next = currentAmbienceProfile();
  if (fromGesture && next !== "none") ensureAmbienceGraph();
  if (!ambCtx || !ambGain) return;
  if (ambCtx.state === "suspended" && next !== "none" && fromGesture) ambCtx.resume().catch(() => {});
  if (ambProfile === next) return;
  ambProfile = next;
  const t = ambCtx.currentTime;
  const cfg = {
    none: [0, 260, 110],
    nightMenu: [0.055, 260, 110],
    warmCafe: [0.045, 210, 146.5],
    warmPub: [0.060, 340, 130.5],
    iceBlizzard: [0.075, 580, 264],
    iceCritical: [0.095, 860, 528],
  }[next] || [0, 260, 110];
  ambGain.gain.setTargetAtTime(cfg[0], t, 0.25);
  ambFilter.frequency.setTargetAtTime(cfg[1], t, 0.25);
  ambOsc.frequency.setTargetAtTime(cfg[2], t, 0.25);
}
function btn(action, label, cls = "action", extra = "") {
  return '<button class="' + cls + '" data-action="' + action + '" ' + extra + ">" + esc(label) + "</button>";
}
function openRun(id) {
  const s = entry(id);
  if (!s.isFree && !state.paid) {
    modal = "purchase";
    return;
  }
  state.runs[id] ??= newRun(id, previewNow());
  active = id;
  expanded = null;
  save();
}
function home() {
  const now = previewNow(),
    locale = tr("tr-TR", "en-GB");
  return (
    '<header class="top"><span class="wordmark">' +
    esc(loc(catalog.appTitle)) +
    "</span>" +
    btn("settings", "⚙", "gear", 'aria-label="' + tr("Ayarlar", "Settings") + '"') +
    '</header><div class="clockarea"><div class="date">' +
    esc(new Date(now).toLocaleDateString(locale, { weekday: "long", day: "numeric", month: "long" })) +
    '</div><div class="clock" id="menuClock">' +
    '</div></div><div class="inbox-scroll"><section class="inbox">' +
    entries
      .map((s) => {
        const run = state.runs[s.id],
          events = visible(run, now),
          last = events.filter((e) => e.kind === "message").at(-1),
          locked = !s.isFree && !state.paid;
        const direct = Boolean(run) && !locked;
        const isExpanded = !direct && expanded === s.id;
        const action = locked
          ? tr("Tam Erişimi aç", "Unlock All Access")
          : tr("Hatta bağlan", "Connect");
        const time = last ? new Date(last.at).toLocaleTimeString(locale, {
          hour: "2-digit", minute: "2-digit", hourCycle: "h23",
        }) : "";
        const name = loc(s.senderName);
        const unread = run && !locked
          ? events.reduce((sum, ev, idx) => (idx > (run.lastRead ?? -1) && ev.kind === "message" ? sum + 1 : sum), 0)
          : 0;
        const endingsCount = run?.endings?.length ?? 0;
        const totalEndings = Object.keys(s.endings || {}).length || 3;
        const endingsDots = Array.from({ length: totalEndings }, (_, idx) =>
          '<i class="' + (idx < endingsCount ? "hit" : "") + '"></i>'
        ).join("");
        const endingsBadge = endingsCount > 0
          ? '<span class="endings-progress"><span class="endings-dots" aria-hidden="true">' +
            endingsDots + "</span>" + esc(tr(endingsCount + "/" + totalEndings + " Son", endingsCount + "/" + totalEndings + " Endings")) + "</span>"
          : "";
        const activeDelay = events.findLast((ev) => ev.kind === "delay" && ev.until > now);
        const lastEvent = events.at(-1);
        let tailState = "";
        if (!locked && run) {
          if (reachedEnd(run, now)) {
            tailState = '<span class="live-pill">' + esc(tr("Tamamlandı", "Completed")) + "</span>";
          } else if (activeDelay) {
            tailState = '<span class="live-pill countdown"><span class="timer-icon" aria-hidden="true"></span><span data-until="' + activeDelay.until + '"></span></span>';
          } else if (lastEvent?.kind === "choice" && lastEvent.chosen == null) {
            tailState = '<span class="live-pill"><i class="live-dot" aria-hidden="true"></i>' + esc(tr("Yanıt bekliyor", "Your turn")) + "</span>";
          } else if (lastEvent?.kind === "gate" && !lastEvent.cleared) {
            tailState = '<span class="live-pill">' + esc(tr("Perde arası", "Act break")) + "</span>";
          } else if (time) {
            tailState = "<time>" + esc(time) + "</time>";
          }
        } else if (time) {
          tailState = "<time>" + esc(time) + "</time>";
        }
        return (
          '<article class="card" data-theme="' + esc(s.theme) +
          '"><button class="row" data-action="' + (direct ? "connect" : "expand") +
          '" data-id="' + s.id + '"' +
          (direct ? "" : ' aria-expanded="' + isExpanded + '"') +
          '><span class="avatar" aria-hidden="true">' +
          esc(name[0]) +
          '</span><span class="msg"><span class="by-row"><span class="by">' +
          esc(name) +
          "</span>" +
          (unread > 0 ? '<span class="unread-badge">' + unread + "</span>" : "") +
          '</span><span class="sub-row"><span class="storytitle">' +
          esc(loc(s.title)) +
          "</span>" + endingsBadge + '</span><span class="snippet">' +
          esc(last ? msg(last) : loc(s.invitation)) +
          '</span></span><span class="row-tail">' +
          tailState +
          (locked ? '<span class="line-lock" role="img" aria-label="' + tr("Kilitli", "Locked") + '"></span>' :
            '<span class="row-chevron" aria-hidden="true">' + (isExpanded ? "⌄" : "›") + '</span>') +
          "</span></button>" +
          (isExpanded
            ? '<div class="detail"><p>' +
              esc(loc(s.synopsis)) +
              "</p>" +
              endingsBadge +
              (locked ? '<p class="notice">' + esc(loc(catalog.iapPriceDisplay)) + "</p>" : "") +
              btn("connect", action, "action", 'data-id="' + s.id + '"') +
              "</div>"
            : "") +
          "</article>"
        );
      })
      .join("") +
    "</section></div>"
  );
}
function isTyping(run, count, now) {
  const last = run.events[count - 1];
  return run.events[count]?.kind === "message" && !(last?.kind === "delay" && last.until > now);
}
let renderedRun = null;
let renderedCount = 0;
let renderedModal = null;
let renderedLine = null;
let restoreFocus = null;
let unreadIndex = -1;
let resumeReading = true;
const nearTail = (feed) => feed.scrollHeight - feed.scrollTop - feed.clientHeight < 45;
function updateReadPosition(feed, run) {
  if (!feed.isConnected || modal || document.hidden || run !== state.runs[active]) return;
  const viewport = feed.getBoundingClientRect();
  const messages = feed.querySelectorAll("[data-message]");
  let seen = run.lastRead ?? -1;
  for (const bubble of messages) {
    const rect = bubble.getBoundingClientRect();
    if (Math.min(rect.bottom, viewport.bottom) - Math.max(rect.top, viewport.top) >= Math.min(32, rect.height))
      seen = Math.max(seen, Number(bubble.dataset.message));
  }
  if (seen > (run.lastRead ?? -1)) {
    run.lastRead = seen;
    save();
  }
  $("jumpMessage").hidden = !messages.length || Number(messages[messages.length - 1].dataset.message) <= seen || nearTail(feed);
}
function chatHeader(story, events, now) {
  const lastDelay = events.findLast((event) => event.kind === "delay");
  const activeDelay = lastDelay?.until > now ? lastDelay : null;
  const stage = activeDelay?.spec.currentStage ?? events.reduce(
    (current, event) => event.kind === "delay" ? Math.max(current, event.spec.currentStage) : current,
    1,
  );
  const total = story.stageLabels.length;
  const stageName = loc(story.stageLabels[Math.max(0, Math.min(total - 1, stage - 1))]);
  const value = events.findLast((event) => event.vars)?.vars[story.metricVar] ??
    BUNDLE.stories[story.id].manifest.variables[story.metricVar]?.default ?? 100;
  const status = value >= 80 ? tr("Çok İyi", "Great")
    : value >= 55 ? tr("İyi", "Good")
    : value >= 35 ? tr("Gergin", "Tense") : tr("Kritik", "Critical");
  const stageLabel = tr("Aşama " + stage + " / " + total + ", " + stageName, "Stage " + stage + " of " + total + ", " + stageName);
  const bars = story.stageLabels.map((_, index) => index < stage ? "<i class=\"filled\"></i>" : "<i></i>").join("");
  return (
    '<header class="chathead"><div class="chatnav">' +
    btn("home", "‹", "navback", 'aria-label="' + tr("Ana menü", "Main menu") + '"') +
    "<h1>" + esc(loc(story.title)) + "</h1>" +
    btn("settings", "⚙", "gear", 'aria-label="' + tr("Ayarlar", "Settings") + '"') +
    '</div><div class="chatmeta">' +
    '<div class="chatprogress' + (value < 30 ? ' critical' : '') + '" role="img" aria-label="' +
    esc(stageLabel) + '"><div class="chatbars">' + bars + '</div><div class="chatstage"><span>' +
    esc(stage + "/" + total + (stageName ? " · " + stageName : "")) + '</span><span class="chatsignal">' +
    esc(story.signalCode) + '</span></div></div><div class="chatmetrics">' +
    '<span class="chatstatus' + (value < 35 ? ' urgent' : '') + '" aria-label="' +
    esc(loc(story.metricLabel) + ", " + status) + '">' + esc(loc(story.metricLabel) + ": " + status) + "</span>" +
    (activeDelay ? '<span class="chattimer"><span class="timer-icon" aria-hidden="true"></span><span data-until="' +
      activeDelay.until + '"></span></span>' : "") +
    "</div></div></header>"
  );
}
function formatErodedHtml(text, integrity, glitch) {
  const sev = Math.min(1, Math.max(glitch * 0.25, Math.max(0, 36 - integrity) / 24));
  const chars = Array.from(text);
  const keep = Math.max(18, Math.floor(chars.length * (1 - sev * 0.35)));
  const head = chars.slice(0, keep).map((ch, idx) => {
    const hash = ((idx * 41 + integrity * 19) % 100) / 100;
    if (hash < sev * 0.65 && ch !== " ") {
      return '<span class="eroded-fade">' + esc(ch) + "</span>";
    }
    return esc(ch);
  }).join("");
  return head + (keep < chars.length ? '<span class="eroded-fade">—</span>' : "");
}
function chat() {
  const s = entry(active),
    run = state.runs[active],
    now = previewNow(),
    events = visible(run, now);
  const locale = tr("tr-TR", "en-GB");
  const lastMsgIdx = events.findLastIndex((ev) => ev.kind === "message");
  const typing = isTyping(run, events.length, now)
    ? '<div class="typing" role="status"><span class="typing-dots" aria-hidden="true"><i></i><i></i><i></i></span>' +
      esc(loc(s.senderName) + tr(" yazıyor…", " is typing…")) + "</div>"
    : "";
  const markup = events
    .map((e, i) => {
      if (e.kind === "message") {
        const arriving = renderedRun === run && i >= renderedCount && now - e.at < 1000;
        const prevIsMsg = events[i - 1]?.kind === "message";
        const nextIsMsg = events[i + 1]?.kind === "message";
        const posClass = !prevIsMsg && !nextIsMsg ? "pos-single"
          : !prevIsMsg && nextIsMsg ? "pos-first"
          : prevIsMsg && nextIsMsg ? "pos-middle" : "pos-last";
        const rawText = msg(e);
        const integrity = e.vars?.[s.metricVar] ?? 100;
        const glitch = e.glitchLevel ?? 0;
        const shouldErode = i === lastMsgIdx && (glitch >= 2 || (s.theme === "ice_blue" && integrity < 36));
        const bodyHtml = shouldErode ? formatErodedHtml(rawText, integrity, glitch) : esc(rawText);
        const timeHtml = !nextIsMsg
          ? '<span class="bubble-time">' + esc(new Date(e.at).toLocaleTimeString(locale, { hour: "2-digit", minute: "2-digit", hourCycle: "h23" })) + "</span>"
          : "";
        return (i === unreadIndex ? '<div class="unread-line">' + tr("Yeni mesajlar", "New messages") + "</div>" : "") +
          (!prevIsMsg ? '<div class="sender-label">' + esc(loc(s.senderName)) + "</div>" : "") +
          '<div data-message="' + i + '" class="bubble ' + posClass + (arriving ? " arriving" : "") + '"><span class="bubble-body">' +
          bodyHtml + "</span>" + timeHtml + "</div>";
      }
      if (e.kind === "system") return '<div class="tele' + (e.severity === "critical" ? " critical" : "") + '">' + esc(msg(e)) + "</div>";
      if (e.kind === "delay")
        return e.until > now
          ? '<div class="wait-card"><div class="wait-head"><span class="wait-dot" aria-hidden="true"></span><span class="wait-body">' +
              esc(loc(e.spec.statusBody)) +
              '</span><span class="wait-timer" data-until="' +
              e.until +
              '"></span></div><div class="wait-note">' +
              esc(tr("Uygulamayı kapatabilirsin — yeni mesaj geldiğinde bildirim alacaksın.", "You can lock your phone — we'll notify you when a new message arrives.")) +
              "</div>" +
              (state.paid
                ? btn("skip-wait", tr("Beklemeyi geç →", "Skip wait →"), "wait-skip")
                : btn("paywall", tr("Tam Erişim ile beklemeyi geç", "Skip wait with All-Access"), "wait-upsell")) +
              "</div>"
          : "";
      if (e.kind === "choice") {
        if (e.chosen != null && e.options[e.chosen]) {
          const other = e.options.find((_, idx) => idx !== e.chosen);
          return (
            '<div class="choices answered"><div class="sent-bubble">' +
            esc(loc(e.options[e.chosen].label)) +
            "</div>" +
            (other ? '<div class="other-choice">↪ ' + esc(tr("Diğer seçenek: ", "Other option: ") + loc(other.label)) + "</div>" : "") +
            "</div>"
          );
        }
        return (
          '<div class="choices">' +
          e.options
            .map((o, k) =>
              btn(
                "answer",
                loc(o.label),
                "",
                'data-num="' + i + '" data-opt="' + k + '"',
              ),
            )
            .join("") +
          "</div>"
        );
      }
      if (e.kind === "gate")
        return e.cleared
          ? '<div class="act-divider">' + esc(tr("PERDE " + e.nextAct + " · " + loc(e.title), "ACT " + e.nextAct + " · " + loc(e.title))) + "</div>"
          : '<section class="panel gate-card"><h3>' +
              esc(loc(e.title)) +
              "</h3><p>" +
              esc(loc(e.subtitle)) +
              "</p>" +
              btn("gate", tr("Reklam izle ve devam et", "Watch ad and continue")) +
              btn("paywall", tr("Tam Erişim", "All Access"), "alt") +
              "</section>";
      if (e.kind === "ending") {
        const endingsMap = s.endings || {};
        const meta = endingsMap[e.endingId];
        const badgeText = meta ? loc(meta.badge) : String(e.endingId || "").toUpperCase();
        const discovered = new Set([...(run.endings || []), ...(e.endingId ? [e.endingId] : [])]);
        const keys = Object.keys(endingsMap).sort();
        const slotsHtml = keys.length
          ? '<div class="endings-collection"><div class="endings-collection-title">' +
            esc(tr("KEŞFEDİLEN SONLAR · " + discovered.size + "/" + keys.length, "ENDINGS DISCOVERED · " + discovered.size + "/" + keys.length)) +
            "</div>" +
            keys.map((eid) => {
              const unlocked = discovered.has(eid);
              const label = unlocked ? loc(endingsMap[eid].badge) : tr("Kilitli Son", "Locked Ending");
              return '<div class="ending-slot' + (unlocked ? " unlocked" : "") + '">' +
                (unlocked
                  ? '<span class="slot-icon unlocked" aria-hidden="true">✓</span>'
                  : '<span class="slot-icon locked" aria-hidden="true"></span>') +
                esc(label) + "</div>";
            }).join("") +
            "</div>"
          : "";
        return (
          '<section class="panel ending-card' + (meta?.isNegative ? " negative" : "") + '"><div class="ending-head"><span class="ending-badge">' +
          esc(badgeText) + '</span><span class="ending-endlabel">' + esc(tr("HAT SONLANDI", "LINE ENDED")) +
          "</span></div><h3>" +
          esc(loc(e.title)) +
          "</h3><p>" +
          esc(loc(e.summary)) +
          "</p>" +
          slotsHtml +
          btn(
            "replay",
            state.paid
              ? tr("Yeniden başla", "Play again")
              : tr("Reklam izle ve yeniden başla", "Watch ad and play again"),
          ) +
          btn("home", tr("Ana menüye dön", "Main menu"), "alt") +
          "</section>"
        );
      }
      return "";
    })
    .join("");
  renderedRun = run;
  renderedCount = events.length;
  return (
    chatHeader(s, events, now) +
    '<section class="feed">' +
    markup + typing +
    '</section><button type="button" hidden id="jumpMessage" class="jump-message">' +
    tr("Yeni mesaja git ↓", "Jump to new message ↓") + "</button>"
  );
}
function sheet() {
  if (!modal) return "";
  let inner = "";
  if (modal === "settings") {
    const extraFonts = Object.entries(PREVIEW_FONTS)
      .map(([id, name]) => '<option value="' + esc(id) + '">' + esc(name) + '</option>').join("");
    inner =
      "<h2>" +
      tr("Ayarlar", "Settings") +
      '</h2><div class="setting-list"><label>' +
      tr("Dil", "Language") +
      '<select id="language"' + (scene === "tableRead" ? " disabled" : "") +
      '><option value="tr">Türkçe</option><option value="en">English</option></select></label><label>' +
      tr("Mesaj yazısı", "Message font") +
      '<select id="font"><option value="serif">Serif</option><option value="mono">' +
      tr("Daktilo", "Typewriter") +
      '</option><option value="sans">' +
      tr("Geometrik", "Geometric") +
      "</option>" + extraFonts + '</select></label><p class="reply-sample message-sample">' +
      tr("Merhaba, mesajım ulaştı mı?", "Hello, did my message reach you?") + "</p>" +
      '<label>' + tr("Cevap yazısı", "Reply font") +
      '<select id="replyFont"><option value="serif">Serif</option><option value="sans">' +
      tr("Sade", "Sans serif") + '</option><option value="mono">' +
      tr("Eş aralıklı", "Monospaced") + '</option>' + extraFonts + '</select></label><p class="reply-sample">' +
      tr("Biraz bekle, buradayım.", "Give it a moment. I'm here.") + '</p>' +
      '<button class="sound-toggle" data-action="mute" role="switch" aria-checked="' + !state.muted + '">' +
      tr("Ses efektleri", "Sound effects") + '<i aria-hidden="true"></i></button>' +
      '<button class="sound-toggle" data-action="ambience-mute" role="switch" aria-checked="' + !state.ambienceMuted + '">' +
      tr("Ortam sesi", "Ambient sound") + '<i aria-hidden="true"></i></button></div>';
    const resetTargetId = active || Object.keys(state.runs)[0];
    if (resetTargetId && state.runs[resetTargetId]) {
      inner += '<div class="access-actions">' +
        btn("reset-line", tr("Aktif Hattı Sıfırla", "Reset Current Line"), "alt", 'data-id="' + esc(resetTargetId) + '"') +
        "</div>";
    }
    if (state.paid) {
      inner += '<div class="access-unlocked">✓ ' + esc(tr("Tam Erişim Aktif", "All-Access Unlocked")) + "</div>";
    } else {
      inner += '<div class="access-actions">' +
        btn("paywall", tr("Tam Erişimi Aç · $0.99", "Unlock All-Access · $0.99"), "access-link") +
        btn("restore", tr("Satın Alımı Geri Yükle", "Restore Purchases"), "alt") +
        (restoreNote ? '<p class="notice">' + esc(restoreNote) + "</p>" : "") +
        "</div>";
    }
  } else if (modal === "purchase") {
    const paidStories = entries.filter((s) => !s.isFree);
    const showcase = paidStories.map((s) =>
      '<div class="story-showcase"><div class="story-showcase-meta"><span>' +
      esc(loc(s.badge)) + "</span><span>·</span><span>" + esc(s.signalCode) +
      "</span></div><h3>" + esc(loc(s.title)) + "</h3><p>" + esc(loc(s.synopsis)) + "</p></div>"
    ).join("");
    inner =
      '<div class="paywall-kicker-row"><span class="paywall-kicker">' +
      esc(tr("TEK SEFERLİK AÇILIM", "ONE-TIME UNLOCK")) +
      '</span><span class="paywall-price">' + esc(loc(catalog.iapPriceDisplay)) + "</span></div>" +
      "<h2>" +
      tr("Tam Erişim", "All Access") +
      "</h2><p>" +
      tr(
        "Tek seferlik ödeme ile reklamlara veda et; kilitli tüm hikâyeleri ve gelecek tüm hatları aç.",
        "Unlock every locked story, every upcoming release, and ad-free play forever.",
      ) +
      "</p>" +
      showcase +
      '<div class="paywall-benefits"><div class="paywall-benefit"><strong>' +
      esc(tr("Beklemeleri İstediğin An Geç", "Skip Story Waits Anytime")) + "</strong><span>" +
      esc(tr("Saatler süren beklemeleri tek dokunuşla bir sonraki mesaja sar.", "Jump past multi-hour waits straight to the next message.")) +
      '</span></div><div class="paywall-benefit"><strong>' +
      esc(tr("Masa 7 — Reklamsız Tam Akış", "Table 7 — Zero Act-Break Ads")) + "</strong><span>" +
      esc(tr("Perde araları ve final tekrarları reklamsız.", "All act breaks and replays are ad-free.")) +
      '</span></div><div class="paywall-benefit"><strong>' +
      esc(tr("Gelecekteki Tüm Hikâyeler Dahil", "All Future Story Releases Included")) + "</strong><span>" +
      esc(tr("Abonelik yok; tek ödeme ile tüm güncellemeler senin.", "No recurring subscription; one-time unlock.")) +
      "</span></div></div>" +
      (restoreNote ? '<p class="notice">' + esc(restoreNote) + "</p>" : "") +
      btn("buy", tr("Satın almayı canlandır · $0.99", "Simulate purchase · $0.99")) +
      btn("restore", tr("Satın Alımı Geri Yükle", "Restore Purchases"), "alt");
  } else {
    inner =
      "<h2>" +
      tr("Örnek ödüllü reklam", "Sample rewarded ad") +
      "</h2><p>" +
      tr(
        "Bu önizlemede reklamın tamamlanmasını veya erken kapatılmasını deneyebilirsin.",
        "Try completing the simulated ad or closing it early.",
      ) +
      "</p>" +
      btn("reward", tr("Reklamı tamamla", "Complete ad"));
  }
  return (
    '<div class="overlay"><section class="sheet' +
    (modal === "settings" ? " preferences" : modal === "purchase" ? " paywall-sheet" : "") +
    '" role="dialog" aria-modal="true" aria-label="' + (modal === "settings" ? tr("Ayarlar", "Settings") :
      modal === "purchase" ? tr("Tam Erişim", "All Access") : tr("Örnek ödüllü reklam", "Sample rewarded ad")) + '">' +
    inner +
    btn("close", tr("Kapat", "Close"), "alt") +
    "</section></div>"
  );
}
function sceneIconSvg(name) {
  const paths = {
    "cup.and.saucer.fill": '<path d="M3 6h9v4a4 4 0 0 1-4 4H7a4 4 0 0 1-4-4V6zm9 1h1.5a2 2 0 0 1 0 4H12" fill="none" stroke="currentColor" stroke-width="1.5"/>',
    "fork.knife": '<path d="M5 2v6m0 0v6M3.5 2v4m3-4v4M11.5 2v12m0-12c1.5 1 1.5 4.5 0 6" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>',
    "figure.walk": '<circle cx="8.5" cy="3" r="1.4" fill="currentColor"/><path d="M6 14l2-4.5 2 2V14M5.5 7l2.5-1.5 2.5 1.5" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>',
    "moon.stars": '<path d="M10.5 2.5a5.5 5.5 0 1 0 3 9.8A4.5 4.5 0 0 1 10.5 2.5z" fill="none" stroke="currentColor" stroke-width="1.5"/>',
    "wind.snow": '<path d="M2 6h8a2 2 0 1 0-2-2M2 10h10a2 2 0 1 1-2 2" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>',
    "mountain.2": '<path d="M1.5 13L6 5l3 5 2-3 3.5 6z" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linejoin="round"/>',
    "thermometer.snowflake": '<path d="M8 2v8.5a2.5 2.5 0 1 0 0 3V2z" fill="none" stroke="currentColor" stroke-width="1.5"/>',
    "light.beacon.max": '<path d="M5 13l1-5h4l1 5M8 2v2M3.5 4.5l1.4 1.4M12.5 4.5l-1.4 1.4" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/>',
  };
  const body = paths[name] || '<path d="M2 8h2l2-4 2 8 2-6 2 2h2" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>';
  return '<svg width="13" height="13" viewBox="0 0 16 16" aria-hidden="true">' + body + "</svg>";
}
function statusLabel(story, events) {
  const val = events.findLast((e) => e.vars)?.vars?.[story.metricVar] ??
    BUNDLE.stories[story.id].manifest.variables[story.metricVar]?.default ?? 100;
  const word = val >= 80 ? tr("Çok İyi", "Great")
    : val >= 55 ? tr("İyi", "Good")
    : val >= 35 ? tr("Gergin", "Tense") : tr("Kritik", "Critical");
  return { val, word };
}
function renderIsland(now) {
  const island = $("island");
  if (!island) return;
  let activeItem = null;
  for (const s of entries) {
    const run = state.runs[s.id];
    if (!run) continue;
    const seen = visible(run, now);
    const delay = seen.findLast((e) => e.kind === "delay" && e.until > now);
    if (delay) {
      activeItem = { story: s, delay, seen };
      if (s.id === active) break;
    }
  }
  if (!activeItem || (active && scene === "play")) {
    island.className = "island";
    island.removeAttribute("data-action");
    island.removeAttribute("role");
    island.removeAttribute("tabindex");
    island.innerHTML = "";
    return;
  }
  const { story, delay, seen } = activeItem;
  const spec = delay.spec;
  const accent = story.theme === "ice_blue" ? "#7dd3fc" : "#fda4af";
  island.style.setProperty("--di-accent", accent);
  island.className = "island live" + (islandExpanded ? " expanded" : "");
  island.setAttribute("data-action", "toggle-island");
  island.setAttribute("role", "button");
  island.setAttribute("tabindex", reviewMode ? "-1" : "0");
  island.setAttribute("aria-expanded", String(islandExpanded));
  island.setAttribute("aria-label", loc(story.title));
  if (!islandExpanded) {
    island.innerHTML =
      '<span class="di-compact-lead"><span class="di-accent">' + sceneIconSvg(spec.icon) + "</span>" +
      esc(spec.currentStage + "/" + spec.totalStages) + "</span>" +
      '<span class="di-compact-trail di-accent di-time" data-until="' + delay.until + '"></span>';
    return;
  }
  const subtitle = esc(loc(story.senderName) + " · " + story.signalCode);
  const pct = Math.max(8, Math.min(96, Math.round(((now - delay.at) / Math.max(1, delay.until - delay.at)) * 100)));
  const bars = spec.stages.map((_, i) => {
    const step = i + 1;
    if (step < spec.currentStage) return '<i class="filled"></i>';
    if (step === spec.currentStage) return '<i class="active" style="--pct:' + pct + '%"></i>';
    return "<i></i>";
  }).join("");
  const labels = spec.stages.map((l, i) =>
    '<span class="' + (i + 1 <= spec.currentStage ? "filled" : "") + '">' + esc(loc(l)) + "</span>"
  ).join("");
  island.innerHTML =
    '<div class="di-exp-top"><div class="di-exp-lead"><span class="di-exp-icon di-accent">' +
    sceneIconSvg(spec.icon) + '</span><div class="di-exp-titles"><strong>' +
    esc(loc(story.title)) + "</strong><span>" + subtitle + '</span></div></div>' +
    '<span class="di-exp-pill di-accent" data-until="' + delay.until + '"></span></div>' +
    '<div class="di-exp-body">' + esc(loc(spec.statusBody)) + "</div>" +
    '<div class="la-bars">' + bars + '</div><div class="stages">' + labels + "</div>";
}
function render() {
  const screen = $("screen");
  const inboxOffset = screen.querySelector(".inbox-scroll")?.scrollTop ?? 0;
  const previous = screen.querySelector(".feed");
  const stick = !previous || nearTail(previous);
  const pos = previous?.scrollTop ?? 0;
  const run = state.runs[active];
  const returning = run && (resumeReading || renderedRun !== run || (renderedModal && !modal));
  if (returning || !run) unreadIndex = -1;
  if (run && Number.isInteger(run.lastRead) && (returning || (!stick && unreadIndex < 0))) {
    unreadIndex = visible(run, previewNow()).findIndex((event, i) => i > run.lastRead && event.kind === "message");
  }
  resumeReading = false;
  const focused = document.activeElement;
  const action = focused?.dataset.action;
  const focusedSelector = focused?.id ? "#" + CSS.escape(focused.id) : action
    ? '[data-action="' + action + '"]' + (focused.dataset.id ? '[data-id="' + focused.dataset.id + '"]' : "")
    : null;
  if (modal && !renderedModal) restoreFocus = focusedSelector;

  if (!reviewMode) document.documentElement.lang = state.lang;
  const phone = $("phone");
  phone.lang = state.lang;
  phone.className =
    "phone " + state.font + (active ? " chat " + (entry(active).theme === "ice_blue" ? "icechat" : "") : "");
  phone.dataset.replyFont = state.replyFont;
  const messageFamily = Object.hasOwn(PREVIEW_FONTS, state.font) ? PREVIEW_FONTS[state.font] : "";
  const replyFamily = Object.hasOwn(PREVIEW_FONTS, state.replyFont) ? PREVIEW_FONTS[state.replyFont] : "";
  phone.style.setProperty("--message-family", messageFamily ? '"' + messageFamily + '", serif' : "");
  phone.style.setProperty("--reply-family", replyFamily ? '"' + replyFamily + '", sans-serif' : "");
  phone.style.setProperty("--reply-weight", replyFamily ? "400" : "");
  screen.innerHTML = active ? chat() : home();
  screen.inert = Boolean(modal);
  if (!active) {
    renderedRun = null;
    renderedCount = 0;
  }
  $("modal").innerHTML = sheet();
  if ($("language")) {
    $("language").value = state.lang;
    $("font").value = state.font;
    $("replyFont").value = state.replyFont;
  }
  const feed = $("screen").querySelector(".feed");
  if (feed) {
    const marker = feed.querySelector(".unread-line");
    if (returning && marker) {
      feed.scrollTop = marker.getBoundingClientRect().top - feed.getBoundingClientRect().top - feed.clientHeight * 0.16;
    } else feed.scrollTop = stick ? feed.scrollHeight : pos;
    const read = () => updateReadPosition(feed, run);
    feed.addEventListener("scroll", read, { passive: true });
    $("jumpMessage").onclick = () => { feed.scrollTop = feed.scrollHeight; read(); };
    read();
  }
  $("sceneLabel").textContent = tr("Önizleme sahneleri", "Preview scenes");
  const options = [
    ["play", tr("Benim telefonum", "My phone")],
    ...(BUNDLE.tableRead ? [["tableRead", tr("Masa 7 · İlk perdeyi oyna", "Table 7 · Play Act 1 (Turkish)")]] : []),
    ["ending", tr("Final ve reklam", "Ending and ad")],
    ["paidEnding", tr("Tam Erişim ile final", "All Access ending")],
    ["dual", tr("İki açık hat", "Two live lines")],
    ["lock", tr("iOS bildirimleri", "iOS notifications")],
  ];
  $("scenes").innerHTML = options
    .map(([id, title]) => '<option value="' + id + '">' + title + "</option>")
    .join("");
  $("scenes").value = scene;
  if (scene === "lock" && !active && !modal) {
    const cards = entries.map((s) => {
      const now = previewNow();
      const seen = visible(state.runs[s.id], now);
      const delay = seen.filter((e) => e.kind === "delay").at(-1);
      const last = seen.filter((e) => e.kind === "message").at(-1);
      if (!delay) return "";
      const spec = delay.spec;
      const { word } = statusLabel(s, seen);
      const notification = '<article class="card syscard" data-theme="' + esc(s.theme) +
        '"><button class="sysbtn" data-action="notice" data-id="' + esc(s.id) + '">';
      const pct = Math.max(8, Math.min(96, Math.round(((now - delay.at) / Math.max(1, delay.until - delay.at)) * 100)));
      const bars = spec.stages.map((_, i) => {
        const step = i + 1;
        if (step < spec.currentStage) return '<i class="filled"></i>';
        if (step === spec.currentStage) return '<i class="active" style="--pct:' + pct + '%"></i>';
        return "<i></i>";
      }).join("");
      const stages = spec.stages
        .map(
          (label, i) =>
            '<span class="' + (i < spec.currentStage ? "filled" : "") + '">' + esc(loc(label)) + "</span>",
        )
        .join("");
      const meta = esc(loc(s.senderName) + " · " + loc(s.metricLabel) + ": " + word + " · " + loc(spec.shortTitle));
      return (
        notification +
        '<div class="la-head"><div class="la-title-group"><span class="la-icon">' +
        sceneIconSvg(spec.icon) + '</span><span class="la-brand">' + esc(loc(s.title)) +
        '</span><span class="la-signal">' + esc(s.signalCode) +
        '</span></div><span class="la-timer" data-until="' + delay.until + '"></span></div>' +
        '<div class="la-body">' + esc(loc(spec.statusBody)) + "</div>" +
        '<div class="la-meta">' + meta + "</div>" +
        '<div class="la-bars">' + bars + "</div>" +
        '<span class="stages">' +
        stages +
        "</span></button></article>" +
        (last
          ? notification + "<b>" +
            esc(loc(s.senderName)) +
            "</b><span>" +
            esc(msg(last)) +
            "</span></button></article>"
          : "")
      );
    });
    $("screen").querySelector(".inbox").innerHTML = cards.join("");
  }
  const inboxScroll = screen.querySelector(".inbox-scroll");
  if (inboxScroll) inboxScroll.scrollTop = inboxOffset;
  renderIsland(previewNow());
  updateCounter();
  updateWallpaper();
  if (!reviewMode) {
    if (modal) {
      const dialog = $("modal");
      const target = modal === renderedModal && focusedSelector ? dialog.querySelector(focusedSelector) : null;
      (target ?? dialog.querySelector('[data-action="close"]'))?.focus({ preventScroll: true });
    } else if (renderedModal) {
      const target = restoreFocus ? screen.querySelector(restoreFocus) : null;
      (target ?? (active ? screen.querySelector(".navback") : null))?.focus({ preventScroll: true });
      restoreFocus = null;
    } else if (active !== renderedLine) {
      const target = active ? screen.querySelector(".navback") : screen.querySelector('.row[data-id="' + renderedLine + '"]');
      target?.focus({ preventScroll: true });
    } else if (focusedSelector && screen.contains(focused) === false && focused !== document.body) {
      const target = screen.querySelector(focusedSelector);
      if (target && action !== "answer") target.focus({ preventScroll: true });
    }
  }
  renderedModal = modal;
  renderedLine = active;
  lastStamp = stamp();
  syncAmbience(false);
}
function stamp() {
  const now = previewNow();
  return [
    active,
    Math.floor(now / 60000),
    ...Object.values(state.runs).map((r) => {
      const count = visible(r, now).length;
      return r.id === active ? count + ":" + isTyping(r, count, now) : count;
    }),
  ].join("/");
}
function updateCounter() {
  const now = previewNow();
  for (const counter of $("phone").querySelectorAll("[data-until]")) {
    const seconds = Math.max(0, Math.ceil((Number(counter.dataset.until) - now) / 1000));
    const hours = Math.floor(seconds / 3600);
    const minutes = Math.floor(seconds / 60) % 60;
    const remainder = String(seconds % 60).padStart(2, "0");
    const time = hours ? hours + ":" + String(minutes).padStart(2, "0") + ":" + remainder : minutes + ":" + remainder;
    if (counter.textContent !== time) counter.textContent = time;
  }
}
function grant(run, action, now) {
  if (action === "gate") clearGate(run, now);
  else if (reachedEnd(run, now)) state.runs[run.id] = newRun(run.id, now, run.endings, run.tableRead);
  save();
}
function collectEndings(now) {
  for (const run of Object.values(state.runs)) {
    const end = reachedEnd(run, now);
    if (end && !run.endings.includes(end.endingId)) {
      run.endings.push(end.endingId);
      save();
    }
  }
}
function setScene(value) {
  scene = value;
  state = value === "play" ? readSave() : { ...blank(), lang: state.lang, replyFont: state.replyFont };
  active = null;
  modal = null;
  ad = null;
  expanded = null;
  restoreNote = "";
  islandExpanded = false;
  if (value === "tableRead") {
    state.lang = "tr";
    state.paid = true;
    active = "masa_7";
    state.runs[active] = newRun(active, previewNow(), [], true);
  } else if (value !== "play") {
    const now = previewNow();
    state.paid = value !== "ending";
    for (const s of entries) {
      const finalScene = value === "ending" || value === "paidEnding";
      if (finalScene && !s.isFree) continue;
      const run = newRun(s.id, 0);
      state.runs[s.id] = run;
      for (let n = 0; n < 100; n++) {
        const tail = run.events.at(-1),
          delay = run.events.find((e) => e.kind === "delay");
        if (!finalScene && delay) {
          const shift = now - delay.at - 8000;
          for (const e of run.events) {
            e.at += shift;
            if (e.until != null) e.until += shift;
          }
          break;
        }
        if (tail.kind === "choice") answer(run, run.events.length - 1, 0, tail.at);
        else if (tail.kind === "gate") clearGate(run, tail.at);
        else break;
      }
    }
    if (value === "ending" || value === "paidEnding") active = entries[0].id;
  }
  collectEndings(previewNow());
  render();
}
$("scenes").addEventListener("change", (e) => setScene(e.target.value));
document.addEventListener("keydown", (event) => {
  if (!modal || reviewMode) return;
  if (event.key === "Escape") {
    event.preventDefault();
    $("modal").querySelector('[data-action="close"]').click();
  }
  if (event.key !== "Tab") return;
  const controls = Array.from($("modal").querySelectorAll("button:enabled, select:enabled"));
  const index = controls.indexOf(document.activeElement);
  if (event.shiftKey ? index <= 0 : index === -1 || index === controls.length - 1) {
    event.preventDefault();
    controls[event.shiftKey ? controls.length - 1 : 0]?.focus();
  }
});
document.addEventListener("change", (e) => {
  if (e.target.id === "language") state.lang = e.target.value;
  else if (e.target.id === "font") state.font = e.target.value;
  else if (e.target.id === "replyFont") state.replyFont = e.target.value;
  else return;
  save();
  render();
});
document.addEventListener("click", (event) => {
  const b = event.target.closest("[data-action]");
  if (!b || b.disabled) return;
  const action = b.dataset.action,
    id = b.dataset.id,
    run = state.runs[active],
    now = previewNow();
  switch (action) {
    case "expand":
      expanded = expanded === id ? null : id;
      sound(SWITCH);
      break;
    case "connect":
      openRun(id);
      sound(SWITCH);
      break;
    case "notice":
      active = id;
      sound(SWITCH);
      break;
    case "toggle-island":
      islandExpanded = !islandExpanded;
      sound(SWITCH);
      break;
    case "home":
      if (scene === "tableRead") {
        setScene("play");
        return;
      }
      active = null;
      expanded = null;
      sound(SWITCH);
      break;
    case "settings":
      restoreNote = "";
      modal = "settings";
      sound(SWITCH);
      break;
    case "paywall":
      restoreNote = "";
      modal = "purchase";
      sound(SWITCH);
      break;
    case "restore":
      restoreNote = state.paid
        ? tr("Tam Erişim zaten aktif.", "All-Access is already unlocked.")
        : tr("Önizlemede önceki satın alma bulunamadı.", "No prior purchase found in preview.");
      sound(SWITCH);
      break;
    case "buy":
      state.paid = true;
      restoreNote = "";
      modal = null;
      for (const r of Object.values(state.runs)) clearGate(r, now);
      if (expanded) openRun(expanded);
      sound(SOUNDS.posEnd || SWITCH, 0.36);
      break;
    case "close":
      modal = null;
      ad = null;
      restoreNote = "";
      sound(SWITCH);
      break;
    case "mute":
      state.muted = !state.muted;
      sound(SWITCH);
      break;
    case "ambience-mute":
      state.ambienceMuted = !state.ambienceMuted;
      sound(SWITCH);
      break;
    case "reset-line": {
      const targetId = id || active;
      if (targetId && state.runs[targetId]) {
        delete state.runs[targetId];
        if (active === targetId) active = null;
        expanded = null;
        modal = null;
      }
      sound(SWITCH);
      break;
    }
    case "answer":
      answer(run, Number(b.dataset.num), Number(b.dataset.opt), now);
      sound((entry(active)?.theme === "ice_blue" ? SOUNDS.iceOut : SOUNDS.warmOut) || SWITCH, 0.32);
      break;
    case "skip-wait":
      if (!skipWait(run, now)) return;
      sound(SOUNDS.skip || SWITCH, 0.34);
      break;
    case "replay":
    case "gate":
      if (!run || (action === "replay" && !reachedEnd(run, now))) return;
      if (state.paid) {
        grant(run, action, now);
        sound(action === "gate" ? (SOUNDS.posEnd || SWITCH) : SWITCH, 0.34);
      } else {
        ad = { id: active, session: run.session, action };
        modal = "ad";
        sound(SWITCH);
      }
      break;
    case "reward":
      if (ad && run?.session === ad.session && active === ad.id) {
        grant(run, ad.action, now);
        sound(SOUNDS.posEnd || SWITCH, 0.34);
      }
      ad = null;
      modal = null;
      break;
  }
  syncAmbience(true);
  save();
  render();
});
function refresh() {
  const now = previewNow();
  if (modal && !active) updateWallpaper(new Date(now));
  collectEndings(now);
  if (state.paid)
    for (const run of Object.values(state.runs)) {
      if (run.events.at(-1)?.kind === "gate" && run.events.at(-1).at <= now) {
        clearGate(run, now);
        save();
      }
    }
  if (stamp() !== lastStamp && !modal) {
    const seen = active ? visible(state.runs[active], now) : [];
    if (seen.length > renderedCount) playFeedbackForEvents(seen.slice(renderedCount));
    render();
  } else updateCounter();
}
initializeWallpaper();
if (!reviewMode) {
  setScene("play");
  setInterval(refresh, 500);
  document.addEventListener("visibilitychange", () => {
    syncAmbience(false);
    if (!document.hidden) {
      resumeReading = true;
      render();
    }
  });
}
