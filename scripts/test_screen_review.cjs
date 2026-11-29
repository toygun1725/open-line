const assert = require("node:assert/strict");
const path = require("node:path");
const { pathToFileURL } = require("node:url");
const { chromium } = require(process.env.PLAYWRIGHT_PATH || "playwright");
(async () => {
  const browser = await chromium.launch({ channel: "chrome" });
  try {
    const p = await browser.newPage({ viewport: { width: 1220, height: 860 }, reducedMotion: "reduce" });
    const errors = []; p.on("pageerror", e => errors.push(e.message));
    const file = name => pathToFileURL(path.join(__dirname, "../tools", name + ".html")).href;
    await p.goto(file("screen_review"));
    const open = id => p.locator('[data-review="' + id + '"]').click();
    const scenes = { home: ".clock", invite: ".detail", locked: ".detail", table: ".choices", ridge: ".icechat .choices",
      typing: ".typing", return: ".unread-line", wait: ".chattimer", gate: '[data-action=gate]', ending: '[data-action=replay]',
      settings: ".preferences", access: '[data-action=buy]', ad: '[data-action=reward]', lock: ".stages",
      "glass-home-day": "[data-glass] #wallpaper[data-hour='13']", "glass-home-night": "[data-glass] #wallpaper[data-hour='22']",
      "glass-home-sunset": "[data-glass] #wallpaper[data-hour='18']",
      "glass-settings-day": "[data-glass] .preferences", "glass-settings-night": "[data-glass] .preferences",
      "wallpapers": ".wp-grid", "home-door": "#wallpaper[data-wallpaper='open_line']",
      "table-night": ".phone.chat.nightchat .choices", "ridge-night": ".phone.chat.icechat.nightchat .choices" };
    for (const lang of ["en", "tr"]) {
      await p.locator("#reviewLang").selectOption(lang);
      for (const [id, selector] of Object.entries(scenes)) {
        await open(id);
        await p.locator(selector).first().waitFor({timeout:3000});
      }
    }
    await open("table");
    await p.locator(".choices button").first().click();
    assert.equal(await p.locator(".selected").count(), 0);
    await p.locator("#noteText").fill("Cevap satırını genişlet.");
    await p.locator("#noteForm .primary").click();
    await p.reload();
    assert.equal(await p.locator(".pin").count(), 1);
    await p.locator(".pin").click();
    await p.locator("#noteText").fill("Cevap alanını genişlet.");
    await p.locator("#noteForm .primary").click();
    await p.locator("#noteList .secondary").click();
    const download = p.waitForEvent("download");
    await p.locator("#exportNotes").click();
    const fs = require("node:fs");
    assert.match(fs.readFileSync(await (await download).path(), "utf8"), /\[x\] TR .*Cevap alanını genişlet/);
    assert.equal(await p.evaluate(() => localStorage.getItem("openline.preview.v1")), null);
    await open("return");
    assert.equal(await p.locator(".other-choice").count(), 0);
    await open("wait");
    await p.locator('[data-action="reduce-wait"]').waitFor({timeout:3000});
    await open("ending");
    await p.locator(".ending-upsell").waitFor({timeout:3000});
    await p.setViewportSize({width:320,height:760});
    await p.locator("#reviewScenes").selectOption("settings");
    assert.ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
    await p.locator("#reviewScenes").selectOption("access");
    await p.locator(".story-showcase").waitFor({timeout:3000});
    assert.ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
    await p.locator("#reviewScenes").selectOption("ending");
    await p.locator(".ending-card .endings-collection").waitFor({timeout:3000});
    await p.goto(file("story_player"));
    // Even a two-card inbox can be lifted and lowered without moving the clock.
    const inbox = p.locator(".inbox-scroll");
    const clockTop = (await p.locator(".clock").boundingBox()).y;
    await inbox.hover();
    await p.mouse.wheel(0, 160);
    await p.waitForFunction(() => document.querySelector(".inbox-scroll").scrollTop > 40);
    assert.equal((await p.locator(".clock").boundingBox()).y, clockTop);
    assert.equal(await p.locator(".detail").count(), 0);
    await p.mouse.wheel(0, -500);
    await p.waitForFunction(() => document.querySelector(".inbox-scroll").scrollTop === 0);
    await p.waitForFunction(() => document.querySelector("#wallpaper").dataset.wallpaper === "open_line" &&
      document.querySelector("#wallpaper img:last-child")?.naturalWidth >= 800);
    assert.equal(await p.locator("#wallpaperControls").isHidden(), true);
    await p.locator(".wordmark-img").waitFor({timeout:3000});
    assert.ok(await p.locator(".wordmark-img").evaluate(img => img.complete && img.naturalWidth > 100));
    assert.equal(await p.locator(".wp-btn svg").count(), 1);
    assert.ok(await p.locator(".wp-btn").evaluate(el => el.scrollWidth <= 48));
    await p.getByRole("button", { name: "Duvar Kâğıtları" }).click();
    await p.locator(".wp-grid .wp-card").first().waitFor({timeout:3000});
    assert.deepEqual(await p.locator(".wp-grid .wp-card").evaluateAll(els => els.map(e => e.dataset.id)), ["open_line", "adalar"]);
    await p.locator('.wp-card[data-id="adalar"].needs-ad').waitFor({timeout:3000});
    await p.locator('.wp-card[data-id="adalar"]').click();
    await p.locator('[data-action="reward"]').waitFor({timeout:3000});
    await p.locator('[data-action="reward"]').click();
    await p.waitForFunction(() => document.querySelector("#wallpaper").dataset.wallpaper === "adalar");
    assert.equal(await p.locator('.wp-card[data-id="adalar"].needs-ad').count(), 0);
    await p.locator('[data-action="close"]').click();
    for (let hour = 0; hour < 24; hour++) {
      await p.locator("#wallpaperHour").fill(String(hour));
      await p.waitForFunction(h => Number(document.querySelector("#wallpaper").dataset.hour) === h &&
        document.querySelector("#wallpaper img:last-child")?.naturalWidth >= 800, hour);
    }
    await p.locator("#wallpaperLive").click();
    await p.getByRole("button", { name: "Ayarlar" }).click();
    const muteToggle = p.locator('[data-action="mute"]');
    assert.equal(await muteToggle.getAttribute("aria-checked"), "true");
    await muteToggle.click();
    assert.equal(await muteToggle.getAttribute("aria-checked"), "false");
    assert.equal(await p.locator('[data-action="ambience-mute"]').count(), 0);
    await p.locator('[data-action="close"]').click();
    await p.selectOption("#scenes", "dual");
    await p.locator("#island.live").waitFor({timeout:3000});
    await p.locator("#island.live").click();
    await p.locator("#island.live.expanded").waitFor({timeout:3000});
    assert.ok(await p.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
    await p.locator('.row[data-id="masa_7"]').click();
    await p.locator(".wait-skip").click();
    assert.equal(await p.locator(".wait-card").count(), 0);
    await p.locator(".typing, [data-message]").first().waitFor({timeout:3000});
    await p.locator("#wallpaperHour").fill("22");
    await p.locator(".phone.chat.nightchat").waitFor({timeout:3000});
    await p.locator("#wallpaperHour").fill("14");
    await p.locator(".phone.chat:not(.nightchat)").waitFor({timeout:3000});
    await p.locator("#wallpaperLive").click();
    await p.selectOption("#scenes", "play");
    await p.locator('[data-action="reset-line"]').count();
    if (await p.locator('#scenes option[value="tableRead"]').count()) {
      await p.selectOption("#scenes", "tableRead");
      const prompts = await p.evaluate(() => Object.values(BUNDLE.tableRead)
        .map(node => node.transition).filter(t => t.type === "choice")
        .map(t => t.options.map(o => o.label.tr)));
      assert.ok(prompts.length > 0);
      for (const labels of prompts) {
        assert.equal(labels.length, 2);
        assert.notEqual(labels[0], labels[1]);
      }
      const currentReplies = p.locator(".choices:not(.answered) button");
      const showPrompt = () => p.evaluate(() => {
        frozenTime = state.runs[active].events.at(-1).at;
        render();
      });
      await showPrompt();
      await currentReplies.filter({hasText:"Yanlış numara dostum."}).click();
      await p.locator(".sent-bubble").filter({hasText:"Yanlış numara dostum."}).waitFor();
      await showPrompt();
      await currentReplies.filter({hasText:"Afiyet olsun dostum. Nasıl geçtiğini yazarsın."}).click();
      await showPrompt();
      assert.deepEqual(await currentReplies.allTextContents(),
        ["İyi bari. Nasıl gidiyor?", "Hani kahve içecektiniz?"]);
      await currentReplies.last().click();
      await showPrompt();
      await p.getByText("Onu ben de dedim.", {exact:false}).waitFor();
      assert.ok(await p.locator(".choices button").evaluateAll(buttons =>
        buttons.every(button => getComputedStyle(button, "::before").content === "none")));
      await p.reload();
    }
    // Simulate a player returning after delivery, then another arrival while reading history.
    await p.evaluate(() => {
      const now = Date.now(), run = newRun(entries[0].id, now - 500000);
      const sample = run.events.find(e => e.kind === "message");
      run.events = Array.from({length: 36}, (_, i) => ({...sample, at:now-40000+i*500}));
      run.lastRead = 10;
      state.runs[run.id] = run;
      save(); render();
    });
    await p.locator('.row[data-id="masa_7"]').click();
    assert.equal(await p.locator(".unread-line + [data-message]").getAttribute("data-message"), "11");
    assert.ok(await p.locator(".feed").evaluate(el => el.scrollTop > 0 && el.scrollTop < el.scrollHeight - el.clientHeight - 60));
    await p.locator(".feed").evaluate(el => { el.scrollTop = 60; });
    await p.evaluate(() => {
      const run = state.runs[active];
      run.events.push({...run.events[1], at: Date.now()});
      render();
    });
    assert.ok(await p.locator(".feed").evaluate(el => Math.abs(el.scrollTop - 60) < 2));
    await p.locator("#jumpMessage").click();
    assert.equal(await p.evaluate(() => state.runs[active].lastRead),36);
    await p.reload();
    await p.locator('.row[data-id="masa_7"]').click();
    assert.equal(await p.locator(".unread-line").count(),0);
    assert.deepEqual(errors, []);
    console.log(Object.keys(scenes).length + " screens in both languages; hourly wallpapers, inbox scroll, notes, mobile layout and unread navigation passed.");
  } finally { await browser.close(); }
})().catch(e => { console.error(e); process.exitCode = 1; });
