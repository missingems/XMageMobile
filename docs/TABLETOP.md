# Tabletop: the 3D rebuild

The game is a **physical toy on a table**, not a list of cards on a page. Everything you touch has weight, light and sound. The look is ours: do not copy the board, frames, portraits, buttons, icons or logos of Hearthstone, MTG Arena or any other game, and never ship Wizards art, fonts or symbols in the repo (card images come from Scryfall at run time).

## The Wayfarer's Table

A travelling game table, unfolded by candlelight in a night workshop.

- **Table**: heavy walnut with a thick rounded, hand-carved rim, brass corner caps and rivets, and a sunken playing surface of teal-grey slate inlaid with a large brass astrolabe (rings, ticks, tiny stars). Worn edges, scratches, candle glow from the upper left, cool night light from the right.
- **Mats**: each seat has its own inlaid mat, a thin slab with a brass lip, themed by the player's colours: `dawn` (W), `tide` (U), `gloom` (B), `ember` (R), `grove` (G), `prism` (multicolour), `slate` (colourless).
- **Toys**: small props on the rim that react when poked: a brass bell, a stubby candle, a potted sprout, an hourglass, a stack of coins, a snoring clockwork beetle.
- **Backdrop**: out-of-focus workshop shelves, warm bokeh lamps, deep teal shadows.

| Token | Hex | Use |
|---|---|---|
| ink | `#16202A` | deepest shadow, text on parchment |
| night | `#1E3440` | backdrop, dark panels |
| slate | `#35525A` | playing surface |
| walnut | `#6B4226` / light `#94623A` | wood |
| brass | `#C99A45` / light `#FFE3A1` / dark `#7A5320` | metal, borders |
| parchment | `#F4E6C6` | reading surfaces |
| ember | `#FF7A2F` | the one primary action |
| mint | `#5CFFC9` | "you can play this" glow |
| rose | `#FF4D5E` | attack, damage, danger |
| azure | `#5CB8FF` | valid target glow |

Display face: `Skranji-Bold` (OFL) for titles, buttons and numbers. Body text: system rounded. Card names: `Planewalker-Bold`.

Motion: springs with real weight, short (0.18–0.45 s), one overshoot at most. Cards tilt with drag velocity. Creatures land with a thump, dust and a tiny camera kick. Nothing blocks input for longer than 0.5 s. Respect Reduce Motion (fades instead of flights, no camera kick).

## World

RealityKit, `RealityView`, virtual camera. **1 unit = 10 cm.** Card = 0.63 × 0.88 × 0.012, corner radius 0.035. Table surface is the plane y = 0, +x right, +z toward the player, origin at the centre of the playing surface. The camera looks down about 58° and keeps the whole table edge visible at the far side, with a strip of backdrop.

The camera fits the table to the viewport: iPhone Duo cover 678 × 466 pt, Duo inner 951 × 669 pt, iPhone Air 912 × 420 pt, all landscape. Nothing interactive in the fold of a half-open Duo.

Seats: you are always near. One opponent takes the whole far side. Two or three opponents sit in a crescent of far bays, turned toward the centre (yaw up to ±24°) and scaled down; tapping a bay (or its portrait) flies the camera to it, tapping the table's near side or the back button flies home.

Zones per seat, from the centre outward: creatures, then other permanents, then lands. Lands are chunky round **land coins** that stack when identical (×N). Creatures and other permanents are **tokens**: thick tiles showing the art crop in a bevelled frame coloured by card colour, with power/toughness, loyalty and counters as raised badges. Library and graveyard are real card piles at the seat's right, exile is a small rift, the command zone is a brass pedestal at the seat's left.

Tapped: rotated 22° clockwise, lowered and dimmed. Summoning sick: a slow drifting "zzz" shimmer, no glow. Playable: mint rim glow. Valid target: azure rim glow, pulsing. Attacking: slides 0.35 toward the defender and leans forward; rose arrow to the defender. Blocking: slides in front of the attacker.

The stack is a column of tilted full cards floating at the right of the centre, newest in front, with arrows to targets.

Your hand is a fan of real cards near the camera. Touch lifts a card, sliding across the fan browses, dragging up picks it up, releasing over the table plays it, releasing back in the hand cancels. Long press anywhere on a card shows it large. Drag one of your creatures onto an opponent (or a planeswalker) to attack, or onto an attacker to block. Everything that can be dragged can also be done with taps.

## Assets (`app/XMageMobile/Resources/Table`)

Made by the scripts in `art/` (Blender 5.2 at `~/Developer/Tools3D/Blender.app`, Python + numpy for sound). Lighting is **baked** with Cycles into the base colour, so the app draws them unlit: cheap, and it looks like a render.

| File | What |
|---|---|
| `table.usdz` | table, rim, inlay, brass; baked 4096² |
| `mat-<theme>.usdz` | one mat, 6.4 × 2.6 units, origin at its centre, top face at y = 0.02; baked 2048 × 1024 |
| `toy-<name>.usdz` | one prop each, origin at its foot, moving parts as named child entities (`Swing`, `Flame`, `Lid`, …) |
| `backdrop.heic` | 2732 × 1024, already blurred |
| `environment.heic` | 1024 × 512 equirect of the room, for reflections on cards |
| `frame-<w,u,b,r,g,gold,artifact,land>.png` | 768 × 640 bevelled token frame with a transparent window |
| `coin-<w,u,b,r,g,c>.png` | 512² land coin rim with a transparent window |
| `badge-*.png` | `pt`, `pt-hurt`, `pt-boost`, `loyalty`, `counter`, `count` |
| `ui-*.png` | 9-slice controls at 3×: `ui-button-primary`, `-secondary`, `-danger` (+ `-pressed`), `ui-panel-wood`, `ui-panel-parchment`, `ui-ribbon`, `ui-medallion`, `ui-round` |
| `sfx-*.caf`, `amb-*.m4a` | sounds |

## Swift modules (`app/XMageMobile`)

| Folder | Owns |
|---|---|
| `Kit/` | theme, `GameButton`, `GamePanel`, `Ribbon`, `Medallion`, `SoundBox`, `Haptics` |
| `Table3D/` | the RealityKit table, layout maths, director (snapshot diff → animation), gestures |
| `Features/Game/` | HUD drawn over the table |
| `Features/Home`, `Lobby`, `Decks`, `Chat`, `Prompts`, `Settings` | everything outside the table |
| `Engine/` | engine packs, updater, transports |
| `Alerts/` | "your turn" notifications |

Swift 6 strict concurrency, `MainActor` by default, plain data types `nonisolated`. One type per file. No code comments. No third-party packages.

## Protocol additions

Every field is optional on the receiving side: an older app must survive a newer engine and the other way round. Unknown message types and enum values are ignored.

App → bridge

| type | fields |
|---|---|
| `startAIGame` | `deck` or `deckText` + `deckName`, `gameType`, `opponents` (1–3), `opponentDecks` |
| `createTable` | adds `deckText`, `deckName`, `gameType`, `seats` (2–4), `computers` (0–3), `computerDecks` |
| `joinTable` | adds `deckText`, `deckName` |
| `chatWatch` | `channel` = `lobby`, `on` |
| `chatSend` | `channel` = `lobby` / `table` / `game`, `text` |
| `setStops` | `yours`, `theirs`: arrays of `upkeep, draw, main1, beforeCombat, endOfCombat, main2, endOfTurn`; `attackers`, `blockers`, `stack`: bool |
| `reconnect` | – ; log back in with the last `connect` and pick the running game up again |

Bridge → app

| type | fields |
|---|---|
| `status` | `state` adds `reconnecting`; adds `gameTypes`: `[{name, minPlayers, maxPlayers, commander}]` |
| `tables`, `tableWaiting` | all seat counts 2–4 (not just 2); `gameType`, `commander` |
| `chat` | `channel`, `user`, `text`, `time` (ms), `kind` = `talk` / `system`, `mine` |
| `game` | see below |
| `prompt` | adds `mode` = `priority` / `attack` / `block` / null, `isPriority`, `specialLabel` for "All attack" |

`GameState` adds `commander` (bool), `stateId` (increasing int). `Player` adds `commanders`: `[{id, name, set, number, casts, damage: [{playerId, amount}]}]`, `hasInitiative`, `avatar` (int), `secondsLeft`. `Card` in `stack` always carries `controllerId` and `sourceId`; every card carries `colorIdentity` when known.

## Engine packs (OTA)

XMage servers refuse any client whose version differs from theirs, so the engine must be replaceable without a new app build.

- The app links a **host**: a GraalVM native-image with `-H:+RuntimeClassLoading` and the JIT off. It contains the JDK and a tiny loader, no XMage classes.
- An **engine pack** is one jar, `engine-<xmageTag>-<n>.jar`: the bridge plus XMage's client classes. One is bundled with the app; newer ones are downloaded.
- `manifest.json`: `{schema, packs: [{tag, build, revision, url, sha256, size, minHost, notes}], signature}`. The signature is Ed25519 over the canonical JSON of `packs`; the public key is in the app, the private key never enters the repo.
- The app checks at launch, when the lobby opens, and whenever a server answers "wrong version". It downloads, verifies hash and signature, and switches when no game is running. If a downloaded pack fails to boot twice it is dropped and the bundled one is used.
- `.github/workflows/engine-pack.yml` watches `https://xmage.today/config.json`, builds a pack against the new jars, smoke-tests a login, signs and publishes it.

## Your turn

When a prompt arrives while the app is in the background, or a match starts, the player gets a notification: "Your turn, turn 7" / "Mila cast Lightning Bolt". The app keeps the match connected in the background while one is running. A hosted bridge can later send the same alert through APNs with the same payload (`{"kind":"turn","gameId":…}`).
