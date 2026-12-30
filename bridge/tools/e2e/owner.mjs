import { player, check, done, basicAuto } from "./lib.mjs";

const a = await player("Ada");
await a.connect();
a.setAuto(basicAuto());
const spells = new Map();
const seen = new Map();
const casters = new Map();
a.ws.addEventListener("message", (e) => {
  const m = JSON.parse(e.data);
  const line = JSON.stringify(m);
  for (const [, who, name] of line.matchAll(/([\w-]+)(?:<[^>]*>)* casts (?:<[^>]*>)*([^<[]+?)(?:<[^>]*>)* \[[0-9a-f]{3}\]/g)) casters.set(name, who);
  for (const c of m.state?.stack ?? []) {
    if (c.sourceId !== c.id) continue;
    if (!seen.has(c.id)) seen.set(c.id, []);
    seen.get(c.id).push(c.controllerId);
    spells.set(c.id, c);
  }
});
a.send({ type: "startAIGame", deckText: "24 Plains\n36 Savannah Lions\n", deckName: "owner" });
await a.next("gameStarted", 60000);
await a.until(() => new Set([...spells.values()].map((c) => casters.get(c.name))).size > 1 && spells.size >= 6 || a.all.some((m) => m.type === "gameOver"), "six spells", 60000).catch(() => {});
a.stopped = true;
const names = new Map(a.game.players.map((p) => [p.id, p.name]));
let wrong = 0;
for (const [id, c] of spells) {
  const said = casters.get(c.name);
  const shown = [...new Set(seen.get(id).map((x) => names.get(x)))];
  if (process.env.SHOW) console.log(id.slice(0, 3), c.name, "log:", said, "shown:", shown);
  if (shown.length !== 1 || (!said || shown[0] !== said)) wrong++;
}
check(spells.size > 0 && wrong === 0, `every spell shows its real owner (${spells.size} spells, ${wrong} wrong)`);
a.send({ type: "leaveGame" });
a.close();
done();
