# Bridge ⇄ App protocol

On a Mac: one WebSocket per app session, `ws://<bridge-host>:8765/ws`. The bridge listens on `127.0.0.1` only; start it with `--lan` (or `--host <address>`) to reach it from another device. In the app: the same messages passed in process.
Every frame is a JSON object with a `type` field. Both sides ignore unknown types and unknown fields.
A field that has no value is usually sent as `null`; some are left out (marked `?`).

## App → Bridge

| type | fields | meaning |
|---|---|---|
| `connect` | `server`, `port`, `username` (default `Mobile`), `restoreSessionId`?, `resumeToken`? | Log in. With the same server, port and name while a game, waiting table or sideboarding is open, it behaves like `reconnect` |
| `reconnect` | `server`?, `port`?, `username`?, `resumeToken`? | Log in again with the last `connect` and pick the game up. The optional fields are for a bridge that has no earlier `connect` (see Reconnecting) |
| `disconnect` | | Leave everything and log out |
| `startAIGame` | `deck` or `deckText`+`deckName`, `gameType`?, `opponents` 1–3, `opponentDecks`?, `opponentDeck`?, `deckType`? | Create a table against the computer and start it |
| `createTable` | `deck` or `deckText`+`deckName`, `name`, `password`, `bestOf` 1 or 3, `rated`, `minutes`? (time per player for the match, rounded up to a limit XMage offers; 0 = none), `bufferSeconds`? (free time before the clock runs), `gameType`?, `seats` 2–4, `computers` 0–3, `computerDecks`?, `deckType`?, `autoStart`? (default true) | Create a table and take a seat. With `autoStart` it starts when full, otherwise it waits for `startTable`. A computer without a named deck gets a random one in Freeform Unlimited, and a copy of yours in any other format |
| `joinTable` | `tableId`, `password`, `deck` or `deckText`+`deckName` | Take a seat |
| `startTable` | | Start your own full table |
| `leaveTable` | | Leave the waiting room (the owner removes the table) |
| `watchTables` | `on` | Send `tables` every 4 s |
| `submitDeck` | `main`, `sideboard`: `[{name,set,number,count}]` | Answer `sideboard` |
| `chatWatch` | `channel` = `"lobby"`, `on` | Start or stop receiving lobby talk |
| `chatSend` | `channel` `lobby`/`table`/`game`, `text` (cut at 500 characters) | Say something |
| `setStops` | `yours`, `theirs`: arrays of `upkeep`, `draw`, `main1`, `beforeCombat`, `endOfCombat`, `main2`, `endOfTurn`; `attackers`, `blockers`, `stack`: bool | Where priority stops. A list replaces the old one; an absent field keeps its value. Applies to a running game. Default: `main1`, `main2`, `endOfTurn` on both turns |
| `respondUUID` | `gameId`?, `id` | Pick a card, permanent, player or ability (also "play this card" while holding priority) |
| `respondBoolean` | `gameId`?, `value` | Answer yes/no; `false` = Done / Pass |
| `respondInteger` | `gameId`?, `value` | Answer an amount |
| `respondString` | `gameId`?, `value` | Answer a choice; `"special"` presses the special button; multi-amounts are space separated |
| `respondManaType` | `gameId`?, `manaType` W/U/B/R/G/C | Pay from the pool |
| `playerAction` | `gameId`?, `action` | XMage `PlayerAction` name, e.g. `UNDO`, `CONCEDE`, `PASS_PRIORITY_UNTIL_NEXT_TURN`. Only `CONCEDE` and the `PASS_PRIORITY_UNTIL_…` actions answer the open prompt (`…_STACK_RESOLVED` only while something is on the stack); after any other action the prompt still stands |
| `leaveGame` | | Concede and quit the match |

Declaring attackers: send `respondUUID` for a creature to add it (and again to remove it); in a multiplayer game a `target` prompt then asks which player. `respondBoolean false` finishes.

### Decks

`deck` is a name from `decks`. `deckText` is the text of a deck: XMage `.dck` lines (`2 [M21:123] Name`, `SB:`), or the common exports (`1 Sol Ring`, `1x Sol Ring (C21) 263 *F*`, `Commander` / `Deck` / `Sideboard` headers, category tags, `//` and `#` comments). Commanders go under `Commander` (or `*CMDR*`), and end up in the sideboard as XMage expects. Without headers, a last block of up to 15 cards after a blank line is the sideboard. `Maybeboard` and `Tokens` sections are skipped. A printing XMage doesn't have is replaced by one it has; an unknown name is reported in `deckProblems` and nothing is created. With no deck at all the bridge picks a sample deck.

## Bridge → App

| type | fields |
|---|---|
| `hello` | `bridgeVersion`, `xmageVersion`, `defaultServer`, `defaultPort` |
| `decks` | `names` |
| `status` | `state` `connecting`/`connected`/`reconnecting`/`disconnected`/`error`, `message`. With `connected`: `server`, `username`, `sessionId`, `resumeToken`, `resumed`, `allowsComputer`, `deckTypes`, `gameTypes: [{name,minPlayers,maxPlayers,commander}]` |
| `tables` | `tables: [Table]`, `rating`, `players: [{name,rating}]` (rated players online now, best first) |
| `tableWaiting` | `table`, `isOwner` (every 2 s until the game starts) |
| `tableClosed` | `text` |
| `tableReady` | `deck`, `opponentDeck`, `opponentDecks` (computer games) |
| `deckProblems` | `problems: [{line,reason}]`; `line` is `""` for a problem with the whole deck |
| `gameStarted` | `gameId`, `playerId`, `online`? (once per game). `online` is `false` for a computer game and is left out when this bridge did not create or join the table |
| `game` | `state`: `GameState`. Full snapshot: replace, don't merge |
| `prompt` | `prompt`: `Prompt`. The server is waiting on you |
| `waiting` | `text` (waiting on someone else) |
| `info`, `error` | `text` |
| `log` | `text`, `kind`, `turnInfo`, `user` (game log lines, no HTML) |
| `chat` | `channel` `lobby`/`table`/`game`, `user`, `text`, `time` (ms), `kind` `talk`/`system`, `mine` |
| `gameOver` | `text` |
| `gameEnd` | `won`, `gameInfo`, `matchInfo` |
| `sideboard` | `seconds`, `deck`, `main`, `sideboard` |
| `sideboardDone` | `automatic` |
| `sideboardRejected` | `text` |
| `matchEnded` | `text` (the match ended between games, or while you were away) |

After `leaveGame` the bridge sends no more `game` or `prompt` messages for that game.

`Table`: `id`, `name`, `owner`, `ownerRating`, `gameType`, `commander`, `deckType`, `state`, `info`, `passworded`, `rated`, `skill`, `createdAt`, `freeSeats`, `seats: [{name,rating,type}]`.
`tables` lists waiting constructed tables of 2–4 seats with a free seat; tournaments and limited are left out.

## GameState

```json
{
  "gameId": "…", "stateId": 12, "commander": true, "isPlayer": true,
  "turn": 3, "phase": "PRECOMBAT_MAIN", "step": "PRECOMBAT_MAIN",
  "activePlayerId": "…", "priorityPlayerId": "…",
  "players": [ Player ], "hand": [ Card ], "stack": [ StackItem ],
  "combat": [ { "attackerIds": ["…"], "blockerIds": ["…"], "defenderId": "…", "defenderName": "…", "blocked": false } ],
  "revealed": [ { "kind": "revealed|lookedAt|hand", "title": "…", "cards": [ … ] } ]
}
```

`stateId` increases with every `game` message of a bridge session. `commander` turns true once a commander has been seen.
In `revealed`, `lookedAt` and `hand` cards carry only `id`, `set`, `number`.

`Player`: `id`, `name`, `life`, `libraryCount`, `handCount`, `isYou`, `isActive`, `hasPriority`, `hasLeft`, `isMonarch`, `hasInitiative`, `choosable`, `avatar`, `secondsLeft` (`null` without a match clock), `bufferLeft`, `timerActive` (only with a clock; the app counts down between updates), `manaPool` (`{W,U,B,R,G,C}`), `counters` (`[{name,count}]`), `battlefield`, `graveyard`, `exile` (`[Card]`), `command` (`[{id,name,set,number,rules,playable,choosable}]`, what is in the command zone now), `companion` (`[Card]`), `commanders`.

`commanders`: `[{id,name,set,number,casts,tax,damage:[{playerId,amount}]}]`. It stays filled when the commander leaves the command zone. `tax` is `2 × casts`. `damage` is the combat damage this commander has dealt, per player hit. XMage only reports casts and damage in the card's rules text, so they update when the card is next visible and may trail by one update.

`Card`: `id`, `name`, `set`, `number`, `manaCost`, `manaValue`, `typeLine`, `types`, `superTypes`, `subtypes`, `colors`, `colorIdentity`? (`["W","U"]`, `[]` for colourless), `rules`, `power`, `toughness`, `loyalty`, `defense`, `isToken`, `isAbility`, `faceDown`, `rarity`, `counters`, `playable`, `choosable`, `selected`, `controllerId` (`null` in hand and revealed cards), `targetIds`?. Permanents add `tapped`, `damage`, `summoningSick`, `attachedTo`, `attachmentIds`.

`StackItem` is a `Card` whose `controllerId` and `sourceId` are filled. For a spell `sourceId` is its own `id`. For an ability (`isAbility`, `name` `"Ability"`) `sourceId` is the card it came from, with `sourceName`, `set` and `number` of that card. XMage does not send who controls a stack item; the bridge works it out from the game log and the source's zone, so it can rarely be `null` or wrong (for example after joining mid-game).

Card art is never shipped by the bridge or the app repo: the app fetches it from Scryfall by `set` and `number`.

## Prompt

```json
{ "kind": "select|target|ask|mana|xmana|amount|multiAmount|choice|ability|pile",
  "gameId": "…", "message": "…",
  "mode": "priority|attack|block|null", "isPriority": false,
  "specialLabel": "All attack" }
```

| kind | extra fields | answer |
|---|---|---|
| `select` | `doneLabel` | `respondUUID` a `playable`/`choosable` card, or `respondBoolean false`. `mode` says whether it is priority, attackers or blockers |
| `target` | `required`, `targetIds`, `cards`? | `respondUUID`; `respondBoolean false` when not `required` |
| `ask` | `yesLabel`, `noLabel` | `respondBoolean` |
| `mana` | | `respondUUID` a source, `respondManaType`, or `respondBoolean false` to cancel |
| `xmana` | | tap sources; `respondBoolean false` when done |
| `amount` | `min`, `max` | `respondInteger` |
| `multiAmount` | `min`, `max`, `rows: [{label,min,max,value}]` | `respondString` |
| `choice` | `required`, `choices: [{id,label}]` | `respondString` the `id` |
| `ability` | `choices: [{id,label}]` | `respondUUID` the `id` |
| `pile` | `pile1`, `pile2` | `respondBoolean` (`true` = pile 1) |

`specialLabel` is present only when there is a special button (`"All attack"` while attacking, or a payment such as `"Convoke"`); press it with `respondString "special"`.

## Reconnecting

- `reconnect` (or a lost XMage connection the bridge notices itself) sends `status reconnecting`, logs in again, then `status connected` with `resumed: true`, the current `game` and `prompt`, or `tableWaiting` / `sideboard`. No second `gameStarted`. The bridge retries for 150 s, then sends `status disconnected`. A later `reconnect` or `connect` tries again.
- If the game is gone by the time it is back, `matchEnded` follows about 15 s later.
- XMage removes a silent player after 3 minutes. The bridge pings every 20 s while it is running, so the clock starts when iOS suspends the app.
- Mac bridge: if the app's WebSocket closes while something is open, the bridge keeps playing host for 175 s. On a new socket, `reconnect` or `connect` with the same server, port and name **and** the session's `resumeToken` takes that session over. The current state is sent again, with `resumed: true` on the `status` and the time that is left on `sideboard`. Without the right token the socket gets a new session, which logs in to XMage like any other.
- A new app process that lost the bridge (built-in bridge) sends `connect` with its old name, or `reconnect` with `server`, `port`, `username`. XMage lets the same name back in from the same IP address. From a different IP it needs `restoreSessionId` = the last `status.sessionId`. The app stores it, with `resumeToken`, for the server and name, and sends both on `connect`.
- A bridge that never saw the match deck (a new process) rebuilds it from the deck the XMage server sends with the sideboard step.
