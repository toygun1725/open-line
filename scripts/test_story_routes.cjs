const { test } = require("node:test");
const assert = require("node:assert/strict");
const { readFileSync } = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const { webcrypto } = require("node:crypto");

const root = path.join(__dirname, "..", "OpenLine", "Resources", "Story");
const json = (file) => JSON.parse(readFileSync(file, "utf8"));
const catalog = json(path.join(root, "catalog.json"));
const stories = {};
for (const entry of catalog.stories) {
  if (entry.comingSoon) continue;
  const dir = path.join(root, entry.folder);
  const nodes = [1, 2, 3].flatMap((act) => json(path.join(dir, "act" + act + ".json")).nodes);
  stories[entry.id] = {
    nodes: Object.fromEntries(nodes.map((node) => [node.id, node])),
    manifest: json(path.join(dir, "manifest.json")),
  };
}
const engine = vm.createContext({ BUNDLE: { catalog, stories }, state: { paid: false, lang: "tr" }, crypto: webcrypto });
vm.runInContext(readFileSync(path.join(__dirname, "preview_story.js"), "utf8"), engine);

for (const entry of catalog.stories) {
  if (entry.comingSoon) continue;
  test(entry.id + " reaches every ending with real waits", () => {
    const endings = new Set();
    const pubExits = new Set();
    const visited = new Set();
    function visit(run) {
      const event = run.events.at(-1);
      if (event.kind === "ending") {
        endings.add(event.endingId);
        if (entry.isFree) {
          const gates = run.events.filter((e) => e.kind === "gate");
          assert.equal(gates.length, 2);
          const kofteDecision = run.events.findIndex((e) =>
            e.kind === "choice" && e.options.some((option) => option.id === "opt_order_kofte"));
          const pubExitSlip = run.events.findIndex((e) =>
            e.kind === "message" && e.text.tr.includes("Ne çabuk cevap verdin"));
          const pubExitBold = run.events.findIndex((e) =>
            e.kind === "message" && e.text.tr.includes("bütün tuşlara birden bastın"));
          const pubExitIdx = pubExitSlip >= 0 ? pubExitSlip : pubExitBold;
          assert.ok(kofteDecision >= 0 && kofteDecision < run.events.indexOf(gates[0]));
          assert.ok(pubExitIdx > run.events.indexOf(gates[0]) && pubExitIdx < run.events.indexOf(gates[1]));
          pubExits.add(pubExitSlip >= 0 ? "slip" : "bold");
          assert.equal(event.endingId === "dont_call", run.vars.pressed_again);
          if (run.vars.pressed_again) {
            const refusal = run.events.find(e => e.kind === "message" &&
              e.text.tr.includes("bi daha böyle buluşmak istemiyorum"));
            assert.ok(refusal && refusal.at < event.at);
            assert.ok(run.vars.vibe_percent < 45);
            const trip = run.events.filter(e => e.kind === "delay").at(-1);
            assert.ok(refusal.at <= trip.at && trip.until <= event.at);
            assert.equal(trip.until - trip.at, 40 * 60 * 1000);
          }
        }
        const waits = run.events.filter((e) => e.kind === "delay");
        const seconds = waits.reduce((sum, e) => sum + (e.until - e.at) / 1000, 0);
        assert.ok(seconds >= 36000 && seconds <= 120000);
        return;
      }
      if (event.kind === "gate") {
        engine.clearGate(run, event.at);
        visit(run);
        return;
      }
      assert.equal(event.kind, "choice");
      const waitSec = run.events.filter((e) => e.kind === "delay").reduce((sum, e) => sum + (e.until - e.at) / 1000, 0);
      const gateMarks = run.events.filter((e) => e.kind === "gate").map((g) => g.completedAct).join(",");
      const seenKofte = run.events.some((e) => e.kind === "choice" && e.options.some((o) => o.id === "opt_order_kofte"));
      const seenExit = run.events.some((e) => e.kind === "message" && (e.text.tr.includes("Ne çabuk cevap verdin") || e.text.tr.includes("bütün tuşlara birden bastın")));
      const stateSig = event.options.map((o) => o.id).join(",") + "|" + JSON.stringify(run.vars) + "|" + waitSec + "|" + gateMarks + "|" + seenKofte + "|" + seenExit;
      if (visited.has(stateSig)) return;
      visited.add(stateSig);
      for (const i of [0, 1]) {
        const branch = { ...run, vars: { ...run.vars }, events: [...run.events.slice(0, -1), { ...event }] };
        const choiceIndex = branch.events.length - 1;
        assert.ok(engine.answer(branch, choiceIndex, i, event.at));
        const optionID = event.options[i].id;
        if (optionID === "opt_press_again") {
          assert.ok(branch.vars.vibe_percent < run.vars.vibe_percent && branch.vars.pressed_space);
        } else if (optionID === "opt_apologize_space") {
          assert.ok(branch.vars.vibe_percent > run.vars.vibe_percent && !branch.vars.pressed_again);
        }
        assert.equal(engine.answer(branch, choiceIndex, 1 - i, event.at), false);
        visit(branch);
      }
    }
    visit(engine.newRun(entry.id, 0));
    assert.deepEqual(endings, new Set(Object.keys(entry.endings)));
    if (entry.isFree) {
      assert.deepEqual(pubExits, new Set(["slip", "bold"]));
    }
  });
}
