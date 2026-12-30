import { player, check, done, sleep } from "./lib.mjs";

const a = await player("Ada");
await a.connect();
const problems = () => a.next("deckProblems", 20000);

let p = problems();
a.send({ type: "startAIGame", deckText: "4 Lightning Bolt\n20 Mountain\n2 Not A Real Card (XYZ) 12\njust some words\n", deckName: "bad" });
const bad = await p;
check(bad.problems.length === 2 && bad.problems.every((x) => x.line && x.reason), "bad lines are reported per line", bad.problems);
check(!a.all.some((m) => m.type === "tableReady"), "no game with a bad deck");

p = problems();
a.send({ type: "startAIGame", gameType: "Commander Two Player Duel", deckText: "99 Mountain" });
check((await p).problems[0].reason.includes("commander"), "commander game needs a commander");

const commanderDeck = `About
Name Krenko Test

Commander
1 Krenko, Mob Boss (DDN) 1

Deck
1x Sol Ring (C21) 263 *F*
1 Arcane Signet (ZZZ) 999
1x Goblin Chieftain (m12) 134 [Creature] ^Have,#37d67a^
1 Skirk Prospector
SB: 0
// a comment
# another
1 Fire // Ice
96 Mountain
`.replace("SB: 0\n", "").replace("1 Fire // Ice\n", "").replace("96 Mountain", "95 Mountain");
a.send({ type: "startAIGame", gameType: "Commander Two Player Duel", deckText: commanderDeck });
const ready = await a.wait((m) => m.type === "tableReady" || m.type === "deckProblems" || m.type === "error", "table", 60000);
check(ready.type === "tableReady" && ready.deck === "Krenko Test", "text commander deck starts", ready);
await a.next("gameStarted", 60000);
await a.until(() => a.game?.players.every((q) => q.commanders.length), "commanders");
check(a.me().commanders[0].name === "Krenko, Mob Boss", "commander came from the Commander section", a.me().commanders);
check(a.me().libraryCount + a.me().handCount === 99, "99 cards in library and hand", a.me().libraryCount + a.me().handCount);
a.send({ type: "leaveGame" });
await sleep(1500);

const dck = "NAME:Mixed\n20 [DOM:262] Mountain\n20 [NOPE:1] Mountain\n4 Lightning Bolt\n4x Goblin Guide\n4 Delver of Secrets // Insectile Aberration\n4 Lim-Dul's Vault\n4 Fire/Ice\n\n2 Shock\n";
const mark = a.all.length;
a.send({ type: "startAIGame", deckText: dck });
const second = await a.wait((m) => m.type === "tableReady" || m.type === "deckProblems" || m.type === "error", "table", 60000);
check(second.type === "tableReady" && second.deck === "Mixed", "xmage, plain, double faced, accented and split lines load", second);
await a.wait((m) => m.type === "game", "game", 60000);
await a.until(() => a.since(mark, "game").length > 0, "state");
check(a.me().libraryCount + a.me().handCount === 60, "60 card main deck, trailing block is the sideboard", a.me().libraryCount + a.me().handCount);
a.send({ type: "leaveGame" });
await sleep(1500);

p = problems();
a.send({ type: "createTable", deckType: "Variant Magic - Commander", gameType: "Commander Free For All", seats: 3, deckText: "Commander\n1 Krenko, Mob Boss\nDeck\n10 Mountain", password: "x" + Math.random() });
const illegal = await p;
check(illegal.problems.length > 0, "server deck validation errors come back as deckProblems", illegal.problems.slice(0, 3));
await sleep(1500);
a.send({ type: "disconnect" });
await sleep(500);
a.close();
done();
