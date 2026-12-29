# Tabletop: the 3D rebuild

The game is a **physical game on a table**, not a list of cards on a page. Everything you touch has weight, light and sound. The look is ours: do not copy the board, frames, portraits, buttons, icons or logos of Hearthstone, MTG Arena or any other game, and never ship Wizards art, fonts or symbols in the repo (card images come from Scryfall at run time).

## Dark carved wood

An old duelling table: seven dark walnut planks, a rim with thin aged-bronze edges and dark iron corners, and a ring carved into the middle with a sign for each colour (sun, drop, moon, flame, leaf). Serious and arcane, not a toy: no gems, crests, candles or props. The card art stays the most colourful thing on screen, so the carving is faint.

| Token | Hex | Use |
|---|---|---|
| ink | `#120C08` | background, deepest panels |
| night / panelDark | `#1D130D` / `#1B120C` | plates over the table |
| panel / panelLight | `#2A1C13` / `#432D1F` | menu panels |
| line / lineDark | `#9A7A4C` / `#65502F` | thin bronze borders |
| paper | `#F0E4CE` | text on dark, light reading panels |
| gold | `#F2D9A0` | life totals, headings, the selected option |
| accent | `#D9853B` | the one primary action |
| mint | `#5CFFC9` | "you can play this" glow |
| rose | `#FF4D5E` | attack, damage, danger |
| azure | `#5CB8FF` | valid target glow |

Two typefaces: Volkhov Bold for titles, card names, numbers and buttons, and Tabletop Sans (Source Sans 3 under another name, as its licence asks) for small text. Both are OFL. Panels and buttons have cut corners, flat colours and a thin bronze line.

Motion: springs with real weight, short (0.18–0.45 s), one overshoot at most. Cards tilt with drag velocity. Creatures land with a thump, dust and a tiny camera kick. Nothing blocks input for longer than 0.5 s. Respect Reduce Motion (fades instead of flights, no camera kick).

## Two-player table (`app/XMageMobile/Features/Portal`)

Games of exactly two players use a SwiftUI table; three and four players keep the wooden RealityKit table (`WoodTableScreen`).

- `PortalModel` turns each `GameState` and `Prompt` into plain items through `PortalLayout`. `PortalTouch` handles taps and drags, `PortalGestures` tracks the finger.
- The board is a spaceship: white hull with blue light on your side, dark hull with red light on theirs, a window onto the drifting world between them.
- The Next button (`PortalActions`, `PortalGoKey`) is a rendered key lying on the board under the phase button: blue for the next step, amber with attackers or blockers chosen, unlit when there is nothing to press. Clocks sit under the life plates.
- The menu button in the top right corner (`PortalMenuButton`) holds the log, stops, undo, sound, Concede and Leave Game; both ask first.
- Sideboarding and the wait for the next game (`Features/Sideboard`) use the same look as Opening Hand and the result screen.
- Under power and toughness sits a row of tokens (`PortalToken`): dark for abilities, green for +1/+1, red for harm, gold for other counters. Counters turn the numbers green, damage and -1/-1 red (`PortalStat`).
- Flying creatures hover (`PortalHover`): lifted 26 units towards the camera, their shadow stays on the table. Attackers and blockers are drawn above other cards.
- Life totals are lit numbers (`PortalLifePlate`) on metal plates beside the avatars. The plates are part of the board picture; the number lies in the table's perspective. Blue is you, red is them.
- Every choice (Next, Resolve, attackers, blockers, Cancel) sits on the buttons in `PortalActions`, right under the phase button, extra ones below the main one; the phase button (`PortalKey`) only shows the phase. It is rendered in Blender with the board, up and pressed, lit blue for you and red for them.
- Abilities on the stack use `PortalAbilityCard`. Drag from it to choose a target, or tap the target.
- The avatar of the player whose turn it is glows (blue for you, red for them); there is no turn banner.
- A small arrow on the phase button shows when it can be opened. Tapping it opens "Yield to" with a button per phase (`PortalChoice`); passed phases are dimmed. The last one is Pass Turn (My Turn while the opponent plays): it adds no extra stop and ends when the turn changes. Choosing one sets a `SkipTarget`, which passes priority until that phase. It stops for a new attack, a spell or any other question.
- The phase button pulses while the opponent thinks. The clocks are XMage's own time per player (`GameClock`), chosen in New Table (30 minutes by default).
- `PortalMana` reads what a land makes from its rules text. While paying, only lands that can pay the remaining cost are lit.
- XMage tells a player about a concede only once their open question is answered.

## World

RealityKit, `RealityView`, virtual camera. **1 unit = 10 cm.** Card = 0.63 × 0.88 × 0.012, corner radius 0.035. Table surface is the plane y = 0, +x right, +z toward the player, origin at the centre of the playing surface. The camera looks down about 58° and keeps the whole table edge visible at the far side, with a strip of backdrop.

The camera fits the table to the viewport: iPhone Duo cover 678 × 466 pt, Duo inner 951 × 669 pt, iPhone Air 912 × 420 pt, all landscape. Nothing interactive in the fold of a half-open Duo.

Seats: you are always near. One opponent takes the whole far side. Three or four players sit like a mahjong table, one side each, everyone facing the centre: the next player is on your left, then across, then on your right. Your side gets about half the table. Cards of the side players are turned with their seat, but power, toughness and counters stay upright. A block in the centre shows every life total, whose turn it is and the step; when the Duo is folded like a book it shrinks and moves off the fold. Tapping a player seats them across from you, upright and full size, until you go back.

Zones per seat, from the centre outward: creatures, then other permanents, then lands. The player across has one shared row for creatures and other permanents. Lands are small tiles along the edge: the colours of the land on top, art below, and a gold dot if the land has an ability besides mana. Lands with the same name stack, ready and tapped ones apart, with a count. Tapping a stack spreads it; tapping the table closes it. While you pay for something, every land that can pay is spread. No two battlefields overlap. Creatures and other permanents are **tokens**: thick tiles showing the art crop in a plain border coloured by card colour, with power/toughness, loyalty and counters as badges. Library and graveyard are real card piles, exile is a small rift, and the commander sits on a round pedestal; for the side players these lie in front of them, like discards.

Tapped: rotated 22° clockwise, lowered and dimmed. Summoning sick: a slow drifting "zzz" shimmer, no glow. Playable: mint rim glow. Valid target: azure rim glow, pulsing. Attacking: slides 0.35 toward the defender and leans forward; rose arrow to the defender. Blocking: slides in front of the attacker.

The stack is a column of tilted full cards floating at the right of the centre, newest in front, with arrows to targets.

Your hand is a fan of real cards near the camera, and it may cover the bottom of your side. Tapping the table, or paying for something, shrinks it to the bottom edge; touching it brings it back. Touch lifts a card, sliding across the fan browses, pulling up picks up the card you touched, releasing over the table plays it, releasing back in the hand cancels. Long press anywhere on a card shows it large. Drag one of your creatures onto an opponent (or a planeswalker) to attack, or onto an attacker to block. Everything that can be dragged can also be done with taps.

## Assets

The table is `table.usdz`, baked in Blender by `art/table.py` with the textures from `art/textures.py`, and shown unlit; `wood.jpg` is the menu background. Seat outlines, token faces, land tiles and badges are drawn in code by `FaceArtist`. Sounds (`sfx-*.caf`, `amb-*.m4a`) are made by the scripts in `art/sound`.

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
| `createTable` | adds `deckText`, `deckName`, `gameType`, `minutes`, `bufferSeconds`, `seats` (2–4), `computers` (0–3), `computerDecks` |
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

`GameState` adds `commander` (bool), `stateId` (increasing int). `Player` adds `commanders`: `[{id, name, set, number, casts, damage: [{playerId, amount}]}]`, `hasInitiative`, `avatar` (int), `secondsLeft`, `bufferLeft`, `timerActive`. `Card` in `stack` always carries `controllerId` and `sourceId`; every card carries `colorIdentity` when known.

## Engine packs (OTA)

XMage servers refuse any client whose version differs from theirs, so the engine must be replaceable without a new app build.

- The app links a **host**: a GraalVM native-image with `-H:+RuntimeClassLoading` and the JIT off. It contains the JDK and a tiny loader, no XMage classes.
- An **engine pack** is one jar, `engine-<xmageTag>-<n>.jar`: the bridge plus XMage's client classes. One is bundled with the app; newer ones are downloaded.
- `manifest.json`: `{schema, packs: [{tag, build, revision, url, sha256, size, minHost, notes}], signature}`. The signature is Ed25519 over the canonical JSON of `packs`; the public key is in the app, the private key never enters the repo.
- The app checks at launch, when the lobby opens, and whenever a server answers "wrong version". It downloads, verifies hash and signature, and switches when no game is running. If a downloaded pack fails to boot twice it is dropped and the bundled one is used.
- `.github/workflows/engine-pack.yml` watches `https://xmage.today/config.json`, builds a pack against the new jars, smoke-tests a login, signs and publishes it.

## Your turn

When a prompt arrives while the app is in the background, or a match starts, the player gets a notification: "Your turn, turn 7" / "Mila cast Lightning Bolt". The app keeps the match connected in the background while one is running. A hosted bridge can later send the same alert through APNs with the same payload (`{"kind":"turn","gameId":…}`).
