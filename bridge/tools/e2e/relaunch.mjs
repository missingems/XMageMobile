import { spawn } from "node:child_process";
import { fileURLToPath } from "node:url";
import { player, check, done, basicAuto, unique, Player, PASSWORD, SERVER, PORT, sleep } from "./lib.mjs";

const ROOT = fileURLToPath(new URL("../../..", import.meta.url));
const PORT_B = 8873;
const URL_B = `ws://127.0.0.1:${PORT_B}/ws`;
const DECK = "AI/White Honor.dck";

async function startBridge() {
  const child = spawn(`${ROOT}bridge/build/install/xmage-bridge/bin/xmage-bridge`,
    ["--port", String(PORT_B), "--decks", `${ROOT}vendor/xmage/xmage/mage-client/sample-decks`], { stdio: "ignore" });
  for (let i = 0; i < 100; i++) {
    const probe = new Player("x", URL_B);
    if (await probe.open().then(() => true, () => false)) {
      probe.close();
      return child;
    }
    await sleep(200);
  }
  child.kill();
  throw new Error("bridge did not start");
}

let bridge = await startBridge();
try {
  let a = await player("Ada", URL_B);
  const b = await player("Bob");
  await a.connect();
  await b.connect();
  a.send({ type: "createTable", deck: DECK, name: unique("relaunch"), bestOf: 3, password: PASSWORD });
  const waiting = await a.next("tableWaiting");
  const started = [a.next("gameStarted", 60000), b.next("gameStarted", 60000)];
  b.send({ type: "joinTable", tableId: waiting.table.id, deck: DECK, password: PASSWORD });
  await Promise.all(started);
  a.setAuto(basicAuto());
  b.setAuto(basicAuto());
  await a.until(() => a.game?.turn >= 2, "turn 2", 90000);
  const boards = [a.next("sideboard", 60000), b.next("sideboard", 60000)];
  b.send({ type: "playerAction", action: "CONCEDE" });
  const [before] = await Promise.all(boards);
  a.auto = b.auto = null;

  const name = a.name;
  const sessionId = a.status.sessionId;
  a.stopped = true;
  const gone = new Promise((r) => bridge.once("exit", r));
  bridge.kill("SIGKILL");
  await gone;
  bridge = await startBridge();
  a = new Player(name, URL_B);
  await a.open();
  const offered = a.next("sideboard", 40000).catch(() => null);
  a.send({ type: "connect", server: SERVER, port: PORT, username: name, restoreSessionId: sessionId });
  const after = await offered;
  const total = (cards) => cards.reduce((n, c) => n + c.count, 0);
  check(!!after, "a new bridge process still offers sideboarding", a.all.map((m) => m.type + (m.state ? ":" + m.state : "")));
  if (after) {
    check(total(after.main) === total(before.main) && total(after.sideboard) === total(before.sideboard), "with the same deck",
      { before: total(before.main), after: total(after.main) });
    const next = [a.next("gameStarted", 90000), b.next("gameStarted", 90000)];
    a.send({ type: "submitDeck", main: after.main, sideboard: after.sideboard });
    b.send({ type: "submitDeck", main: before.main, sideboard: before.sideboard });
    const [second] = await Promise.all(next);
    check(second.online === undefined, "the next game starts, with no guess about whether it is online", second.online);
  }
  a.send({ type: "leaveGame" });
  await sleep(500);
  a.send({ type: "disconnect" });
  b.send({ type: "disconnect" });
  await sleep(1000);
  a.close();
  b.close();
} finally {
  bridge.kill();
}
done();
