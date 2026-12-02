function reviewScreens() {
  const scenes = [
    ["Menü", "home", "Ana menü"], ["Menü", "invite", "Hikâyeye davet"], ["Menü", "locked", "Kilitli hat"],
    ["Liquid Glass", "glass-home-day", "Ana menü · Öğlen"],
    ["Liquid Glass", "glass-home-sunset", "Ana menü · Gün batımı"],
    ["Liquid Glass", "glass-home-night", "Ana menü · Gece"],
    ["Liquid Glass", "glass-settings-day", "Ayarlar · Öğlen"],
    ["Liquid Glass", "glass-settings-night", "Ayarlar · Gece"],
    ["Liquid Glass", "wallpapers", "Duvar kâğıtları"],
    ["Liquid Glass", "home-door", "Ana menü · Open Line"],
    ["Konuşmalar", "table", "Masa 7 · Karar"], ["Konuşmalar", "ridge", "Kuzey Sırtı · Karar"],
    ["Konuşmalar", "table-night", "Masa 7 · Gece"], ["Konuşmalar", "ridge-night", "Kuzey Sırtı · Gece"],
    ["Konuşmalar", "typing", "Atacan yazıyor"], ["Konuşmalar", "return", "Yeni mesajlarla dönüş"],
    ["Konuşmalar", "wait", "Uzun bekleme"], ["Konuşmalar", "gate", "Perde arası"],
    ["Konuşmalar", "ending", "Final"], ["Oyun ve sistem", "settings", "Ayarlar"],
    ["Oyun ve sistem", "access", "Tam Erişim"], ["Oyun ve sistem", "ad", "Ödüllü reklam"],
    ["Oyun ve sistem", "lock", "Kilit ekranı · Canlı Etkinlik"],
  ];
  const storageKey = "openline.screen-review.notes.v1";
  const title = (id) => scenes.find((s) => s[1] === id)?.[2] ?? id;
  const route = () => location.hash.slice(1).split("/");
  let pageID = scenes.some((s) => s[1] === route()[0]) ? route()[0] : "home";
  let notes = [];
  let storageError = "";
  try {
    const saved = typeof reviewHost !== "undefined" ? reviewHost.read() : JSON.parse(localStorage.getItem(storageKey) ?? "[]");
    if (Array.isArray(saved)) notes = saved;
  } catch { storageError = "Tarayıcı not deposu okunamadı."; }
  let draft = null;
  const drafts = new Map();
  let language = route()[1] === "en" ? "en" : "tr";
  let interactMode = false;
  let devicePreset = "auto";
  document.title = "Open Line · Ekran inceleme";
  document.body.insertAdjacentHTML("beforeend", `
    <header class="review-head"><h1>Ekran inceleme</h1><div class="review-controls"><button type="button" class="review-mode-btn" id="reviewInteractToggle" aria-pressed="false">📌 Pin Bırak ⇄ Canlı Dokun</button><label>Cihaz <select id="reviewDevice"><option value="auto">Oto Sığdır (iPhone 16 Pro · 393×852)</option><option value="100">iPhone 16 Pro (%100 · 393×852)</option><option value="promax">iPhone 16 Pro Max (440×956)</option><option value="se">iPhone SE (375×667)</option></select></label><label>Önizleme dili <select id="reviewLang"><option value="tr">Türkçe</option><option value="en">English</option></select></label></div></header>
    <nav class="review-nav" aria-label="Oyun ekranları"><h2>Ekranlar</h2><select id="reviewScenes" aria-label="Ekran seç"></select><div class="scene-list" id="sceneList"></div></nav>
    <aside class="review-side"><h2 id="reviewTitle"></h2><p>Bir noktayı işaretle veya ekranın geneli için not yaz.</p>
    <form id="noteForm"><label for="noteText" id="targetName">Ekran geneli</label><textarea id="noteText" required placeholder="Neyi değiştirelim?"></textarea>
    <button class="primary" id="saveNote" type="button">Notu kaydet</button> <button type="button" id="cancelNote" class="secondary">Vazgeç</button></form>
    <h3>Bu ekrandaki notlar</h3><ol id="noteList"></ol><p id="emptyNotes">Bu ekran için henüz not yok.</p>
    <footer><button id="exportNotes" class="secondary">Tüm notları indir (.md)</button><p id="noteStatus" role="status"></p></footer></aside>`);
  $("phone").insertAdjacentHTML("beforeend", '<div class="pins" id="pins"></div>');

  for (const group of new Set(scenes.map((s) => s[0]))) {
    const items = scenes.filter((s) => s[0] === group);
    $("sceneList").insertAdjacentHTML("beforeend", "<h3>" + group + "</h3>" + items.map(([, id, name]) =>
      `<button data-review="${id}">${name}</button>`).join(""));
    $("reviewScenes").insertAdjacentHTML("beforeend", `<optgroup label="${group}">` + items.map(([, id, name]) =>
      `<option value="${id}">${name}</option>`).join("") + "</optgroup>");
  }

  function mount() {
    const glass = pageID.startsWith("glass-");
    $("phone").toggleAttribute("data-glass", glass);
    const previousInbox = $("screen").querySelector(".inbox-scroll");
    if (previousInbox) previousInbox.scrollTop = 0;
    const hour = pageID.endsWith("-night") ? 22 : pageID.endsWith("-sunset") ? 18 : 13;
    previewHour = null;
    frozenTime = new Date(2026, 10, 27, hour, 8).getTime();
    scene = "review";
    state = { ...blank(), lang: language, muted: true };
    if (pageID.startsWith("glass-")) state.wallpaper = "adalar";
    else if (pageID === "home-door") state.wallpaper = "open_line";
    requestedHour = -1;
    expanded = active = modal = renderedRun = renderedLine = renderedModal = null;
    resumeReading = true;
    const table = entries.find((s) => s.isFree).id;
    const ridge = entries.find((s) => !s.isFree)?.id ?? table;
    const playableAlt = entries.find((s) => !s.isFree && !s.comingSoon)?.id ?? table;
    if (pageID === "lock") {
      setScene("lock");
    } else {
      if (pageID === "invite" || pageID === "locked") expanded = pageID === "invite" ? table : ridge;
      if (pageID === "settings" || pageID.startsWith("glass-settings-")) modal = "settings";
      if (pageID === "wallpapers") modal = "wallpapers";
      if (pageID === "access") modal = "purchase";
      if (scenes.find((s) => s[1] === pageID)[0] === "Konuşmalar" || pageID === "ad") {
        active = pageID.startsWith("ridge") ? playableAlt : table;
        state.paid = active === ridge;
        const run = newRun(active, frozenTime);
        state.runs[active] = run;
        const needsWait = pageID === "wait" || pageID === "return";
        for (let step = 0; step < 200; step++) {
          const tail = run.events.at(-1);
          const delay = needsWait && run.events.find((e) => e.kind === "delay");
          if (delay) {
            frozenTime = pageID === "wait" ? delay.at + 3000 : tail.at;
            if (pageID === "return") run.lastRead = run.events.indexOf(delay) - 1;
            break;
          }
          frozenTime = tail.at;
          if (["table", "ridge", "table-night", "ridge-night"].includes(pageID) || tail.kind === "ending") break;
          if (pageID === "typing") {
            answer(run, run.events.length - 1, 0, tail.at);
            const incoming = run.events.find((e) => e.kind === "message" && e.at > tail.at);
            frozenTime = incoming.at - 1;
            break;
          }
          if (tail.kind === "choice") answer(run, run.events.length - 1, 0, tail.at);
          else if (tail.kind === "gate") {
            if (pageID === "gate" || pageID === "ad") break;
            clearGate(run, tail.at);
          } else break;
        }
        if (pageID !== "return") delete run.lastRead;
        if (pageID === "ad") modal = "ad";
      }
      render();
    }
    $("phone").setAttribute("data-annotate", interactMode ? "false" : "true");
    // Native pickers and game actions stay out of the annotation keyboard order.
    $("phone").querySelectorAll("button,select,input").forEach((el) => el.tabIndex = interactMode ? 0 : -1);
    // A disabled game button still needs to receive a reviewer's point selection.
    if (!interactMode) {
      for (const button of $("phone").querySelectorAll(".choices button:disabled")) {
        button.disabled = false;
        button.setAttribute("aria-disabled", "true");
      }
    }
    $("reviewTitle").textContent = title(pageID);
    $("reviewLang").value = language;
    $("reviewScenes").value = pageID;
    updatePhoneScale();
    for (const b of $("sceneList").querySelectorAll("button")) {
      if (b.dataset.review === pageID) b.setAttribute("aria-current", "page");
      else b.removeAttribute("aria-current");
    }
    const cached = drafts.get(pageID + language);
    edit(cached?.draft ?? null, cached?.text ?? "");
  }

  function navigate(id, lang = language) {
    drafts.set(pageID + language, { draft, text: $("noteText").value });
    pageID = id;
    language = lang;
    const hash = "#" + id + (lang === "en" ? "/en" : "");
    if (typeof reviewHost === "undefined" && location.hash !== hash) location.hash = hash;
    mount();
  }
  $("sceneList").onclick = (e) => { if (e.target.dataset.review) navigate(e.target.dataset.review); };
  $("reviewScenes").onchange = (e) => navigate(e.target.value);
  $("reviewLang").onchange = (e) => navigate(pageID, e.target.value);
  window.addEventListener("hashchange", () => {
    const [id, locale] = route();
    const lang = locale === "en" ? "en" : "tr";
    if ((pageID !== id || language !== lang) && scenes.some((s) => s[1] === id)) navigate(id, lang);
  });
  const scopedNotes = () => notes.filter((n) => n.scene === pageID && n.lang === language);
  const phone = $("phone");
  const phoneStage = $("phoneStage");
  function updatePhoneScale() {
    if (!phoneStage) return;
    if (window.innerWidth <= 630) {
      phoneStage.style.removeProperty("--phone-w");
      phoneStage.style.removeProperty("--phone-h");
      phoneStage.style.removeProperty("--phone-scale");
      return;
    }
    const specs = {
      auto: [393, 852, true],
      "100": [393, 852, false],
      promax: [440, 956, true],
      se: [375, 667, false],
    };
    const [w, h, fit] = specs[devicePreset] || specs.auto;
    const availH = Math.max(460, window.innerHeight - 120);
    const scale = fit ? Math.min(1, availH / h) : 1;
    phoneStage.style.setProperty("--phone-w", w + "px");
    phoneStage.style.setProperty("--phone-h", h + "px");
    phoneStage.style.setProperty("--phone-scale", String(Number(scale.toFixed(3))));
  }
  window.addEventListener("resize", () => { updatePhoneScale(); pins(); });
  $("reviewDevice").onchange = (e) => { devicePreset = e.target.value; updatePhoneScale(); pins(); };
  $("reviewInteractToggle").onclick = () => {
    interactMode = !interactMode;
    $("reviewInteractToggle").setAttribute("aria-pressed", String(interactMode));
    $("reviewInteractToggle").textContent = interactMode ? "👆 Canlı Dokun Açık (Pin için tıklayın)" : "📌 Pin Bırak ⇄ Canlı Dokun";
    phone.setAttribute("data-annotate", interactMode ? "false" : "true");
    phone.querySelectorAll("button,select,input").forEach((el) => el.tabIndex = interactMode ? 0 : -1);
  };
  function anchorAt(el, x, y) {
    const rect = el.getBoundingClientRect();
    let node = el;
    const path = [];
    while (node !== phone) {
      path.unshift(Array.prototype.indexOf.call(node.parentElement.children, node));
      node = node.parentElement;
    }
    const label = (el.getAttribute("aria-label") || el.innerText || "").trim().replace(/\s+/g, " ").slice(0, 72);
    return { version: 2, path, x: (x - rect.left) / rect.width, y: (y - rect.top) / rect.height, label: label || "Ekrandaki nokta" };
  }
  const resolve = (anchor) => anchor?.path.reduce((el, index) => {
    const child = el?.children[index];
    return !anchor.version && child?.classList.contains("inbox-scroll") ? child.firstElementChild : child;
  }, phone);
  function edit(note, value) {
    draft = note ? { ...note } : null;
    $("noteText").value = value;
    $("targetName").textContent = draft?.anchor?.label ?? "Ekran geneli";
    $("noteStatus").textContent = storageError;
    listNotes();
  }
  function startEdit(note) {
    resolve(note.anchor)?.scrollIntoView({ block: "nearest" });
    edit(note, note.text);
    $("noteText").focus({ preventScroll: true });
  }
  phone.addEventListener("mousedown", (e) => { if (!interactMode && e.target.closest("select, input")) e.preventDefault(); }, true);
  phone.addEventListener("click", (e) => {
    if (interactMode) return;
    e.preventDefault();
    e.stopPropagation();
    const pin = e.target.closest(".pin");
    if (pin) {
      const note = notes.find((n) => n.id === pin.dataset.note);
      if (note) startEdit(note);
    } else {
      const target = e.target.closest("button, label, .island, .syscard, .bubble, .sent-bubble, .wait-card, .ending-card, .act-divider, .live-pill, .unread-badge, .story-showcase, .tele, h1, h2, h3, p, .clock, .date, .typing, .unread-line, .wordmark-img") || e.target;
      edit({ ...draft, anchor: anchorAt(target, e.clientX, e.clientY) }, $("noteText").value);
      $("noteText").focus();
    }
  }, true);

  function pins() {
    const layer = $("pins");
    layer.replaceChildren();
    const bounds = layer.getBoundingClientRect();
    const scale = bounds.width / (layer.offsetWidth || bounds.width) || 1;
    function add(note, label, isDraft) {
      const el = resolve(note.anchor);
      if (!el) return;
      const r = el.getBoundingClientRect();
      const x = r.left + r.width * note.anchor.x, y = r.top + r.height * note.anchor.y;
      const clip = (el.closest(".feed, .sheet, .inbox-scroll, .screen") || phone).getBoundingClientRect();
      if (y < clip.top || y > clip.bottom || x < clip.left || x > clip.right) return;
      const b = document.createElement("button");
      b.className = isDraft ? "pin draft" : "pin";
      b.style.left = (x - bounds.left) / scale + "px"; b.style.top = (y - bounds.top) / scale + "px";
      b.textContent = label;
      b.setAttribute("aria-label", isDraft ? "Seçilen nokta" : `Not ${label}`);
      b.dataset.note = note.id || "";
      layer.append(b);
    }
    scopedNotes().forEach((n, i) => { if (!n.done && draft?.id !== n.id) add(n, i + 1, false); });
    if (draft?.anchor) add(draft, "+", true);
  }
  phone.addEventListener("scroll", pins, true);
  new ResizeObserver(pins).observe(phone);
  function listNotes() {
    const list = $("noteList");
    list.replaceChildren();
    scopedNotes().forEach((note, i) => {
      const li = document.createElement("li");
      const open = document.createElement("button");
      open.textContent = `${i + 1}. ${note.text}`;
      open.onclick = () => startEdit(note);
      const toggle = document.createElement("button");
      toggle.className = "secondary";
      toggle.textContent = note.done ? "Tamamlandı · Geri aç" : "Tamamlandı olarak işaretle";
      toggle.onclick = () => { note.done = !note.done; persistNotes(); listNotes(); };
      li.append(open, toggle);
      list.append(li);
    });
    $("emptyNotes").hidden = list.children.length > 0;
    $("exportNotes").disabled = notes.length === 0;
    pins();
  }
  function persistNotes() {
    try {
      if (typeof reviewHost !== "undefined") reviewHost.write(notes);
      else localStorage.setItem(storageKey, JSON.stringify(notes));
      storageError = "";
    } catch { storageError = typeof reviewHost !== "undefined"
      ? "Kalıcı kayıt yapılamadı. Kapatmadan önce revizyonları sohbete gönder."
      : "Yerel kayıt yapılamadı. Notlarını kapatmadan önce indir."; }
    $("noteStatus").textContent = storageError;
  }
  $("saveNote").onclick = () => {
    const text = $("noteText").value.trim();
    if (!text) { $("noteText").focus(); return; }
    const existing = notes.find((n) => n.id === draft?.id);
    const fields = { text, anchor: draft?.anchor ?? null };
    if (existing) Object.assign(existing, fields);
    else notes.push({ id: crypto.randomUUID(), scene: pageID, lang: language, done: false, ...fields });
    persistNotes();
    edit(null, "");
    $("noteStatus").textContent = storageError || "Not kaydedildi.";
  };
  $("cancelNote").onclick = () => edit(null, "");
  if (typeof reviewHost !== "undefined") {
    $("exportNotes").textContent = "Revizyonları sohbete gönder";
    reviewHost.onRestore((restored) => { notes = restored; listNotes(); });
  }
  $("exportNotes").onclick = async () => {
    const rows = ["# Open Line · Ekran revizyonları"];
    for (const [, id, name] of scenes) {
      const group = notes.filter((n) => n.scene === id);
      if (!group.length) continue;
      rows.push("", `## ${name} (${id})`, "");
      for (const n of group) {
        const a = n.anchor;
        const point = a ? `${a.label} · öğe içinde soldan %${Math.round(a.x * 100)}, üstten %${Math.round(a.y * 100)}` : "Ekran geneli";
        rows.push(`- [${n.done ? "x" : " "}] ${n.lang.toUpperCase()} · ${point} — ${n.text.replace(/\n/g, "\n  ")}`);
      }
    }
    if (typeof reviewHost !== "undefined") {
      try { await reviewHost.send(rows.join("\n")); }
      catch { $("noteStatus").textContent = "Gönderim tamamlanamadı. Notların bu ekranda."; }
      return;
    }
    const url = URL.createObjectURL(new Blob([rows.join("\n") + "\n"], { type: "text/markdown;charset=utf-8" }));
    const link = document.createElement("a");
    link.href = url; link.download = "acik-hat-revizyonlar.md"; link.click();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
  };
  mount();
}

reviewScreens();
