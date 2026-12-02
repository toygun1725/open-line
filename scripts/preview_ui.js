const $ = (id) => document.getElementById(id);
const catalog = BUNDLE.catalog;
const entries = catalog.stories;
const key = "openline.preview.v1";
const isChatNight = (now = previewNow()) => {
  const h = typeof previewHour === "number" ? previewHour : new Date(now).getHours();
  return h >= 19 || h < 7;
};
const TEXT_SIZE_MAP = { small: 14, normal: 16, large: 18, extraLarge: 20 };
const blank = () => ({ lang: "tr", paid: false, muted: false, mutedStories: [], interestedStories: [], font: "auto", replyFont: "plusJakarta", textSize: "normal", wallpaper: "open_line", unlockedWallpapers: [], discoveredCount: 1, allStoriesRevealed: false, lastActiveId: null, runs: {} });
const isWallpaperUnlocked = (id) => id === "open_line" || state.paid || (state.unlockedWallpapers || []).includes(id);
function syncDiscoveryOn(targetState, now) {
  let reachedDelays = 0;
  let completedAny = Boolean(targetState.allStoriesRevealed) || Boolean(targetState.paid);
  for (const s of entries) {
    const run = targetState.runs?.[s.id];
    if (!run || s.comingSoon) continue;
    const evs = visible(run, now);
    reachedDelays += evs.filter((e) => e.kind === "delay").length;
    if ((run.endings?.length ?? 0) > 0 || Boolean(reachedEnd(run, now))) {
      completedAny = true;
    }
  }
  const nextCount = completedAny
    ? entries.length
    : Math.max(1, Math.min(entries.length, Math.max(Number(targetState.discoveredCount) || 1, 1 + reachedDelays)));
  const changed = nextCount !== targetState.discoveredCount || completedAny !== Boolean(targetState.allStoriesRevealed);
  targetState.discoveredCount = nextCount;
  targetState.allStoriesRevealed = completedAny;
  return changed;
}
function readSave() {
  try {
    const parsed = { ...blank(), ...JSON.parse(localStorage.getItem(key)) };
    for (const [id, run] of Object.entries(parsed.runs || {})) {
      const currentVersion = BUNDLE.stories[id]?.manifest?.version;
      if (!run || (currentVersion && run.version !== currentVersion)) {
        delete parsed.runs[id];
      }
    }
    syncDiscoveryOn(parsed, Date.now());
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
  islandExpanded = false,
  inboxHidden = false,
  prevActiveId = null,
  hasRenderedOnce = false,
  skipNextTransition = false,
  swipedId = null,
  resetConfirmId = null,
  comingSoonStoryId = null,
  hasUnseenDiscoveryBadge = false,
  discoveryBannerStoryId = null,
  discoveryShowTimer = null,
  discoveryHideTimer = null;
function clearDiscoveryBanner() {
  clearTimeout(discoveryShowTimer);
  clearTimeout(discoveryHideTimer);
  discoveryShowTimer = null;
  discoveryHideTimer = null;
  discoveryBannerStoryId = null;
  const host = $("discoveryToast");
  if (host) host.innerHTML = "";
}
function renderDiscoveryBanner() {
  const host = $("discoveryToast");
  if (!host) return;
  if (!active || !discoveryBannerStoryId || reviewMode) {
    host.innerHTML = "";
    return;
  }
  const s = entry(discoveryBannerStoryId);
  if (!s) {
    host.innerHTML = "";
    return;
  }
  const comingSoon = Boolean(s.comingSoon);
  const name = comingSoon ? loc(s.title) : loc(s.senderName);
  const kicker = comingSoon ? tr("Yeni hat · Yakında", "New line · Coming soon") : tr("Yeni mesajın var", "New message");
  const text = comingSoon ? loc(s.synopsis) : loc(s.invitation);
  host.innerHTML =
    '<button type="button" class="discovery-banner' + (comingSoon ? " coming" : "") + '" data-theme="' + esc(s.theme) +
    '" data-action="open-discovery-banner" data-id="' + esc(s.id) + '">' +
    '<span class="discovery-banner-avatar" aria-hidden="true">' + esc(name[0]) + "</span>" +
    '<span class="discovery-banner-body"><span class="discovery-banner-head"><span class="discovery-banner-name">' +
    esc(name) + '</span><span class="discovery-banner-kicker">' + esc(kicker) +
    '</span><span class="discovery-banner-now">' + esc(tr("şimdi", "now")) +
    '</span></span><span class="discovery-banner-text">' + esc(text) + "</span></span></button>";
}
function scheduleDiscoveryBanner(storyId) {
  clearDiscoveryBanner();
  discoveryShowTimer = setTimeout(() => {
    if (!active || reviewMode) return;
    const s = entry(storyId);
    if (!s) return;
    discoveryBannerStoryId = storyId;
    renderDiscoveryBanner();
    playIncomingCue(s.theme, 0);
    discoveryHideTimer = setTimeout(() => {
      if (discoveryBannerStoryId === storyId) {
        discoveryBannerStoryId = null;
        renderDiscoveryBanner();
      }
    }, 5200);
  }, 1600);
}
const tr = (a, b) => (state.lang === "tr" ? a : b);
const loc = (o) => o?.[state.lang] || "";
const esc = (x) =>
  String(x).replace(
    /[&<>"']/g,
    (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c],
  );
const entry = (id) => entries.find((s) => s.id === id);
const hasReplied = (run) => Boolean(run?.events?.some((e) => e.kind === "choice" && e.chosen != null));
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
let warmRoseBurstCount = 0;
let lastWarmRoseAt = 0;
function playIncomingCue(theme, glitchLevel = 0) {
  if (active && (state.mutedStories || []).includes(active)) return;
  const isWarm = theme === "warm_rose" || theme === "gilded_burgundy";
  const pool = (!isWarm ? SOUNDS.iceIn : SOUNDS.warmIn) || [];
  let pick = CLICK;
  if (isWarm && pool.length >= 2) {
    const nowMs = Date.now();
    if (nowMs - lastWarmRoseAt > 6000) warmRoseBurstCount = 0;
    lastWarmRoseAt = nowMs;
    warmRoseBurstCount += 1;
    pick = warmRoseBurstCount <= 2 ? pool[0] : pool[1];
  } else {
    const filtered = pool.length > 1 ? pool.filter((s) => s !== lastSoundByTheme[theme]) : pool;
    pick = filtered[Math.floor(Math.random() * filtered.length)] || CLICK;
  }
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
function btn(action, label, cls = "action", extra = "") {
  return '<button class="' + cls + '" data-action="' + action + '" ' + extra + ">" + esc(label) + "</button>";
}
function openRun(id) {
  const s = entry(id);
  if (s?.comingSoon) {
    comingSoonStoryId = id;
    modal = "coming-soon";
    return;
  }
  if (!s.isFree && !state.paid) {
    modal = "purchase";
    return;
  }
  state.runs[id] ??= newRun(id, previewNow());
  state.lastActiveId = id;
  active = id;
  expanded = null;
  save();
}
function home() {
  const now = previewNow(),
    locale = tr("tr-TR", "en-GB");
  const brandHtml = typeof WORDMARK !== "undefined" && WORDMARK
    ? '<img class="wordmark-img" src="' + WORDMARK + '" alt="' + esc(loc(catalog.appTitle)) + '">'
    : '<span class="wordmark">' + esc(loc(catalog.appTitle)) + "</span>";
  if (!reviewMode && syncDiscoveryOn(state, now)) save();
  const discoveredLimit = (reviewMode || state.allStoriesRevealed)
    ? entries.length
    : Math.max(1, Math.min(entries.length, Number(state.discoveredCount) || 1));
  const visibleEntries = entries.slice(0, discoveredLimit).sort((a, b) => {
    const aPlaying = !a.comingSoon && Boolean(state.runs[a.id]);
    const bPlaying = !b.comingSoon && Boolean(state.runs[b.id]);
    if (aPlaying !== bPlaying) return aPlaying ? -1 : 1;
    if (aPlaying && bPlaying) {
      if (a.id === state.lastActiveId) return -1;
      if (b.id === state.lastActiveId) return 1;
    }
    return 0;
  });
  const usePeek = visibleEntries.length > 1 && !(reviewMode && expanded);
  let totalUnread = 0;
  let hasWaitingReply = false;
  for (const s of visibleEntries) {
    const locked = (!s.isFree && !state.paid) || Boolean(s.comingSoon);
    const run = state.runs[s.id];
    if (locked || !run) continue;
    const evs = visible(run, now);
    totalUnread += evs.reduce((sum, ev, idx) => (idx > (run.lastRead ?? -1) && ev.kind === "message" ? sum + 1 : sum), 0);
    const lastEv = evs.at(-1);
    if (!reachedEnd(run, now) && lastEv?.kind === "choice" && lastEv.chosen == null) hasWaitingReply = true;
  }
  const hiddenPillLabel = totalUnread > 0
    ? tr(totalUnread + " yeni bildirim var", totalUnread === 1 ? "1 new notification" : totalUnread + " new notifications")
    : hasWaitingReply
      ? tr("Yeni bildirimler var", "New notifications")
      : tr("Bildirimleri göster", "Show notifications");
  const hasAlert = totalUnread > 0 || hasWaitingReply;
  const inboxBody = inboxHidden
    ? '<div class="inbox-hidden-wrap"><button class="inbox-pill" data-action="show-inbox" aria-label="' +
      esc(hiddenPillLabel) + '">' +
      (hasAlert ? '<i class="inbox-pill-dot" aria-hidden="true"></i>' : "") +
      '<span>' + esc(hiddenPillLabel) + '</span><span aria-hidden="true">⌃</span></button></div>'
    : '<div class="inbox-scroll' + (usePeek ? " peek-scroll" : "") + '"><section class="inbox' + (usePeek ? " peek-mode" : "") + '">' +
      visibleEntries
      .map((s) => {
        const run = state.runs[s.id],
          comingSoon = Boolean(s.comingSoon),
          events = comingSoon ? [] : visible(run, now),
          last = events.filter((e) => e.kind === "message").at(-1),
          locked = !s.isFree && !state.paid && !comingSoon;
        const direct = Boolean(run) && !locked && !comingSoon;
        const isExpanded = !direct && expanded === s.id;
        const action = locked
          ? tr("Tam Erişimi aç", "Unlock All Access")
          : tr("Hatta bağlan", "Connect");
        const time = last ? new Date(last.at).toLocaleTimeString(locale, {
          hour: "2-digit", minute: "2-digit", hourCycle: "h23",
        }) : "";
        const name = comingSoon ? loc(s.title) : loc(s.senderName);
        const unread = run && !locked && !comingSoon
          ? events.reduce((sum, ev, idx) => (idx > (run.lastRead ?? -1) && ev.kind === "message" ? sum + 1 : sum), 0)
          : 0;
        const endingsCount = comingSoon ? 0 : (run?.endings?.length ?? 0);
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
        const isInterested = (state.interestedStories || []).includes(s.id);
        if (comingSoon) {
          tailState = isInterested
            ? '<span class="live-pill following-pill">🔔 ' + esc(tr("Takipte", "Following")) + "</span>"
            : '<span class="live-pill coming-pill">' + esc(tr("Yakında", "Soon")) + "</span>";
        } else if (!locked && run) {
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
        const bellSlashSvg = '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M8.7 3A6 6 0 0 1 18 8a21.3 21.3 0 0 0 .6 5"/><path d="M17 17H3s3-2 3-9a4.67 4.67 0 0 1 .3-1.7"/><path d="M10.3 21a1.94 1.94 0 0 0 3.4 0"/><line x1="2" y1="2" x2="22" y2="22"/></svg>';
        const bellSvg = '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>';
        const resetSvg = '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/></svg>';
        const isMuted = (state.mutedStories || []).includes(s.id);
        const knowsSender = !comingSoon && hasReplied(run);
        const cardTitle = knowsSender ? loc(s.senderName) : loc(s.title);
        const avatarChar = cardTitle[0];
        const cardSub = comingSoon ? loc(s.subtitle) : (knowsSender ? loc(s.title) : "");
        const subRowHtml = (cardSub || endingsBadge)
          ? '<span class="sub-row">' + (cardSub ? '<span class="storytitle">' + esc(cardSub) + "</span>" : "") + endingsBadge + "</span>"
          : "";
        const stackLayers = (!locked && !comingSoon && !isExpanded) ? Math.min(2, Math.max(0, unread - 1)) : 0;
        const cardHtml =
          '<div class="card-stack layers-' + stackLayers + '">' +
          (stackLayers >= 2 ? '<div class="card-stack-lip l2" aria-hidden="true"></div>' : "") +
          (stackLayers >= 1 ? '<div class="card-stack-lip l1" aria-hidden="true"></div>' : "") +
          '<article class="card' + (comingSoon ? " coming-soon-card" : "") + '" data-theme="' + esc(s.theme) +
          '"><button class="row" data-action="' + (direct ? "connect" : "expand") +
          '" data-id="' + s.id + '"' +
          (direct ? "" : ' aria-expanded="' + isExpanded + '"') +
          '><span class="avatar" aria-hidden="true">' +
          esc(avatarChar) +
          '</span><span class="msg"><span class="by-row"><span class="by">' +
          esc(cardTitle) +
          "</span></span>" + subRowHtml + '<span class="snippet">' +
          esc(comingSoon ? loc(s.synopsis) : (last ? msg(last) : loc(s.invitation))) +
          '</span></span><span class="row-tail">' +
          tailState +
          '<span class="row-tail-icons">' +
          (!locked && !comingSoon && isMuted ? '<span class="mute-icon" role="img" aria-label="' + esc(tr("Sessizde", "Muted")) + '">' + bellSlashSvg + "</span>" : "") +
          (locked ? '<span class="line-lock" role="img" aria-label="' + tr("Kilitli", "Locked") + '"></span>' :
            '<span class="row-chevron" aria-hidden="true">' + (isExpanded ? "⌄" : "›") + '</span>') +
          "</span></span></button>" +
          (isExpanded
            ? '<div class="detail">' +
              (comingSoon ? "" : "<p>" + esc(loc(s.synopsis)) + "</p>") +
              endingsBadge +
              (locked ? '<p class="notice">' + esc(loc(catalog.iapPriceDisplay)) + "</p>" : "") +
              btn("connect", action, "action", 'data-id="' + s.id + '"') +
              "</div>"
            : "") +
          "</article></div>";
        if (!direct) return cardHtml;
        return (
          '<div class="card-swipe-wrap' + (swipedId === s.id ? " swiped" : "") + '" data-swipe-id="' + s.id + '">' +
          '<div class="swipe-actions">' +
          '<button type="button" class="swipe-btn mute" data-action="toggle-mute" data-id="' + s.id + '">' +
          (isMuted ? bellSvg : bellSlashSvg) +
          "<span>" + esc(tr(isMuted ? "Sesi Aç" : "Sessize Al", isMuted ? "Unmute" : "Mute")) + "</span></button>" +
          '<button type="button" class="swipe-btn reset" data-action="reset-swipe" data-id="' + s.id + '">' +
          resetSvg +
          "<span>" + esc(tr("Sıfırla", "Reset")) + "</span></button>" +
          "</div>" +
          cardHtml +
          "</div>"
        );
      })
      .join("") +
    "</section></div>";
  const wpIconSvg = '<svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="3" y="5" width="15" height="13" rx="2.5"/><path d="M8 21h11a2 2 0 0 0 2-2V9"/><circle cx="8" cy="10" r="1.4"/><path d="m4 16 4.2-3.8a1.2 1.2 0 0 1 1.7 0L14 16"/></svg>';
  return (
    '<header class="top">' +
    brandHtml +
    '<div class="top-actions">' +
    '<button type="button" class="wp-btn" data-action="wallpapers" aria-label="' + esc(tr("Duvar Kâğıtları", "Wallpapers")) + '">' + wpIconSvg + "</button>" +
    btn("settings", "⚙", "gear", 'aria-label="' + tr("Ayarlar", "Settings") + '"') +
    '</div></header><div class="clockarea"><div class="date">' +
    esc(new Date(now).toLocaleDateString(locale, { weekday: "long", day: "numeric", month: "long" })) +
    '</div><div class="clock" id="menuClock">' +
    '</div></div>' +
    inboxBody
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
let lastIntegrityByStory = {};
function moodGaugeMarkup(story, value, pulseCls = "") {
  const isWarm = story.theme === "warm_rose" || story.theme === "gilded_burgundy";
  const status = value >= 80 ? tr("Çok İyi", "Great")
    : value >= 55 ? tr("İyi", "Good")
    : value >= 35 ? tr("Gergin", "Tense") : tr("Kritik", "Critical");
  const moodColor = value >= 80 ? (!isWarm ? "#7dd3fc" : "#86efac")
    : value >= 55 ? (!isWarm ? "#9bcbe7" : "#f0b4bb")
    : value >= 35 ? "#fbbf24" : "#f87171";
  const pct = Math.max(8, Math.min(100, value));
  const r = 13, circ = 2 * Math.PI * r, dash = ((pct / 100) * circ).toFixed(1);
  const metricIcon = story.theme === "warm_rose"
    ? '<svg width="12" height="12" viewBox="0 0 24 24" fill="currentColor"><path d="M12 21.35l-1.45-1.32C5.4 15.36 2 12.28 2 8.5 2 5.42 4.42 3 7.5 3c1.74 0 3.41.81 4.5 2.09C13.09 3.81 14.76 3 16.5 3 19.58 3 22 5.42 22 8.5c0 3.78-3.4 6.86-8.55 11.54L12 21.35z"/></svg>'
    : story.theme === "gilded_burgundy"
      ? '<svg width="12" height="12" viewBox="0 0 24 24" fill="currentColor"><path d="M12 2c.7 4.2 3.3 6.8 7.5 7.5-4.2.7-6.8 3.3-7.5 7.5-.7-4.2-3.3-6.8-7.5-7.5C8.7 8.8 11.3 6.2 12 2z"/></svg>'
      : '<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><path d="M14 14.76V3.5a2.5 2.5 0 0 0-5 0v11.26a4.5 4.5 0 1 0 5 0z"/></svg>';
  return (
    '<div class="chatgauge' + (value < 35 ? " urgent" : "") + pulseCls + '" style="--mood:' + moodColor + '" aria-label="' +
    esc(loc(story.metricLabel) + ", " + status) + '">' +
    '<span class="gauge-ring" aria-hidden="true">' +
    '<svg width="28" height="28" viewBox="0 0 34 34"><circle cx="17" cy="17" r="' + r + '" fill="none" stroke="rgba(255,255,255,0.16)" stroke-width="3.1"/>' +
    '<circle cx="17" cy="17" r="' + r + '" fill="none" stroke="' + moodColor + '" stroke-width="3.1" stroke-linecap="round" stroke-dasharray="' + dash + ' ' + circ.toFixed(1) + '"/></svg>' +
    '<span class="gauge-ico">' + metricIcon + "</span></span>" +
    '<span class="gauge-word">' + esc(status) + "</span></div>"
  );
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
  const prevVal = lastIntegrityByStory[story.id];
  const pulseCls = !reviewMode && typeof prevVal === "number" && Math.abs(value - prevVal) >= 2
    ? (value > prevVal ? " pulse-up" : " pulse-down")
    : "";
  lastIntegrityByStory[story.id] = value;
  const gaugeHtml = moodGaugeMarkup(story, value, pulseCls);
  const stageLabel = tr("Aşama " + stage + " / " + total + ", " + stageName, "Stage " + stage + " of " + total + ", " + stageName);
  const stagesGrid = story.stageLabels.map((lbl, index) => {
    const step = index + 1;
    const filled = step <= stage;
    const current = step === stage;
    return '<div class="stage-col' + (filled ? " filled" : "") + (current ? " current" : "") + '">' +
      '<i class="stage-seg"></i><span>' + esc(loc(lbl)) + "</span></div>";
  }).join("");
  const knowsSender = hasReplied(state.runs[story.id]);
  const senderText = loc(story.senderName);
  const titleText = loc(story.title);
  const headerPrimary = knowsSender ? senderText : titleText;
  const headerSecondary = knowsSender ? titleText : "";
  const subRowHtml = (headerSecondary || activeDelay)
    ? '<span class="chattitle-subrow">' +
      (headerSecondary ? '<span class="chattitle-sub">' + esc(headerSecondary) + "</span>" : "") +
      (activeDelay ? '<span class="chattimer"><span class="timer-icon" aria-hidden="true"></span><span data-until="' +
        activeDelay.until + '"></span></span>' : "") +
      "</span>"
    : "";
  return (
    '<header class="chathead"><div class="chatnav">' +
    '<button class="navback" data-action="home" aria-label="' +
    esc(hasUnseenDiscoveryBadge ? tr("Ana menü, yeni hat bildirimi var", "Main menu, new line available") : tr("Ana menü", "Main menu")) +
    '">‹' + (hasUnseenDiscoveryBadge ? '<i class="navback-dot" aria-hidden="true"></i>' : "") + "</button>" +
    '<button type="button" class="chattitle-btn" data-theme="' + esc(story.theme) + '" data-action="line-info" aria-label="' +
    esc(headerPrimary + (headerSecondary ? ", " + headerSecondary : "") + ", " + tr("Hat kartı", "Line info")) + '">' +
    '<span class="chat-avatar" aria-hidden="true">' + esc(headerPrimary[0]) + "</span>" +
    '<span class="chattitle-text"><span class="chattitle-row"><h1>' + esc(headerPrimary) + '</h1><span class="chattitle-chevron" aria-hidden="true">›</span></span>' +
    subRowHtml + "</span></button>" +
    gaugeHtml +
    '</div><div class="chatstages' + (value < 35 ? ' critical' : '') + '" role="img" aria-label="' +
    esc(stageLabel) + '">' + stagesGrid + "</div></header>"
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
        const senderLabelText = hasReplied(run) ? loc(s.senderName) : tr("Bilinmeyen Numara", "Unknown Number");
        return (i === unreadIndex ? '<div class="unread-line">' + tr("Yeni mesajlar", "New messages") + "</div>" : "") +
          (!prevIsMsg ? '<div class="sender-label">' + esc(senderLabelText) + "</div>" : "") +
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
                : (e.adReduced
                    ? '<div class="wait-reduced">' + esc(tr("✓ Bu beklemede 15 dk kısaltıldı", "✓ 15 min skipped for this wait")) + "</div>"
                    : btn("reduce-wait", tr("Reklam izle · 15 dk kısalt", "Watch ad · Skip 15 min"), "wait-skip")) +
                  btn("paywall", tr("Tam Erişim ile beklemeyi geç", "Skip wait with All-Access"), "wait-upsell")) +
              "</div>"
          : "";
      if (e.kind === "choice") {
        if (e.chosen != null && e.options[e.chosen]) {
          const sentTime = new Date(e.at).toLocaleTimeString(locale, { hour: "2-digit", minute: "2-digit", hourCycle: "h23" });
          return (
            '<div class="choices answered"><div class="sent-bubble"><span>' +
            esc(loc(e.options[e.chosen].label)) +
            '</span><span class="sent-meta"><span>' + esc(sentTime) + '</span><span class="sent-ticks" aria-hidden="true">✓✓</span></span></div></div>'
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
        const bridgeHtml = !state.paid
          ? '<button class="ending-upsell" data-action="paywall"><span class="ending-upsell-copy"><b>' +
            esc(tr("TAM ERİŞİM · TÜM HATLAR", "ALL-ACCESS · ALL LINES")) + "</b><span>" +
            esc(tr("Beklemesiz Tekrar ve Gelecek Tüm Hikâyeler", "Instant Replays & All Upcoming Stories")) +
            '</span></span><span class="ending-upsell-price">$4.99</span></button>'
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
          bridgeHtml +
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
      .filter(([id]) => id !== "plusJakarta" && id !== "plexSerif")
      .map(([id, name]) => '<option value="' + esc(id) + '">' + esc(name) + '</option>').join("");
    inner =
      "<h2>" +
      tr("Ayarlar", "Settings") +
      '</h2><div class="setting-list"><label>' +
      tr("Dil", "Language") +
      '<select id="language"' + (scene === "tableRead" ? " disabled" : "") +
      '><option value="tr">Türkçe</option><option value="en">English</option></select></label><label>' +
      tr("Mesaj yazısı", "Message font") +
      '<select id="font"><option value="auto">' + tr("Hikâyeye Özel (Varsayılan)", "Story Default (Auto)") +
      '</option><option value="serif">Serif</option><option value="mono">' +
      tr("Daktilo", "Typewriter") +
      '</option><option value="sans">' +
      tr("Geometrik", "Geometric") +
      "</option>" + extraFonts + '</select></label><p class="reply-sample message-sample">' +
      tr("Merhaba, mesajım ulaştı mı?", "Hello, did my message reach you?") + "</p>" +
      '<label>' + tr("Cevap yazısı", "Reply font") +
      '<select id="replyFont"><option value="plusJakarta">Plus Jakarta Sans</option><option value="serif">Serif</option><option value="sans">' +
      tr("Sade", "Sans serif") + '</option><option value="mono">' +
      tr("Eş aralıklı", "Monospaced") + '</option>' + extraFonts + '</select></label><p class="reply-sample">' +
      tr("Biraz bekle, buradayım.", "Give it a moment. I'm here.") + '</p>' +
      '<label>' + tr("Yazı tipi boyutu", "Font size") +
      '<select id="textSize"><option value="small">' + tr("Küçük (14 pt)", "Small (14 pt)") +
      '</option><option value="normal">Normal (16 pt)</option><option value="large">' + tr("Büyük (18 pt)", "Large (18 pt)") +
      '</option><option value="extraLarge">' + tr("Çok Büyük (20 pt)", "Extra Large (20 pt)") + "</option></select></label>" +
      '<button class="sound-toggle" data-action="mute" role="switch" aria-checked="' + !state.muted + '">' +
      tr("Ses efektleri", "Sound effects") + '<i aria-hidden="true"></i></button></div>';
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
        btn("paywall", tr("Tam Erişimi Aç · $4.99", "Unlock All-Access · $4.99"), "access-link") +
        btn("restore", tr("Satın Alımı Geri Yükle", "Restore Purchases"), "alt") +
        (restoreNote ? '<p class="notice">' + esc(restoreNote) + "</p>" : "") +
        "</div>";
    }
    inner += '<div class="setting-version"><span>' + esc(tr("Sürüm", "Version")) + "</span><span>0.1</span></div>";
  } else if (modal === "purchase") {
    const paidStories = entries.filter((s) => !s.isFree);
    const showcase = paidStories.map((s) =>
      '<div class="story-showcase" data-theme="' + esc(s.theme) + '"><div class="story-showcase-meta"><span>' +
      esc(loc(s.badge)) +
      '</span><span aria-hidden="true">' + (s.comingSoon ? "✦" : "🔓") + "</span></div><h3>" + esc(loc(s.title)) + "</h3><p>" + esc(loc(s.synopsis)) + "</p></div>"
    ).join("");
    inner =
      '<div class="paywall-scroll">' +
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
      '<div class="showcase-rail-head"><span>' + esc(tr("HİKÂYELER · " + paidStories.length + " YENİ HAT", "STORIES · " + paidStories.length + " LINES")) + "</span><em>" + esc(tr("Kaydır →", "Swipe →")) + "</em></div>" +
      '<div class="story-showcase-rail">' + showcase + "</div>" +
      '<div class="paywall-benefits"><div class="paywall-benefit"><strong>' +
      esc(tr("Beklemeleri İstediğin An Geç", "Skip Story Waits Anytime")) + "</strong><span>" +
      esc(tr("Saatler süren beklemeleri tek dokunuşla bir sonraki mesaja sar.", "Jump past multi-hour waits straight to the next message.")) +
      '</span></div><div class="paywall-benefit"><strong>' +
      esc(tr("Masa 7 — Reklamsız Tam Akış", "Table 7 — Zero Act-Break Ads")) + "</strong><span>" +
      esc(tr("Perde araları ve final tekrarları reklamsız.", "All act breaks and replays are ad-free.")) +
      '</span></div><div class="paywall-benefit"><strong>' +
      esc(tr("Gelecekteki Tüm Hikâyeler Dahil", "All Future Story Releases Included")) + "</strong><span>" +
      esc(tr("Abonelik yok; tek ödeme ile tüm güncellemeler senin.", "No recurring subscription; one-time unlock.")) +
      "</span></div></div></div>" +
      '<div class="paywall-footer">' +
      (restoreNote ? '<p class="notice">' + esc(restoreNote) + "</p>" : "") +
      btn("buy", tr("Satın almayı canlandır · $4.99", "Simulate purchase · $4.99")) +
      btn("restore", tr("Satın Alımı Geri Yükle", "Restore Purchases"), "alt") +
      btn("close", tr("Kapat", "Close"), "alt") +
      "</div>";
  } else if (modal === "line-info" && active) {
    const s = entry(active);
    const run = state.runs[active];
    const now = previewNow();
    const evs = visible(run, now);
    const isMuted = (state.mutedStories || []).includes(active);
    const { val } = statusLabel(s, evs);
    const lastDelay = evs.findLast((ev) => ev.kind === "delay");
    const stage = lastDelay?.spec?.currentStage ?? 1;
    const knowsSender = hasReplied(run);
    const titleText = loc(s.title);
    const senderText = loc(s.senderName);
    const infoPrimary = knowsSender ? senderText : titleText;
    const stageName = loc(s.stageLabels[Math.max(0, Math.min(s.stageLabels.length - 1, stage - 1))]);
    const subtitleLine = knowsSender
      ? (stageName && stageName !== titleText ? titleText + " · " + stageName : titleText)
      : (stageName && stageName !== titleText ? stageName : "");
    const endingKeys = Object.keys(s.endings || {});
    const unlocked = run?.endings || [];
    const endingsHtml = endingKeys.map((eid) => {
      const hit = unlocked.includes(eid);
      return '<div class="ending-slot' + (hit ? " unlocked" : "") + '"><span class="slot-icon ' + (hit ? "unlocked" : "locked") + '" aria-hidden="true">' + (hit ? "✓" : "") + "</span><span>" +
        esc(hit ? loc(s.endings[eid].badge) : tr("Kilitli Son", "Locked Ending")) + "</span></div>";
    }).join("");
    inner =
      "<h2>" + esc(tr("Hat Kartı", "Line Info")) + "</h2>" +
      '<div class="line-info-head" data-theme="' + esc(s.theme) + '"><span class="avatar" aria-hidden="true">' + esc(infoPrimary[0]) +
      '</span><div class="line-info-meta"><h3>' + esc(infoPrimary) + "</h3>" + (subtitleLine ? "<span>" + esc(subtitleLine) + "</span>" : "") +
      "</div>" + moodGaugeMarkup(s, val) + "</div>" +
      '<div class="line-info-box" data-theme="' + esc(s.theme) + '"><h4>' + esc(tr("KONU", "STORY")) +
      '</h4><p style="margin:0;font-size:.82rem;line-height:1.45;color:rgba(255,255,255,0.88);">' + esc(loc(s.synopsis)) + "</p></div>" +
      '<div class="line-info-box" data-theme="' + esc(s.theme) + '"><h4>' + esc(tr("SONLAR · " + unlocked.length + "/" + endingKeys.length, "ENDINGS · " + unlocked.length + "/" + endingKeys.length)) + "</h4>" + endingsHtml + "</div>" +
      '<div class="line-info-actions">' +
      btn("toggle-mute", tr(isMuted ? "Sesi Aç" : "Sessize Al", isMuted ? "Unmute" : "Mute"), "alt", 'data-id="' + esc(active) + '"') +
      btn("reset-swipe", tr("Sıfırla", "Reset"), "action danger", 'data-id="' + esc(active) + '"') +
      "</div>";
  } else if (modal === "wallpapers") {
    const wpNow = new Date(previewNow());
    const hour = (typeof previewHour === "number" ? previewHour : null) ?? wpNow.getHours();
    const curWp = state.wallpaper || "open_line";
    const cards = [
      {
        id: "open_line",
        title: "Open Line",
        sub: tr("Sabit görünüm", "Static look"),
        src: typeof DOOR_WALLPAPER !== "undefined" && DOOR_WALLPAPER ? DOOR_WALLPAPER : WALLPAPERS[22],
      },
      {
        id: "adalar",
        title: "Adalar",
        sub: tr("24 saat canlı döngü", "24-hour live cycle"),
        src: WALLPAPERS[hour] || WALLPAPERS[0],
      },
    ];
    const gridHtml = cards.map((item) => {
      const unlocked = isWallpaperUnlocked(item.id);
      const needsAd = !unlocked;
      const isActive = curWp === item.id && unlocked;
      return '<button type="button" class="wp-card' + (isActive ? " active" : "") + (needsAd ? " needs-ad" : "") + '" data-action="select-wallpaper" data-id="' + item.id + '"' +
        ' aria-pressed="' + isActive + '" aria-label="' + esc(item.title + ", " + item.sub) + '">' +
        '<img src="' + item.src + '" alt="">' +
        '<div class="wp-card-top"><span class="wp-tag">' + esc(needsAd ? tr("▶ Reklamla Aç", "▶ Watch Ad") : tr("Ücretsiz", "Free")) + '</span>' +
        '<span class="wp-check" aria-hidden="true">' + (isActive ? "✓" : needsAd ? "▶" : "") + '</span></div>' +
        '<div class="wp-card-meta"><strong>' + esc(item.title) + '</strong><span>' + esc(item.sub) + '</span></div></button>';
    }).join("");
    const futureHtml = state.paid
      ? '<div class="wp-future"><div class="wp-future-copy"><strong>' +
        esc(tr("✓ Gelecekteki tüm duvar kâğıtları Tam Erişim ile açık", "✓ All future wallpapers unlocked with All-Access")) +
        '</strong></div></div>'
      : '<button type="button" class="wp-future" data-action="paywall">' +
        '<div class="wp-future-copy"><strong>' + esc(tr("✦ Yeni Duvar Kâğıtları Tam Erişim’de", "✦ Upcoming Wallpapers in All-Access")) + '</strong>' +
        '<span>' + esc(tr("Gelecekte eklenecek özel duvar kâğıtları ücretli sürümde açılır · ", "Future exclusive wallpapers unlock with the full version · ") + loc(catalog.iapPriceDisplay)) +
        '</span></div><span aria-hidden="true">›</span></button>';
    inner =
      "<h2>" + esc(tr("Duvar Kâğıtları", "Wallpapers")) + "</h2>" +
      '<div class="wp-grid">' + gridHtml + "</div>" +
      futureHtml;
  } else if (modal === "coming-soon") {
    const cs = entry(comingSoonStoryId);
    const following = cs && (state.interestedStories || []).includes(cs.id);
    inner =
      "<h2>" +
      esc((cs ? loc(cs.title) + " · " : "") + tr("Yakında", "Coming Soon")) +
      "</h2><p>" +
      esc(following
        ? tr("Bu hat takip listende. Yeni güncellemeyle açıldığında haber vereceğiz.", "This line is on your watchlist. We'll let you know as soon as it launches.")
        : tr("Bu hikâye henüz tamamlanmadı. Hazır olduğunda haber almak ister misin?", "This story isn't finished yet. Want a reminder when it launches?")) +
      "</p>" +
      (cs
        ? btn(
            "toggle-interest",
            following ? tr("Hatırlatmayı kapat", "Remove reminder") : tr("🔔 Çıkınca haber ver", "🔔 Notify me"),
            following ? "alt" : "action",
            'data-id="' + esc(cs.id) + '"',
          )
        : "");
  } else if (modal === "reset-confirm") {
    inner =
      "<h2>" +
      esc(tr("Hikâyeyi sıfırla?", "Reset story?")) +
      "</h2><p>" +
      esc(tr("Bu sohbetteki ilerlemen silinecek ve hikâye baştan başlayacak.", "Your progress in this chat will be cleared and the story will start over.")) +
      "</p>" +
      btn("confirm-reset", tr("Sıfırla", "Reset"), "action danger", 'data-id="' + esc(resetConfirmId || "") + '"');
  } else {
    inner =
      "<h2>" +
      tr("Örnek ödüllü reklam", "Sample rewarded ad") +
      "</h2><p>" +
      (ad?.action === "wallpaper"
        ? esc(tr(
          "Adalar duvar kâğıdını kalıcı olarak açmak için örnek ödüllü reklamı tamamla.",
          "Complete the sample rewarded ad to unlock the Adalar wallpaper.",
        ))
        : tr(
          "Bu önizlemede reklamın tamamlanmasını veya erken kapatılmasını deneyebilirsin.",
          "Try completing the simulated ad or closing it early.",
        )) +
      "</p>" +
      btn("reward", tr("Reklamı tamamla", "Complete ad"));
  }
  return (
    '<div class="overlay"><section class="sheet' +
    (modal === "settings" ? " preferences" : modal === "line-info" ? " preferences line-info-sheet" : modal === "wallpapers" ? " preferences wallpapers-sheet" : modal === "purchase" ? " paywall-sheet" : "") +
    '" role="dialog" aria-modal="true" aria-label="' + (modal === "settings" ? tr("Ayarlar", "Settings") :
      modal === "line-info" ? tr("Hat Kartı", "Line Info") :
      modal === "wallpapers" ? tr("Duvar Kâğıtları", "Wallpapers") :
      modal === "purchase" ? tr("Tam Erişim", "All Access") :
      modal === "coming-soon" ? tr("Yakında", "Coming Soon") :
      modal === "reset-confirm" ? tr("Hikâyeyi sıfırla?", "Reset story?") :
      tr("Örnek ödüllü reklam", "Sample rewarded ad")) + '">' +
    inner +
    (modal === "purchase" ? "" : btn("close", tr("Kapat", "Close"), "alt")) +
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
  const subtitle = esc(loc(story.senderName));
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
  const reducedMotion = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const doSlideTransition = hasRenderedOnce && !reviewMode && !reducedMotion && !skipNextTransition &&
    Boolean(prevActiveId) !== Boolean(active) && screen.children.length > 0;
  skipNextTransition = false;
  for (const oldGhost of phone.querySelectorAll(".screen-ghost")) oldGhost.remove();
  screen.classList.remove("chat-enter", "home-enter");
  phone.classList.remove("duo-unlocking");
  phone.style.removeProperty("--chat-bg-alpha");
  screen.style.transform = "";
  screen.style.filter = "";
  screen.style.opacity = "";
  const wpEl = $("wallpaper");
  if (wpEl) { wpEl.style.filter = ""; wpEl.style.transform = ""; }
  let outgoingGhost = null;
  if (doSlideTransition) {
    outgoingGhost = screen.cloneNode(true);
    outgoingGhost.removeAttribute("id");
    outgoingGhost.querySelectorAll("[id]").forEach((n) => n.removeAttribute("id"));
    outgoingGhost.setAttribute("aria-hidden", "true");
    if (!prevActiveId && active) {
      const wpClone = $("wallpaper")?.cloneNode(true);
      if (wpClone) {
        wpClone.removeAttribute("id");
        outgoingGhost.prepend(wpClone);
      }
      outgoingGhost.className = "screen screen-ghost push-under";
    } else {
      outgoingGhost.className = "screen screen-ghost chat-exit" +
        (entry(prevActiveId)?.theme === "ice_blue" ? " icechat-ghost" : " warmchat-ghost") +
        (isChatNight() ? " nightchat-ghost" : "");
    }
    phone.insertBefore(outgoingGhost, $("modal"));
    if (pos > 0) {
      const gf = outgoingGhost.querySelector(".feed");
      if (gf) gf.scrollTop = pos;
    }
  }
  const chatNight = Boolean(active) && isChatNight();
  const effectiveMsgFont = state.font === "auto"
    ? (active && entry(active)?.theme === "ice_blue" ? "plexMono" : "plexSerif")
    : state.font;
  phone.lang = state.lang;
  phone.className =
    "phone " + effectiveMsgFont + (active ? " chat" + (entry(active).theme === "ice_blue" ? " icechat" : "") + (chatNight ? " nightchat" : "") : "");
  phone.dataset.replyFont = state.replyFont;
  const messageFamily = Object.hasOwn(PREVIEW_FONTS, effectiveMsgFont) ? PREVIEW_FONTS[effectiveMsgFont] : "";
  const replyFamily = Object.hasOwn(PREVIEW_FONTS, state.replyFont) ? PREVIEW_FONTS[state.replyFont] : "";
  phone.style.setProperty("--chat-text-size", (TEXT_SIZE_MAP[state.textSize] || 16) + "px");
  phone.style.setProperty("--message-family", messageFamily ? '"' + messageFamily + '", ' + (effectiveMsgFont === "plexMono" ? "monospace" : "serif") : "");
  phone.style.setProperty("--reply-family", replyFamily ? '"' + replyFamily + '", sans-serif' : "");
  phone.style.setProperty("--reply-weight", state.replyFont === "plusJakarta" ? "600" : (replyFamily ? "400" : ""));
  screen.innerHTML = active ? chat() : home();
  if (outgoingGhost) {
    screen.classList.add(active ? "chat-enter" : "home-enter");
    phone.classList.toggle("duo-unlocking", Boolean(!active));
    const ghostRef = outgoingGhost;
    setTimeout(() => {
      ghostRef.remove();
      screen.classList.remove("chat-enter", "home-enter");
      phone.classList.remove("duo-unlocking");
    }, 410);
  }
  prevActiveId = active;
  hasRenderedOnce = true;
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
    $("textSize").value = state.textSize || "normal";
  }
  const feed = $("screen").querySelector(".feed");
  if (feed) {
    const marker = feed.querySelector(".unread-line");
    if (returning && marker) {
      feed.scrollTop = Math.max(0, marker.getBoundingClientRect().top - feed.getBoundingClientRect().top - (112 + feed.clientHeight * 0.08));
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
      const meta = esc(loc(s.senderName) + " · " + loc(s.metricLabel) + ": " + word);
      return (
        notification +
        '<div class="la-head"><div class="la-title-group"><span class="la-icon">' +
        sceneIconSvg(spec.icon) + '</span><div class="la-titles"><span class="la-brand">' + esc(loc(s.title)) +
        '</span><span class="la-meta">' + meta + '</span></div></div><div class="la-timer-col"><span class="la-short">' +
        esc(loc(spec.shortTitle)) + '</span><span class="la-timer" data-until="' + delay.until + '"></span></div></div>' +
        '<div class="la-body">' + esc(loc(spec.statusBody)) + "</div>" +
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
  renderDiscoveryBanner();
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
}
function stamp() {
  const now = previewNow();
  return [
    active,
    state.discoveredCount,
    state.allStoriesRevealed ? 1 : 0,
    hasUnseenDiscoveryBadge ? 1 : 0,
    Math.floor(now / 60000),
    ...Object.values(state.runs).map((r) => {
      const count = visible(r, now).length;
      return r.id === active ? count + ":" + isTyping(r, count, now) : count;
    }),
  ].join("/");
}
function updateCounter() {
  const now = previewNow();
  const sbTime = $("statusTime");
  if (sbTime) {
    sbTime.textContent = typeof previewHour === "number"
      ? String(previewHour).padStart(2, "0") + ":00"
      : new Date(now).toLocaleTimeString(tr("tr-TR", "en-GB"), { hour: "2-digit", minute: "2-digit", hourCycle: "h23" });
  }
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
  else if (action === "reduce-wait") reduceWait(run, now, 900000);
  else if (reachedEnd(run, now)) state.runs[run.id] = newRun(run.id, now, run.endings, run.tableRead);
  save();
}
function collectEndings(now) {
  let changed = false;
  const wasAll = Boolean(state.allStoriesRevealed);
  const prevCount = Number(state.discoveredCount) || 1;
  for (const run of Object.values(state.runs)) {
    const end = reachedEnd(run, now);
    if (end && !run.endings.includes(end.endingId)) {
      run.endings.push(end.endingId);
      changed = true;
    }
  }
  if (!reviewMode && syncDiscoveryOn(state, now)) {
    changed = true;
    if (active && !wasAll && state.discoveredCount > prevCount) {
      const newlyUnlocked = entries[Math.min(entries.length - 1, state.discoveredCount - 1)];
      if (newlyUnlocked) {
        hasUnseenDiscoveryBadge = true;
        scheduleDiscoveryBanner(newlyUnlocked.id);
      }
    }
  }
  if (changed) save();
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
      if (s.comingSoon || (finalScene && !s.isFree)) continue;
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
$("resetPreviewBtn")?.addEventListener("click", () => {
  try { localStorage.removeItem(key); } catch {}
  state = blank();
  scene = "play";
  active = null;
  expanded = null;
  modal = null;
  ad = null;
  inboxHidden = false;
  swipedId = null;
  clearDiscoveryBanner();
  hasUnseenDiscoveryBadge = false;
  $("scenes").value = "play";
  render();
});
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
  else if (e.target.id === "textSize") state.textSize = e.target.value;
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
    case "connect": {
      if (swipedId === id) {
        swipedId = null;
        sound(SWITCH);
        break;
      }
      swipedId = null;
      const prev = active;
      openRun(id);
      sound(active && active !== prev ? (SOUNDS.chatEnter || SWITCH) : SWITCH, active && active !== prev ? 0.36 : 0.3);
      break;
    }
    case "toggle-interest": {
      const list = new Set(state.interestedStories || []);
      if (list.has(id)) list.delete(id);
      else list.add(id);
      state.interestedStories = [...list];
      modal = null;
      comingSoonStoryId = null;
      sound(SOUNDS.posEnd || SWITCH, 0.30);
      break;
    }
    case "line-info":
      modal = "line-info";
      sound(SWITCH);
      break;
    case "toggle-mute": {
      const list = new Set(state.mutedStories || []);
      if (list.has(id)) list.delete(id);
      else list.add(id);
      state.mutedStories = [...list];
      swipedId = null;
      sound(SWITCH);
      break;
    }
    case "reset-swipe":
      swipedId = null;
      resetConfirmId = id;
      modal = "reset-confirm";
      sound(SWITCH);
      break;
    case "confirm-reset": {
      const target = id || resetConfirmId;
      if (target && state.runs[target]) delete state.runs[target];
      if (active === target) active = null;
      resetConfirmId = null;
      modal = null;
      sound(SWITCH);
      break;
    }
    case "notice":
      active = id;
      sound(SOUNDS.chatEnter || SWITCH, 0.36);
      break;
    case "toggle-island":
      islandExpanded = !islandExpanded;
      sound(SWITCH);
      break;
    case "hide-inbox":
      inboxHidden = true;
      expanded = null;
      swipedId = null;
      sound(SWITCH);
      break;
    case "show-inbox":
      inboxHidden = false;
      sound(SWITCH);
      break;
    case "open-discovery-banner": {
      const target = entry(id);
      clearDiscoveryBanner();
      hasUnseenDiscoveryBadge = false;
      if (target && !target.comingSoon && (target.isFree || state.paid)) {
        openRun(target.id);
        sound(SOUNDS.chatEnter || SWITCH, 0.36);
      } else {
        active = null;
        expanded = null;
        inboxHidden = false;
        sound(SOUNDS.chatExit || SWITCH, 0.36);
      }
      break;
    }
    case "home":
      clearDiscoveryBanner();
      hasUnseenDiscoveryBadge = false;
      if (scene === "tableRead") {
        sound(SOUNDS.chatExit || SWITCH, 0.36);
        setScene("play");
        return;
      }
      active = null;
      expanded = null;
      inboxHidden = false;
      sound(SOUNDS.chatExit || SWITCH, 0.36);
      break;
    case "settings":
      restoreNote = "";
      modal = "settings";
      sound(SWITCH);
      break;
    case "wallpapers":
      restoreNote = "";
      modal = "wallpapers";
      sound(SWITCH);
      break;
    case "select-wallpaper": {
      const target = id === "open_line" ? "open_line" : "adalar";
      if (isWallpaperUnlocked(target)) {
        state.wallpaper = target;
        requestedHour = -1;
        updateWallpaper();
        sound(SWITCH);
      } else {
        ad = { action: "wallpaper", wallpaperId: target };
        modal = "ad";
        sound(SWITCH);
      }
      break;
    }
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
      state.allStoriesRevealed = true;
      state.discoveredCount = entries.length;
      clearDiscoveryBanner();
      hasUnseenDiscoveryBadge = false;
      restoreNote = "";
      modal = null;
      for (const r of Object.values(state.runs)) clearGate(r, now);
      if (expanded) openRun(expanded);
      sound(SOUNDS.posEnd || SWITCH, 0.36);
      break;
    case "close":
      modal = null;
      ad = null;
      resetConfirmId = null;
      restoreNote = "";
      sound(SWITCH);
      break;
    case "mute":
      state.muted = !state.muted;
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
      warmRoseBurstCount = 0;
      answer(run, Number(b.dataset.num), Number(b.dataset.opt), now);
      sound((entry(active)?.theme === "ice_blue" ? SOUNDS.iceOut : SOUNDS.warmOut) || SWITCH, 0.32);
      break;
    case "skip-wait":
      if (!skipWait(run, now)) return;
      sound(SOUNDS.skip || SWITCH, 0.34);
      break;
    case "reduce-wait":
    case "replay":
    case "gate":
      if (!run || (action === "replay" && !reachedEnd(run, now))) return;
      if (state.paid) {
        if (action !== "reduce-wait") grant(run, action, now);
        sound(action === "gate" ? (SOUNDS.posEnd || SWITCH) : SWITCH, 0.34);
      } else {
        ad = { id: active, session: run.session, action };
        modal = "ad";
        sound(SWITCH);
      }
      break;
    case "reward":
      if (ad?.action === "wallpaper") {
        state.unlockedWallpapers = Array.from(new Set([...(state.unlockedWallpapers || []), ad.wallpaperId]));
        state.wallpaper = ad.wallpaperId;
        requestedHour = -1;
        updateWallpaper();
        sound(SOUNDS.posEnd || SWITCH, 0.34);
        ad = null;
        modal = "wallpapers";
        break;
      }
      if (ad && run?.session === ad.session && active === ad.id) {
        grant(run, ad.action, now);
        sound(ad.action === "reduce-wait" ? (SOUNDS.skip || SWITCH) : (SOUNDS.posEnd || SWITCH), 0.34);
      }
      ad = null;
      modal = null;
      break;
  }
  save();
  render();
});
let inboxDrag = null;
let cardSwipe = null;
let suppressInboxClickUntil = 0;
document.addEventListener("pointerdown", (event) => {
  if (active || modal) return;
  const swipeWrap = event.target.closest(".card-swipe-wrap[data-swipe-id]");
  if (swipeWrap && !event.target.closest(".swipe-actions")) {
    cardSwipe = {
      id: swipeWrap.dataset.swipeId,
      x0: event.clientX,
      y0: event.clientY,
      wrap: swipeWrap,
      card: swipeWrap.querySelector(".card-stack") || swipeWrap.querySelector(".card"),
      wasOpen: swipedId === swipeWrap.dataset.swipeId,
      active: false,
      dx: 0,
    };
  }
  const scroll = event.target.closest(".inbox-scroll");
  const hiddenWrap = event.target.closest(".inbox-hidden-wrap");
  if (scroll && scroll.scrollTop <= 2) {
    inboxDrag = { mode: "hide", y0: event.clientY, x0: event.clientX, el: scroll, moved: false };
  } else if (hiddenWrap) {
    inboxDrag = { mode: "show", y0: event.clientY, x0: event.clientX, el: hiddenWrap, moved: false };
  }
});
document.addEventListener("pointermove", (event) => {
  if (cardSwipe) {
    const dx = event.clientX - cardSwipe.x0;
    const dy = event.clientY - cardSwipe.y0;
    if (!cardSwipe.active && Math.abs(dx) > 10 && Math.abs(dx) > Math.abs(dy) * 1.35) {
      cardSwipe.active = true;
      inboxDrag = null;
      cardSwipe.wrap.classList.add("swiping");
    }
    if (cardSwipe.active && cardSwipe.card) {
      const base = cardSwipe.wasOpen ? -144 : 0;
      const clamped = Math.min(0, Math.max(-164, base + dx));
      cardSwipe.dx = dx;
      cardSwipe.card.style.transform = "translateX(" + clamped + "px)";
      return;
    }
  }
  if (!inboxDrag) return;
  const dy = event.clientY - inboxDrag.y0;
  const dx = event.clientX - inboxDrag.x0;
  if (inboxDrag.mode === "hide" && dy > 10 && dy > Math.abs(dx) * 1.2) {
    inboxDrag.moved = true;
    inboxDrag.el.style.transform = "translateY(" + Math.min(dy * 0.45, 96) + "px)";
  }
});
const finishInboxDrag = (event) => {
  if (cardSwipe) {
    const cs = cardSwipe;
    cardSwipe = null;
    cs.wrap.classList.remove("swiping");
    if (cs.card) cs.card.style.transform = "";
    if (cs.active) {
      suppressInboxClickUntil = Date.now() + 260;
      const shouldOpen = cs.wasOpen ? cs.dx < 40 : cs.dx < -48;
      swipedId = shouldOpen ? cs.id : (cs.wasOpen ? null : swipedId);
      render();
    }
  }
  if (!inboxDrag) return;
  const d = inboxDrag;
  inboxDrag = null;
  d.el.style.transform = "";
  const dy = event.clientY - d.y0;
  const dx = event.clientX - d.x0;
  if (d.mode === "hide" && dy > 54 && dy > Math.abs(dx) * 1.2) {
    suppressInboxClickUntil = Date.now() + 260;
    inboxHidden = true;
    expanded = null;
    sound(SWITCH);
    render();
  } else if (d.mode === "show" && dy < -28 && Math.abs(dy) > Math.abs(dx) * 1.2) {
    suppressInboxClickUntil = Date.now() + 260;
    inboxHidden = false;
    sound(SWITCH);
    render();
  } else if (d.moved && dy > 18) {
    suppressInboxClickUntil = Date.now() + 200;
  }
};
document.addEventListener("pointerup", finishInboxDrag);
document.addEventListener("pointercancel", () => {
  if (inboxDrag) {
    inboxDrag.el.style.transform = "";
    inboxDrag = null;
  }
});
document.addEventListener("click", (event) => {
  if (Date.now() < suppressInboxClickUntil && event.target.closest("#screen")) {
    event.stopPropagation();
    event.preventDefault();
  }
}, true);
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
if (typeof CHAT_BG_WARM_ROSE !== "undefined" && CHAT_BG_WARM_ROSE) {
  document.documentElement.style.setProperty("--chat-bg-warm", 'url("' + CHAT_BG_WARM_ROSE + '")');
}
if (typeof CHAT_BG_WARM_ROSE_NIGHT !== "undefined" && CHAT_BG_WARM_ROSE_NIGHT) {
  document.documentElement.style.setProperty("--chat-bg-warm-night", 'url("' + CHAT_BG_WARM_ROSE_NIGHT + '")');
}
initializeWallpaper();
let edgeSwipe = null;
document.addEventListener("pointerdown", (event) => {
  if (reviewMode || !active || modal) return;
  const phone = $("phone");
  if (!phone || !event.target.closest("#screen")) return;
  const rect = phone.getBoundingClientRect();
  const scale = rect.width / 393 || 1;
  const localX = (event.clientX - rect.left) / scale;
  if (localX <= 28) {
    edgeSwipe = { x0: event.clientX, y0: event.clientY, scale, active: false };
  }
});
const clearEdgeBlur = () => {
  const phone = $("phone"), screen = $("screen"), wp = $("wallpaper");
  if (phone) phone.style.removeProperty("--chat-bg-alpha");
  if (screen) {
    screen.style.transform = "";
    screen.style.filter = "";
    screen.style.opacity = "";
  }
  if (wp) {
    wp.style.filter = "";
    wp.style.transform = "";
  }
};
document.addEventListener("pointermove", (event) => {
  if (!edgeSwipe) return;
  const dx = (event.clientX - edgeSwipe.x0) / edgeSwipe.scale;
  const dy = (event.clientY - edgeSwipe.y0) / edgeSwipe.scale;
  if (!edgeSwipe.active) {
    if (dx > 8 && dx > Math.abs(dy) * 1.15) edgeSwipe.active = true;
    else if (Math.abs(dy) > 14) { edgeSwipe = null; return; }
  }
  if (edgeSwipe.active) {
    const p = Math.min(1, Math.max(0, dx / 200));
    const phone = $("phone"), screen = $("screen"), wp = $("wallpaper");
    if (phone) phone.style.setProperty("--chat-bg-alpha", String((1 - p * 0.94).toFixed(3)));
    if (screen) {
      screen.style.filter = "blur(" + (p * 18).toFixed(1) + "px)";
      screen.style.opacity = String((1 - p * 0.9).toFixed(3));
    }
    if (wp) {
      wp.style.filter = "blur(" + ((1 - p) * 18).toFixed(1) + "px)";
    }
  }
});
const finishEdgeSwipe = (event) => {
  if (!edgeSwipe) return;
  const s = edgeSwipe;
  edgeSwipe = null;
  const dx = (event.clientX - s.x0) / s.scale;
  const p = Math.min(1, Math.max(0, dx / 200));
  clearEdgeBlur();
  if (s.active && dx > 95) {
    suppressInboxClickUntil = Date.now() + 260;
    skipNextTransition = p > 0.72;
    active = null;
    expanded = null;
    inboxHidden = false;
    clearDiscoveryBanner();
    hasUnseenDiscoveryBadge = false;
    sound(SOUNDS.chatExit || SWITCH, 0.36);
    save();
    render();
  }
};
document.addEventListener("pointerup", finishEdgeSwipe);
document.addEventListener("pointercancel", () => {
  if (edgeSwipe) {
    edgeSwipe = null;
    clearEdgeBlur();
  }
});
if (!reviewMode) {
  const fitStage = () => {
    const st = $("phoneStage");
    if (!st) return;
    if (window.innerWidth <= 630) { st.style.removeProperty("--phone-scale"); return; }
    const availH = window.innerWidth >= 860
      ? Math.max(520, window.innerHeight - 28)
      : Math.max(480, window.innerHeight - 96);
    st.style.setProperty("--phone-scale", String(Number(Math.min(1, availH / 852).toFixed(3))));
  };
  fitStage();
  window.addEventListener("resize", fitStage);
  setScene("play");
  setInterval(refresh, 500);
  document.addEventListener("visibilitychange", () => {
    if (!document.hidden) {
      resumeReading = true;
      render();
    }
  });
}
