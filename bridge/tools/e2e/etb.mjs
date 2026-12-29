import { player, check, done, basicAuto } from "./lib.mjs";

const a = await player("Ada");
await a.connect();
const seen = [];
const base = basicAuto();
a.setAuto((p, self) => {
  if (p.kind === "target" && self.game.players.some((x) => x.battlefield.some((c) => p.targetIds?.includes(c.id)))) {
    seen.push({ p, stack: self.game.stack });
  }
  return base(p, self);
});
a.send({ type: "startAIGame", deckText: "30 Island\n30 Man-o'-War\n", deckName: "etb" });
await a.next("gameStarted", 60000);
await a.until(() => seen.length, "a target for an enter ability", 80000);
a.stopped = true;
const { p, stack } = seen[0];
if (process.env.SHOW) console.log(JSON.stringify(p, null, 1), JSON.stringify(stack, null, 1));
check(stack.some((c) => c.sourceId !== c.id && c.sourceName === "Man-o'-War"), "the enter ability is on the stack while its target is chosen");
a.send({ type: "leaveGame" });
a.close();
done();
