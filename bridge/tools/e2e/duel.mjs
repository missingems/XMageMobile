import { player, check, done, basicAuto, unique, PASSWORD, sleep } from "./lib.mjs";

const DECK = process.env.DECK ?? "AI/White Honor.dck";
const a = await player("Ada");
const b = await player("Bob");
await a.connect();
await b.connect();

a.send({ type: "createTable", deck: DECK, name: unique("duel"), password: PASSWORD });
const waiting = await a.next("tableWaiting");
const started = [a.next("gameStarted", 60000), b.next("gameStarted", 60000)];
b.send({ type: "joinTable", tableId: waiting.table.id, deck: DECK, password: PASSWORD });
await Promise.all(started);
check(true, "game started for both");

let attackUndone = false;
let blockUndone = false;
let attacked = false;
let blocked = false;
const base = basicAuto();

const driver = (p, self) => {
  const g = self.game;
  const me = self.me();
  if (p.kind === "select" && /attackers/i.test(p.message)) {
    const attacking = new Set(g.combat.flatMap((c) => c.attackerIds));
    const ready = me.battlefield.filter((c) => c.choosable && !c.tapped);
    const mine = me.battlefield.filter((c) => attacking.has(c.id));
    if (mine.length && !attackUndone) {
      attackUndone = "pending";
      self.undoneId = mine[0].id;
      return self.pick(mine[0].id);
    }
    if (attackUndone === "pending") {
      check(!attacking.has(self.undoneId), "clicking an attacker again removes it (undo)", p.specialLabel ?? null);
      attackUndone = true;
      return self.pick(self.undoneId);
    }
    const next = ready.find((c) => !attacking.has(c.id));
    if (next) return self.pick(next.id);
    if (mine.length) attacked = true;
    return self.pass();
  }
  if (p.kind === "select" && /blockers/i.test(p.message)) {
    const blocking = g.combat.flatMap((c) => c.blockerIds);
    const free = me.battlefield.find((c) => c.choosable && !c.tapped && !blocking.includes(c.id));
    if (blocking.length && !blockUndone) {
      blockUndone = "pending";
      self.undoneBlock = blocking[0];
      return self.pick(blocking[0]);
    }
    if (blockUndone === "pending") {
      check(!blocking.includes(self.undoneBlock), "clicking a blocker again removes it (undo)");
      blockUndone = true;
    }
    if (blocking.length) {
      blocked = true;
      return self.pass();
    }
    if (free) {
      self.blockingWith = free.id;
      return self.pick(free.id);
    }
    return self.pass();
  }
  if (p.kind === "target" && /attack|block/i.test(p.message) && p.targetIds?.length) return self.pick(p.targetIds[0]);
  return base(p, self);
};

a.setAuto(driver);
b.setAuto(driver);

try {
  await a.until(() => attacked && blocked && attackUndone === true && blockUndone === true, "attack and block with undo", 120000);
} catch (e) {
  console.log(e.message, { attacked, blocked, attackUndone, blockUndone, turn: a.game?.turn });
}
check(attacked, "attack declared");
check(blocked, "block declared");
a.stopped = b.stopped = true;
a.send({ type: "leaveGame" });
const over = () => b.all.some((m) => m.type === "gameEnd");
let ended = await b.until(over, "gameEnd", 4000).catch(() => false);
if (!ended) {
  b.pass();
  ended = await b.until(over, "gameEnd after one answer", 8000).catch(() => false);
}
check(ended, "opponent gets gameEnd after concede, at the latest once they answer an open question");
b.send({ type: "leaveGame" });
await sleep(500);
a.close();
b.close();
done();
