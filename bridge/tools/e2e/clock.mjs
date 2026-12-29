import { player, check, done, unique, PASSWORD, sleep } from "./lib.mjs";

const DECK = process.env.DECK ?? "AI/White Honor.dck";
const a = await player("Ada");
const b = await player("Bob");
await a.connect();
await b.connect();

a.send({ type: "createTable", deck: DECK, name: unique("clock"), password: PASSWORD, rated: true, minutes: 27 });
const waiting = await a.next("tableWaiting");
check(waiting.table.rated === true, "table is ranked");
check(/Time:\s*30\s*m/.test(waiting.table.info), "27 minutes becomes the next limit, 30", waiting.table.info);

const started = [a.next("gameStarted", 60000), b.next("gameStarted", 60000)];
b.send({ type: "joinTable", tableId: waiting.table.id, deck: DECK, password: PASSWORD });
await Promise.all(started);
await a.next("prompt", 30000).catch(() => null);
const clocks = () => a.game.players.map((p) => ({ name: p.name, left: p.secondsLeft, buffer: p.bufferLeft, active: p.timerActive }));
const first = clocks();
check(first.every((c) => c.left > 1700 && c.left <= 1800), "both clocks start near 30 minutes", first);
await sleep(4000);
const chooser = a.prompt ? a : b;
if (chooser.prompt.kind === "ask") chooser.send({ type: "respondBoolean", value: false });
else chooser.pick(a.game.players[0].id);
await sleep(1500);
const second = clocks();
check(second.some((c, i) => c.left <= first[i].left - 3), "the thinking player's clock ran down", second);
check(second.filter((c) => c.active).length <= 1, "at most one clock runs", second.map((c) => c.active));
a.send({ type: "playerAction", action: "CONCEDE" });
const over = () => b.all.find((m) => m.type === "gameEnd");
let end = await b.until(over, "gameEnd", 4000).catch(() => null);
if (!end) {
  b.pass();
  end = await b.until(over, "gameEnd after one answer", 8000).catch(() => null);
}
check(end?.won === true, "the other player wins", end?.matchInfo);
await sleep(2500);
a.send({ type: "leaveGame" });
a.send({ type: "watchTables", on: true });
const lobby = await a.wait((m) => m.type === "tables" && m.players?.length >= 2, "ratings", 20000).catch(() => null);
const [winner, loser] = [b, a].map((p) => lobby?.players.find((r) => r.name === p.game.players.find((x) => x.isYou).name)?.rating);
check(winner > loser, "a ranked match moves both ratings", lobby?.players);
done();
