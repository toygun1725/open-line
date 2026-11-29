let previewHour = null;
let requestedHour = -1;
let wallpaperFrame = null;

function updateWallpaper(now = new Date(previewNow())) {
  const wpMode = state.wallpaper || "open_line";
  const hour = previewHour ?? now.getHours();
  const displayTime = previewHour === null
    ? now.toLocaleTimeString(tr("tr-TR", "en-GB"), { hour: "2-digit", minute: "2-digit", hourCycle: "h23" })
    : String(hour).padStart(2, "0") + ":00";
  const clock = $("menuClock");
  if (clock && clock.textContent !== displayTime) clock.textContent = displayTime;

  const controls = $("wallpaperControls");
  controls.hidden = active === null && wpMode !== "adalar";
  $("wallpaperLabel").textContent = active
    ? tr("Sohbet saati", "Chat hour")
    : tr("Önizleme saati", "Preview hour");
  $("wallpaperHour").value = hour;
  $("wallpaperHour").setAttribute("aria-valuetext", displayTime);
  $("wallpaperTime").textContent = displayTime;
  $("wallpaperLive").textContent = tr("Yerel saat", "Local time");
  $("wallpaperLive").setAttribute("aria-pressed", String(previewHour === null));
  if (active) return;
  const targetKey = wpMode === "open_line" ? "open_line" : hour;
  if (targetKey === requestedHour) return;

  requestedHour = targetKey;
  const frame = new Image();
  frame.alt = "";
  frame.src = wpMode === "open_line"
    ? (typeof DOOR_WALLPAPER !== "undefined" && DOOR_WALLPAPER ? DOOR_WALLPAPER : WALLPAPERS[22])
    : WALLPAPERS[hour];
  frame.decode().then(() => {
    if (requestedHour !== targetKey) return;
    const backdrop = $("wallpaper");
    const oldFrame = wallpaperFrame;
    wallpaperFrame = frame;
    if (oldFrame) frame.classList.add("incoming");
    backdrop.append(frame);
    backdrop.dataset.wallpaper = wpMode;
    if (wpMode === "adalar") backdrop.dataset.hour = hour;
    else delete backdrop.dataset.hour;
    if (oldFrame) {
      for (const image of Array.from(backdrop.children)) {
        if (image !== frame && image !== oldFrame) image.remove();
      }
      setTimeout(() => oldFrame.remove(), 480);
    }
  }).catch(() => {
    if (requestedHour === targetKey) requestedHour = -1;
  });
}

function initializeWallpaper() {
  $("wallpaperHour").addEventListener("input", (event) => {
    previewHour = Number(event.target.value);
    updateWallpaper();
    if (active && typeof isChatNight === "function") {
      const phone = $("phone");
      if (phone) phone.classList.toggle("nightchat", isChatNight());
      if (typeof updateCounter === "function") updateCounter();
    }
  });
  $("wallpaperLive").addEventListener("click", () => {
    previewHour = null;
    updateWallpaper();
    if (active && typeof isChatNight === "function") {
      const phone = $("phone");
      if (phone) phone.classList.toggle("nightchat", isChatNight());
      if (typeof updateCounter === "function") updateCounter();
    }
  });
}
