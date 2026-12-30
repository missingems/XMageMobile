import os from "node:os";
import { player, check, done, basicAuto, unique, Player, PASSWORD, SERVER, PORT, BRIDGE, sleep } from "./lib.mjs";

const DECK = "AI/White Honor.dck";
let a = await player("Ada");
const b = await player("Bob");
await a.connect();
await b.connect();
const token = a.status.resumeToken;
check(/^[0-9a-f]{64}$/.test(token ?? ""), "status carries a resume token");

const lan = Object.values(os.networkInterfaces()).flat().find((i) => i && i.family === "IPv4" && !i.internal);
if (lan) {
  const url = BRIDGE.replace("127.0.0.1", lan.address);
  const reached = await new Player("x", url).open().then((p) => (p.close(), true), () => false);
  check(!reached, "bridge is not reachable from the LAN by default");
}

a.send({ type: "createTable", deck: DECK, name: unique("safe"), password: PASSWORD });
const waiting = await a.next("tableWaiting");
const started = [a.next("gameStarted", 60000), b.next("gameStarted", 60000)];
b.send({ type: "joinTable", tableId: waiting.table.id, deck: DECK, password: PASSWORD });
const [first] = await Promise.all(started);
check(first.online === true, "gameStarted says the match is online");
const starter = basicAuto();
b.setAuto(starter);
a.setAuto((p, self) => (p.kind === "select" ? undefined : starter(p, self)));
await a.until(() => a.prompt?.kind === "select" && a.game, "priority", 90000);
a.auto = null;
await sleep(1000);
check(a.game.stack.length === 0, "stack is empty at the test prompt");
const message = a.prompt.message;
for (const action of ["PASS_PRIORITY_CANCEL_ALL_ACTIONS", "UNDO", "PASS_PRIORITY_UNTIL_STACK_RESOLVED"]) {
  a.send({ type: "playerAction", action });
}
await sleep(2000);

const name = a.name;
a.ws.close();
await sleep(2000);
let again = new Player(name);
await again.open();
again.send({ type: "reconnect", username: name, server: SERVER, port: PORT, resumeToken: token });
const replayed = await again.until(() => again.prompt && again.game, "replay", 15000).then(() => true, () => false);
check(replayed && again.prompt.message === message, "the prompt survives actions that do not pass", again.prompt?.message);
check(again.all.some((m) => m.type === "status" && m.resumed === true), "replayed status says resumed");
a = again;

a.send({ type: "leaveGame" });
await sleep(700);
let mark = a.all.length;
await sleep(5000);
const late = a.since(mark, "game").length + a.since(mark, "prompt").length;
check(late === 0, "nothing from the left game arrives", { late });

a.send({ type: "createTable", deck: DECK, name: unique("safe"), password: PASSWORD });
await a.next("tableWaiting");
a.ws.close();
await sleep(2000);
const stranger = new Player(name);
await stranger.open();
stranger.send({ type: "connect", username: name, server: SERVER, port: PORT, resumeToken: "0".repeat(64) });
const status = await stranger.wait((m) => m.type === "status" && m.state !== "connecting", "status", 30000);
await sleep(1500);
check(status.resumed === false && status.resumeToken !== token, "a wrong token does not resume the parked session", status.state);
check(!stranger.all.some((m) => m.type === "tableWaiting"), "a wrong token does not see the parked table");

b.auto = null;
stranger.send({ type: "disconnect" });
b.send({ type: "disconnect" });
await sleep(1000);
stranger.close();
b.close();
done();
