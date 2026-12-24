export const BRIDGE = process.env.BRIDGE_URL ?? "ws://127.0.0.1:8871/ws";
export const SERVER = process.env.XMAGE_SERVER ?? "127.0.0.1";
export const PORT = Number(process.env.XMAGE_PORT ?? 17171);
export const PASSWORD = "pw" + Math.floor(Math.random() * 1e9);
export const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
export const unique = (prefix) => prefix + Math.floor(Math.random() * 9000 + 1000);

let failures = 0;
export function check(ok, label, extra) {
  if (!ok) failures++;
  console.log(`${ok ? "PASS" : "FAIL"} ${label}${extra === undefined ? "" : "  " + (typeof extra === "string" ? extra : JSON.stringify(extra))}`);
  return ok;
}
export function done() {
  console.log(failures ? `${failures} FAILED` : "ALL PASSED");
  process.exit(failures ? 1 : 0);
}

export class Player {
  constructor(name, url = BRIDGE) {
    this.name = name;
    this.url = url;
    this.all = [];
    this.waiters = [];
    this.game = null;
    this.prompt = null;
    this.promptSeq = 0;
    this.log = [];
    this.auto = null;
    this.stopped = false;
  }

  open() {
    return new Promise((resolve, reject) => {
      this.ws = new WebSocket(this.url);
      this.ws.onopen = () => resolve(this);
      this.ws.onerror = (e) => reject(new Error(e.message));
      this.ws.onmessage = (event) => this.receive(JSON.parse(event.data));
    });
  }

  receive(m) {
    this.all.push(m);
    if (process.env.TRACE && m.type !== "game" && m.type !== "tables") console.log(this.name, "<", JSON.stringify(m).slice(0, 300));
    if (m.type === "game") this.game = m.state;
    if (m.type === "gameStarted") this.gameId = m.gameId;
    if (m.type === "log") this.log.push(m.text);
    if (m.type === "error") console.log(this.name, "ERROR", m.text);
    if (m.type === "prompt") {
      this.prompt = m.prompt;
      this.promptSeq++;
      if (this.auto) setTimeout(() => this.autoAnswer(m.prompt, this.promptSeq), 60);
    }
    for (const w of [...this.waiters]) {
      if (w.test(m)) {
        this.waiters.splice(this.waiters.indexOf(w), 1);
        w.resolve(m);
      }
    }
  }

  autoAnswer(p, seq) {
    if (this.stopped || seq !== this.promptSeq || this.ws.readyState !== 1) return;
    this.auto?.(p, this);
  }

  setAuto(fn) {
    this.auto = fn;
    if (fn && this.prompt) {
      const seq = this.promptSeq;
      const prompt = this.prompt;
      setTimeout(() => this.autoAnswer(prompt, seq), 60);
    }
  }

  send(o) {
    if (process.env.TRACE) console.log(this.name, ">", JSON.stringify(o).slice(0, 200));
    this.ws.send(JSON.stringify(o));
  }

  answer(o) {
    this.prompt = null;
    this.send(o);
  }

  pass() {
    this.answer({ type: "respondBoolean", value: false });
  }
  pick(id) {
    this.answer({ type: "respondUUID", id });
  }

  wait(test, label = "message", ms = 30000) {
    return new Promise((resolve, reject) => {
      const w = { test, resolve: (m) => { clearTimeout(timer); resolve(m); } };
      const timer = setTimeout(() => {
        this.waiters.splice(this.waiters.indexOf(w), 1);
        reject(new Error(`${this.name}: timed out waiting for ${label}`));
      }, ms);
      this.waiters.push(w);
    });
  }

  next(type, ms, label = type) {
    return this.wait((m) => m.type === type, label, ms);
  }

  since(mark, type) {
    return this.all.slice(mark).filter((m) => m.type === type);
  }

  async until(predicate, label, ms = 60000) {
    const end = Date.now() + ms;
    while (Date.now() < end) {
      const value = predicate();
      if (value) return value;
      await sleep(100);
    }
    throw new Error(`${this.name}: timed out waiting until ${label}`);
  }

  async connect(server = SERVER, port = PORT) {
    const ready = this.wait((m) => m.type === "status" && (m.state === "connected" || m.state === "error"), "connected", 60000);
    this.send({ type: "connect", server, port, username: this.name });
    const status = await ready;
    if (status.state !== "connected") throw new Error(`${this.name}: ${status.message}`);
    this.status = status;
    return status;
  }

  me() {
    return this.game?.players.find((p) => p.isYou);
  }
  opponents() {
    return this.game?.players.filter((p) => !p.isYou) ?? [];
  }
  close() {
    this.stopped = true;
    this.ws.close();
  }
}

export async function player(prefix, url) {
  const p = new Player(unique(prefix), url);
  await p.open();
  return p;
}

export function basicAuto({ attack = false, block = false, cast = true, keep = true } = {}) {
  const failed = new Set();
  let casting = null;
  const tapped = new Set();
  return (p, self) => {
    const g = self.game;
    const me = self.me();
    if (p.kind === "select") {
      const mode = p.mode ?? (/attackers/i.test(p.message) ? "attack" : /blockers/i.test(p.message) ? "block" : "priority");
      if (mode === "priority") {
        const land = g.hand.find((c) => c.playable && c.types.includes("LAND") || (c.playable && c.types.includes("Land")));
        if (land) return self.pick(land.id);
        if (cast && g.activePlayerId === me.id && g.stack.length === 0) {
          const key = (c) => g.turn + ":" + c.id;
          const commander = me.command?.find((c) => c.playable && !failed.has(key(c)));
          const spell = commander ?? g.hand.find((c) => c.playable && !failed.has(key(c)) && c.types.some((t) => /creature/i.test(t)));
          if (spell) {
            casting = key(spell);
            tapped.clear();
            return self.pick(spell.id);
          }
        }
        return self.pass();
      }
      if (mode === "attack" && attack) {
        const attackers = new Set(g.combat.flatMap((c) => c.attackerIds));
        const ready = me.battlefield.find((c) => c.choosable && !c.tapped && !attackers.has(c.id));
        if (ready) return self.pick(ready.id);
      }
      return self.pass();
    }
    if (p.kind === "mana") {
      const source = me.battlefield.find((c) => !c.tapped && c.playable && !tapped.has(c.id));
      if (source) {
        tapped.add(source.id);
        return self.pick(source.id);
      }
      const color = Object.entries(me.manaPool).find(([, n]) => n > 0)?.[0];
      if (color && !tapped.has("pool" + color)) {
        tapped.add("pool" + color);
        return self.answer({ type: "respondManaType", manaType: color });
      }
      failed.add(casting);
      return self.pass();
    }
    if (p.kind === "ask") return self.answer({ type: "respondBoolean", value: /pass anyway/i.test(p.message) || (!keep && /mulligan/i.test(p.message)) });
    if (p.kind === "target") {
      if (p.cards?.length && p.required) return self.pick(p.cards[0].id);
      if (p.targetIds?.length) {
        const foe = self.opponents().find((o) => p.targetIds.includes(o.id) && !o.hasLeft);
        return self.pick(foe?.id ?? p.targetIds[0]);
      }
      return self.pass();
    }
    if (p.kind === "choice") return self.answer({ type: "respondString", value: p.choices[0].id });
    if (p.kind === "ability") return self.pick(p.choices[0].id);
    if (p.kind === "amount") return self.answer({ type: "respondInteger", value: p.min });
    if (p.kind === "multiAmount") return self.answer({ type: "respondString", value: p.rows.map((r) => r.value).join(" ") });
    if (p.kind === "pile") return self.answer({ type: "respondBoolean", value: true });
    return self.pass();
  };
}
