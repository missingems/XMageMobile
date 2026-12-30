import { player, check, done, basicAuto, unique, PASSWORD, sleep } from "./lib.mjs";

const DECKS = [
  "Commander/Commander 2013/Nature of the Beast .dck",
  "Commander/Commander 2013/Evasive Maneuvers.dck",
  "Commander/Commander 2015/Call the Spirits (WB).dck",
  "Commander/Commander 2020/Arcane Maelstrom.dck",
];
const players = [];
for (const name of ["Ada", "Bob", "Cyn", "Dee"]) players.push(await player(name));
const [a, b, c, d] = players;
for (const p of players) await p.connect();
for (const p of players) p.send({ type: "setStops", yours: ["main1"], theirs: [], stack: false });

check(a.status.gameTypes.some((t) => t.name === "Commander Free For All" && t.commander && t.maxPlayers >= 4), "status lists the commander game type");

a.send({ type: "createTable", gameType: "Commander Free For All", seats: 4, deck: DECKS[0], name: unique("edh"), password: PASSWORD });
const waiting = await a.next("tableWaiting");
check(waiting.table.commander === true && waiting.table.seats.length === 4, "waiting room has 4 seats", waiting.table.gameType);

const listed = b.wait((m) => m.type === "tables" && m.tables.some((t) => t.id === waiting.table.id && t.seats.length === 4 && t.commander), "table listed", 20000).then(() => true, () => false);
b.send({ type: "watchTables", on: true });
check(await listed, "4 seat table is listed");
b.send({ type: "watchTables", on: false });

const started = players.map((p) => p.next("gameStarted", 90000));
for (let i = 1; i < 4; i++) players[i].send({ type: "joinTable", tableId: waiting.table.id, deck: DECKS[i], password: PASSWORD });
await Promise.all(started);
check(true, "4 player game started");

const seen = { defenders: new Map(), casts: 0, damage: null, stack: null, identity: false };
let rotate = 0;
for (const p of players) {
  const base = basicAuto();
  p.setAuto((prompt, self) => {
    if (process.env.DEBUG && (prompt.mode === "attack" || /attack/i.test(prompt.message))) console.log("    attack?", self.name, prompt.kind, prompt.message, prompt.specialLabel ?? "", self.me().battlefield.filter((x) => x.choosable).map((x) => x.name).join());
    const g = self.game;
    const me = self.me();
    if (prompt.mode === "attack") {
      const attacking = new Set(g.combat.flatMap((x) => x.attackerIds));
      const next = me.battlefield.find((x) => x.choosable && !x.tapped && !attacking.has(x.id));
      if (next) {
        self.picked = self.picked ?? new Set();
        if (!self.picked.has(g.turn + next.id)) {
          self.picked.add(g.turn + next.id);
          return self.pick(next.id);
        }
      }
      return self.pass();
    }
    if (prompt.mode === "block") return self.pass();
    if (prompt.kind === "target" && /attack|defend|player or planeswalker/i.test(prompt.message)) {
      const foes = self.opponents().filter((o) => !o.hasLeft && prompt.targetIds.includes(o.id));
      if (foes.length) return self.pick(foes[rotate++ % foes.length].id);
    }
    if (prompt.kind === "ask" && /command/i.test(prompt.message)) return self.answer({ type: "respondBoolean", value: true });
    return base(prompt, self);
  });
}

function observe() {
  for (const p of players) {
    const g = p.game;
    if (!g) continue;
    for (const s of g.stack) if (!seen.stack && s.controllerId && s.sourceId) seen.stack = s;
    for (const x of g.combat) if (x.defenderId) seen.defenders.set(x.defenderId, x.defenderName);
    for (const q of g.players) {
      for (const cmd of q.commanders) {
        seen.casts = Math.max(seen.casts, cmd.casts);
        if (cmd.damage.length) seen.damage = { commander: cmd.name, damage: cmd.damage, casts: cmd.casts, tax: cmd.tax };
      }
      if (q.battlefield.some((x) => x.colorIdentity?.length)) seen.identity = true;
    }
  }
}
const timer = setInterval(observe, 100);

const commanders = () => a.game?.players.map((q) => q.commanders) ?? [];
const loaded = () => commanders().length === 4 && commanders().every((list) => list.length >= 1);
try {
  await a.until(loaded, "every player shows a commander", 30000);
} catch (e) {
  console.log(e.message);
}
check(loaded(), "each player has a commander entry", commanders().map((l) => l.map((x) => x.name)));
check(a.game?.commander === true, "game state says commander");
check(a.game?.players.every((q) => q.life === 40), "life starts at 40");

const deadline = Date.now() + Number(process.env.MINUTES ?? 8) * 60000;
let report = 0;
while (Date.now() < deadline && !(seen.casts >= 1 && seen.damage && seen.defenders.size >= 2)) {
  await sleep(500);
  if (Date.now() - report > 20000) {
    report = Date.now();
    console.log("  turn", a.game?.turn, "step", a.game?.step, "casts", seen.casts, "defenders", seen.defenders.size, "damage", !!seen.damage, "life", a.game?.players.map((q) => q.life).join("/"), "hand", a.game?.players.map((q) => q.handCount).join("/"));
    if (process.env.DEBUG) for (const p of players) console.log("   ", p.name, p.promptSeq, p.prompt ? `${p.prompt.kind} ${p.prompt.message}` : "-", p.all.filter((m) => m.type === "error").slice(-1).map((m) => m.text).join(""));
  }
  if (a.all.some((m) => m.type === "gameEnd")) break;
}
check(seen.casts >= 1, "a commander was cast and counted", seen.casts);
check(!!seen.damage, "commander damage shows", seen.damage);
check(seen.defenders.size >= 2, "two different players were attacked", [...seen.defenders.values()]);
check(!!seen.stack, "stack items carry controllerId and sourceId", seen.stack && { name: seen.stack.name, controllerId: seen.stack.controllerId, sourceId: seen.stack.sourceId });
check(seen.identity, "cards carry colorIdentity");

const turnBefore = a.game.turn;
const deeId = d.me().id;
d.stopped = true;
d.send({ type: "leaveGame" });
try {
  await a.until(() => a.game.players.find((q) => q.id === deeId)?.hasLeft && a.game.turn >= turnBefore + 1, "game continues after a player leaves", 90000);
  check(true, "game continues after one player leaves with leaveGame", { turnBefore, turnNow: a.game.turn });
} catch (e) {
  check(false, "game continues after one player leaves with leaveGame", { error: e.message, left: a.game.players.map((q) => [q.name, q.hasLeft]), turn: a.game.turn });
}
check(!a.all.some((m) => m.type === "gameEnd"), "game not over for the others");

const cynId = c.me().id;
c.stopped = true;
c.answer({ type: "playerAction", action: "CONCEDE" });
try {
  await a.until(() => a.game.players.find((q) => q.id === cynId)?.hasLeft, "concede via playerAction", 60000);
  check(true, "playerAction CONCEDE removes the player and the game continues");
} catch (e) {
  check(false, "playerAction CONCEDE removes the player", e.message);
}
await sleep(3000);
check(!a.all.some((m) => m.type === "gameEnd"), "two player endgame still running");

const ended = a.next("gameEnd", 60000);
b.stopped = true;
b.send({ type: "leaveGame" });
try {
  const end = await ended;
  check(end.won === true, "last player standing wins", end.gameInfo);
} catch (e) {
  check(false, "last player standing wins", e.message);
}
clearInterval(timer);
for (const p of players) {
  p.stopped = true;
  p.send({ type: "disconnect" });
}
await sleep(1000);
players.forEach((p) => p.close());
done();
