import { player, check, done, basicAuto, unique, Player, PASSWORD, SERVER, PORT, sleep } from "./lib.mjs";

const DECK = "AI/White Honor.dck";
let a = await player("Ada");
const b = await player("Bob");
await a.connect();
await b.connect();
a.send({ type: "createTable", deck: DECK, name: unique("rc"), password: PASSWORD });
const waiting = await a.next("tableWaiting");

let mark = a.all.length;
a.send({ type: "reconnect" });
await a.wait((m) => m.type === "status" && m.state === "connected", "reconnected in waiting room", 60000);
await sleep(3000);
check(a.since(mark, "status").map((m) => m.state).join() === "reconnecting,connected", "waiting room: reconnecting then connected", a.since(mark, "status").map((m) => m.state));
check(a.since(mark, "tableWaiting").some((m) => m.table.id === waiting.table.id) && !a.since(mark, "tableClosed").length, "waiting table survives a reconnect");

const started = [a.next("gameStarted", 60000), b.next("gameStarted", 60000)];
b.send({ type: "joinTable", tableId: waiting.table.id, deck: DECK, password: PASSWORD });
await Promise.all(started);
const starter = basicAuto();
b.setAuto(starter);
a.setAuto((p, self) => (p.kind === "select" ? undefined : starter(p, self)));
await a.until(() => a.prompt?.kind === "select" && a.game, "priority", 90000);
a.auto = null;
await sleep(1000);

const snapshot = () => ({ gameId: a.prompt.gameId, message: a.prompt.message, turn: a.game.turn, step: a.game.step, hand: a.game.hand.map((c) => c.id).sort().join() });
const same = (x, y) => JSON.stringify(x) === JSON.stringify(y);

async function cycle(label, trigger) {
  const before = snapshot();
  mark = a.all.length;
  a.prompt = null;
  trigger();
  try {
    await a.until(() => a.since(mark, "status").some((m) => m.state === "connected") && a.since(mark, "prompt").length && a.since(mark, "game").length, label, 60000);
  } catch (e) {
    check(false, label, { e: e.message, got: a.since(mark).map((m) => m.type + (m.state ? ":" + m.state : "")) });
    return;
  }
  await sleep(3000);
  const states = a.since(mark, "status").map((m) => m.state).filter((s) => typeof s === "string");
  check(states[0] === "reconnecting" && states.at(-1) === "connected", `${label}: status reconnecting then connected`, states);
  check(same(before, snapshot()), `${label}: same game and same prompt`, { before: { ...before, hand: undefined }, after: { ...snapshot(), hand: undefined } });
  check(!a.since(mark, "gameStarted").length, `${label}: no second gameStarted`);
}

await cycle("reconnect message", () => a.send({ type: "reconnect" }));
await cycle("connection lost and noticed by the bridge", () => a.send({ type: "debugDrop" }));
await cycle("second reconnect message", () => a.send({ type: "reconnect" }));
await cycle("connect again with the same name", () => a.send({ type: "connect", server: SERVER, port: PORT, username: a.name }));

mark = a.all.length;
const chatted = b.wait((m) => m.type === "chat" && m.channel === "game" && m.text === "back again", "chat after reconnect", 15000).then(() => true, () => false);
a.send({ type: "chatSend", channel: "game", text: "back again" });
check(await chatted, "game chat still works after reconnecting");

const name = a.name;
a.ws.close();
await sleep(4000);
check(!b.all.some((m) => m.type === "gameEnd"), "game survives the app socket closing");
const again = new Player(name);
await again.open();
mark = 0;
again.send({ type: "reconnect", username: name, server: SERVER, port: PORT, resumeToken: a.status.resumeToken });
try {
  await again.until(() => again.game && again.prompt && again.gameId, "replayed state", 20000);
  check(again.game.gameId === b.game.gameId && again.prompt.kind === "select", "new app socket gets the same game and prompt back", again.prompt.message);
} catch (e) {
  check(false, "new app socket resumes", { e: e.message, got: again.all.map((m) => m.type) });
}
a = again;
const turn = b.game.turn;
a.pass();
a.setAuto(basicAuto());
b.setAuto(basicAuto());
await b.until(() => b.game.turn >= turn + 2, "game moves on", 90000).then(() => check(true, "game keeps going after all of it"), (e) => check(false, "game keeps going", e.message));
a.stopped = b.stopped = true;
a.send({ type: "disconnect" });
b.send({ type: "disconnect" });
await sleep(1000);
a.close();
b.close();
done();
