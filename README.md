# XMage Mobile

A native SwiftUI client for [XMage](https://github.com/magefree/mage), the open-source Magic: The Gathering rules engine, for iPhone, iPad and iPhone Duo.

XMage's own client is a Java Swing desktop app that talks to the server over JBoss Remoting with Java serialization. Rather than re-implement that protocol in Swift, this project runs a small **bridge** next to the server. The bridge uses XMage's own client library and re-exposes the game as JSON over a WebSocket. The iOS app renders the board and sends your choices back.

```
iPhone / iPad ──WebSocket JSON──▶ bridge (Java) ──JBoss Remoting──▶ XMage server
```

The bridge can also run **inside the app**. A GraalVM native-image host interprets an engine pack: the bridge together with XMage's client classes. The app then talks straight to a public server such as xmage.today, with no Mac in between:

```
iPhone / iPad ──in-process JSON──▶ built-in bridge (native) ──JBoss Remoting──▶ XMage server
```

The rules engine, AI and card implementations all stay in XMage.

## Repository layout

| Path | What it is |
|---|---|
| `app/` | SwiftUI app for iOS and iPadOS 27 (XcodeGen spec in `project.yml`) |
| `bridge/` | Java 21 WebSocket bridge (Gradle), compiled against XMage's release jars |
| `host/` | The native loader that runs engine packs inside the app |
| `schema/PROTOCOL.md` | The bridge ⇄ app JSON contract |
| `scripts/` | Fetch XMage, run the server, run the bridge |
| `decks/` | Decks bundled with the app, listed under **My Decks** (XMage `.dck` format) |
| `vendor/` | Downloaded XMage release (git-ignored) |

## Running it locally

Requirements: macOS, Homebrew `openjdk@21`, Xcode 27.1, `xcodegen`, `gh`.

```bash
brew install openjdk@21 xcodegen
scripts/fetch-xmage.sh      # downloads the XMage release pinned in bridge/gradle.properties
scripts/run-server.sh       # XMage server on 127.0.0.1:17171
scripts/run-bridge.sh       # bridge on ws://127.0.0.1:8765/ws
cd app && xcodegen generate && open XMageMobile.xcodeproj
```

In the app, open **Settings > Server** and set **Server** to `127.0.0.1`. To go through the Mac bridge instead of the built-in one, turn on **Use a Mac Bridge** and set **Bridge** to your Mac's address (`localhost` in the simulator). Then tap **+**, add a computer player, choose a deck, tap **Ready** and then **Play**.

The bridge only accepts connections from the Mac itself. To reach it from an iPhone or iPad, run `scripts/run-bridge.sh --lan` on a network you trust: anyone on it can then use the bridge.

The XMage version is pinned in one place, `bridge/gradle.properties` (`xmageVersion`). The server rejects clients built against a different release, so bump it together with `scripts/fetch-xmage.sh`.

### Notes

- XMage officially targets Java 8. On Java 21 both the server and the bridge need the `--add-opens` flags in `scripts/java-env.sh`, or the connection resets during serialization.
- `fetch-xmage.sh` binds the server to `127.0.0.1`; with `0.0.0.0` it can advertise a link-local address that the bridge can't reach.

### Debug launch arguments

For screenshots and testing without touching the screen (Debug builds only):

```
-autoStart YES -username Jun -deck "AI/FastRedHaste.dck" -opponentDeck "AI/White Honor.dck" -autopilotTurns 6
```

`-autoStart` connects and starts a game against the computer. `-autopilotTurns N` plays lands and spells and passes priority until turn N, then hands control back.

`-screen <name>` opens one page with sample data and no server: see `DebugScreens.swift` for the names.

For online tables, `-autoTable create|join|lobby` seats the app. `-autoTableFormat`, `-autoTableDeck`, `-autoBestOf 3` and `-autoTablePassword` configure the table it creates. `-autoSideboard keep|swap` answers the sideboard step on its own.

## Matches and sideboarding

A new table can be a single game or best of three. Between games of a match, the app shows your main deck and sideboard, and you tap cards to move copies across before the server's three-minute window runs out. The bridge only accepts swaps between the two lists, and submits your deck unchanged if the app doesn't answer in time.

## Your own decks

Put `.dck` files in `decks/My Decks/` and they ship with the app, listed first in the deck picker. Each line is `count [SET:number] Card Name`, with `SB:` in front for sideboard cards. Use set codes and collector numbers that XMage knows. `Mono-Black Necro` is a Modern deck imported from Moxfield.

## Built-in engine (no Mac needed)

The app has two parts, so a new XMage release doesn't need a new app build:

- **Host**: `app/Frameworks/XMageHost.xcframework` (git-ignored). A GraalVM native-image with the JDK, a tiny loader (`host/`) and a bytecode interpreter. No JIT, no XMage classes.
- **Engine pack**: one jar with the bridge and about 20 of XMage's client jars (no card sets, no Swing client). One is bundled in the app from `app/EnginePack/` (git-ignored); newer ones are downloaded, checked against a signed manifest and used on the next launch.

```bash
scripts/fetch-xmage.sh        # XMage jars and sample decks
scripts/setup-graalvm.sh      # GraalVM CE 25.5 and the graalvm-mobile iOS kits, checksums verified
scripts/build-ios-host.sh     # host for iOS device and simulator, then the xcframework (about 15 minutes each)
scripts/build-engine-pack.sh  # dist/engine-<tag>-<revision>.jar, also copied into app/EnginePack
scripts/app-build.sh          # the app
```

- `bridge/src/main/java/mage/remote/SessionImpl.java` is XMage's own class, with `javax.swing.SwingWorker` replaced by a plain thread, because iOS has no `java.desktop`. It goes into the pack first, so it wins over XMage's copy.
- A pack's revision is XMage's jar build time followed by `engineRevision` in `bridge/gradle.properties`. Bump that number to ship a bridge-only fix.
- Raise `Host.VERSION`, `EmbeddedEngine.hostVersion` and `MIN_HOST` together when a pack needs a new host.
- `scripts/build-ios-host.sh mac` builds the host for this Mac with a C driver: `vendor/ios-build-host/mac/driver pack.jar seconds [json…]`.

### Publishing packs

`.github/workflows/engine-pack.yml` watches `https://xmage.today/config.json`, builds a pack, logs in with it, signs it and publishes the jar as a release asset and `engine/manifest.json` on `gh-pages`. It needs the repository secret `ENGINE_SIGNING_KEY`, the contents of `~/.config/xmage-duo/engine-signing.key` (made by `scripts/sign-engine-manifest.swift generate-key`; the public half is in `EngineSigningKey.swift`).

The app looks for the manifest at launch and in the lobby. `-engineManifest <url>` points it somewhere else for testing.

In the app, **Use a Mac Bridge** is off by default, so it connects directly. Turn it on to use `scripts/run-bridge.sh` instead.

## Card images

Card art is never stored in this repository. The app fetches images from [Scryfall](https://scryfall.com) at runtime and caches them on the device.

## Distribution

TestFlight and source only; this app is not published on the App Store. Magic: The Gathering is © Wizards of the Coast. This project is unofficial fan content and is not affiliated with or endorsed by Wizards of the Coast. XMage is MIT-licensed; so is this project.
