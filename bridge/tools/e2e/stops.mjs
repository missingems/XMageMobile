import { player, check, done, basicAuto, unique, PASSWORD, sleep } from "./lib.mjs";

const a = await player("Ada");
const b = await player("Bob");
await a.connect();
await b.connect();
a.send({ type: "setStops", yours: ["main1"], theirs: [] });
b.send({ type: "setStops", yours: ["main1"], theirs: [] });
a.send({ type: "createTable", deck: "AI/White Honor.dck", name: unique("st"), password: PASSWORD });
const waiting = await a.next("tableWaiting");
const started = [a.next("gameStarted", 60000), b.next("gameStarted", 60000)];
b.send({ type: "joinTable", tableId: waiting.table.id, deck: "AI/White Honor.dck", password: PASSWORD });
await Promise.all(started);

const stops = [];
const auto = basicAuto({ cast: false });
for (const p of [a, b]) {
  p.setAuto((prompt, self) => {
    if (prompt.mode === "priority" && self === a) stops.push({ turn: self.game.turn, step: self.game.step, mine: self.game.activePlayerId === self.me().id });
    return auto(prompt, self);
  });
}
const stepsSince = (from) => [...new Set(stops.filter((s) => s.turn >= from).map((s) => `${s.mine ? "yours" : "theirs"}:${s.step}`))].sort();

await a.until(() => a.game?.turn >= 6, "turn 6", 120000);
const quiet = stepsSince(2).filter((s) => !/DECLARE_(ATTACKERS|BLOCKERS)/.test(s));
check(quiet.length === 1 && quiet[0] === "yours:PRECOMBAT_MAIN", "only your first main phase stops, outside combat", stepsSince(2));

a.send({ type: "setStops", yours: ["upkeep", "main1", "main2"], theirs: ["upkeep", "endOfTurn"] });
const from = a.game.turn + 1;
await a.until(() => a.game.turn >= from + 4, "four more turns", 120000);
const loud = stepsSince(from);
check(["yours:UPKEEP", "yours:PRECOMBAT_MAIN", "yours:POSTCOMBAT_MAIN", "theirs:UPKEEP", "theirs:END_TURN"].every((s) => loud.includes(s)), "new stops apply to the running game", loud);
check(!loud.includes("theirs:PRECOMBAT_MAIN"), "unset steps stay quiet", loud);
a.stopped = b.stopped = true;
a.send({ type: "disconnect" });
b.send({ type: "disconnect" });
await sleep(1000);
a.close();
b.close();
done();
