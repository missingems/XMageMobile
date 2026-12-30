package xmagemobile.bridge;

import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import mage.constants.ManaType;
import mage.constants.PlayerAction;
import mage.interfaces.callback.ClientCallback;
import mage.players.net.UserData;
import mage.remote.Session;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.util.HexFormat;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.RejectedExecutionException;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.ScheduledFuture;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicInteger;

final class ClientSession {

    private static final List<String> REPLAY = List.of("status", "gameStarted", "game", "prompt", "tableWaiting", "sideboard");

    private volatile Outbox socket;
    private final DeckLibrary decks;
    private final String defaultServer;
    private final int defaultServerPort;
    private final ExecutorService calls = Executors.newSingleThreadExecutor(r -> {
        Thread t = new Thread(r, "bridge-calls");
        t.setDaemon(true);
        return t;
    });
    private final ScheduledExecutorService ticker = Executors.newSingleThreadScheduledExecutor(r -> {
        Thread t = new Thread(r, "bridge-ticker");
        t.setDaemon(true);
        return t;
    });
    private final Map<String, String> snapshot = new ConcurrentHashMap<>();
    private final AtomicInteger prompts = new AtomicInteger();
    private final String token = newToken();

    private final Stops stops = new Stops();
    private final ServerLink link;
    private final Chats chats;
    private final Sideboarding sideboarding;
    private final Lobby lobby;
    private final GameFeed games;

    ClientSession(Outbox socket, DeckLibrary decks, String defaultServer, int defaultServerPort) {
        this.socket = socket;
        this.decks = decks;
        this.defaultServer = defaultServer;
        this.defaultServerPort = defaultServerPort;
        this.link = new ServerLink(this);
        this.chats = new Chats(this, link);
        this.sideboarding = new Sideboarding(this, link);
        this.lobby = new Lobby(this, link, decks, sideboarding, chats);
        this.games = new GameFeed(this, link, lobby, sideboarding, chats);
    }

    void hello() {
        JsonObject o = Json.message("hello");
        o.addProperty("bridgeVersion", "0.2.0");
        String version = ServerLink.VERSION.toString();
        int build = version.indexOf(" (build: runtime)");
        o.addProperty("xmageVersion", build >= 0 ? version.substring(0, build) : version);
        o.addProperty("defaultServer", defaultServer);
        o.addProperty("defaultPort", defaultServerPort);
        send(o);
        JsonObject d = Json.message("decks");
        d.add("names", ViewMapper.strings(decks.names()));
        send(d);
    }

    void handle(JsonObject json) {
        String type = json.get("type").getAsString();
        calls.submit(() -> {
            try {
                dispatch(type, json);
            } catch (Throwable e) {
                e.printStackTrace();
                error(type + " failed: " + e.getMessage());
            }
        });
    }

    private void dispatch(String type, JsonObject json) {
        switch (type) {
            case "connect" -> connect(json);
            case "reconnect" -> {
                if (link.target() == null && json.has("username")) {
                    connect(json);
                } else {
                    link.reconnect();
                }
            }
            case "disconnect" -> disconnect();
            case "startAIGame" -> lobby.startAIGame(json);
            case "respondUUID" -> {
                Session s = link.session();
                answered();
                s.sendPlayerUUID(games.game(json), UUID.fromString(json.get("id").getAsString()));
            }
            case "respondBoolean" -> {
                Session s = link.session();
                answered();
                s.sendPlayerBoolean(games.game(json), json.get("value").getAsBoolean());
            }
            case "respondInteger" -> {
                Session s = link.session();
                answered();
                s.sendPlayerInteger(games.game(json), json.get("value").getAsInt());
            }
            case "respondString" -> {
                Session s = link.session();
                answered();
                s.sendPlayerString(games.game(json), json.get("value").getAsString());
            }
            case "respondManaType" -> {
                Session s = link.session();
                answered();
                s.sendPlayerManaType(games.game(json), games.playerId(), manaType(json.get("manaType").getAsString()));
            }
            case "playerAction" -> {
                Session s = link.session();
                PlayerAction action = PlayerAction.valueOf(json.get("action").getAsString());
                UUID game = games.game(json);
                if (games.endsWait(action)) {
                    answered();
                }
                s.sendPlayerAction(action, game, null);
            }
            case "leaveGame" -> games.leave();
            case "watchTables" -> lobby.watchTables(Json.bool(json, "on", true));
            case "createTable" -> lobby.createTable(json);
            case "joinTable" -> lobby.joinTable(json);
            case "startTable" -> lobby.startTable();
            case "leaveTable" -> lobby.leaveTable();
            case "submitDeck" -> sideboarding.submit(json);
            case "chatWatch" -> chats.watch(Json.string(json, "channel", "lobby"), Json.bool(json, "on", true));
            case "chatSend" -> chats.say(Json.string(json, "channel", "game"), Json.string(json, "text", ""));
            case "setStops" -> setStops(json);
            case "debugDrop" -> {
                if (Boolean.getBoolean("xmagebridge.debug")) {
                    link.simulateLoss();
                }
            }
            default -> error("Unknown message type " + type);
        }
    }

    private void connect(JsonObject json) {
        String server = Json.string(json, "server", defaultServer);
        int port = Json.integer(json, "port", defaultServerPort);
        String name = Json.string(json, "username", "Mobile");
        if (link.isSameTarget(server, port, name) && busy()) {
            link.reconnect();
            return;
        }
        disconnect();
        link.connect(new ServerLink.Target(server, port, name), Json.string(json, "restoreSessionId", ""));
    }

    private void setStops(JsonObject json) {
        stops.update(json);
        Session s = link.sessionOrNull();
        if (s != null) {
            s.updatePreferencesForServer(stops.userData());
        }
    }

    private void disconnect() {
        sideboarding.reset();
        lobby.stopWatchingTables();
        lobby.leaveTable();
        lobby.forgetMatch();
        games.clear();
        chats.reset();
        link.disconnect();
        snapshot.clear();
    }

    boolean busy() {
        return games.active() || lobby.waiting() || sideboarding.active();
    }

    boolean connectedAs(String server, int port, String username) {
        return link.isSameTarget(server, port, username);
    }

    String username() {
        return link.username();
    }

    String token() {
        return token;
    }

    boolean hasToken(String given) {
        return MessageDigest.isEqual(token.getBytes(StandardCharsets.UTF_8), given.getBytes(StandardCharsets.UTF_8));
    }

    void detach() {
        socket = new Outbox() {
            @Override
            public boolean isOpen() {
                return false;
            }

            @Override
            public void send(String message) {
            }
        };
    }

    void attach(Outbox next) {
        socket = next;
        for (String type : REPLAY) {
            String message = snapshot.get(type);
            if (message != null && next.isOpen()) {
                next.send(current(type, message));
            }
        }
        run(() -> {
            if (link.sessionOrNull() == null && busy()) {
                link.reconnect();
            }
        });
    }

    private String current(String type, String message) {
        if (!type.equals("status") && !type.equals("sideboard")) {
            return message;
        }
        JsonObject o = JsonParser.parseString(message).getAsJsonObject();
        if (type.equals("status")) {
            o.addProperty("resumed", true);
        } else {
            o.addProperty("seconds", sideboarding.remaining());
        }
        return o.toString();
    }

    void resumed() {
        sideboarding.resumed();
        games.resumed();
        lobby.resumed();
        chats.resumed();
    }

    void callback(ClientCallback callback) {
        games.onCallback(callback);
    }

    UserData userData() {
        return stops.userData();
    }

    void closeAndWait() {
        close();
        try {
            calls.awaitTermination(5, TimeUnit.SECONDS);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
    }

    void close() {
        try {
            calls.submit(() -> {
                disconnect();
                link.shutdown();
            });
        } catch (RejectedExecutionException e) {
            return;
        }
        calls.shutdown();
        ticker.shutdownNow();
    }

    void run(Runnable task) {
        try {
            calls.submit(() -> {
                try {
                    task.run();
                } catch (Throwable e) {
                    e.printStackTrace();
                }
            });
        } catch (RejectedExecutionException e) {
            return;
        }
    }

    ScheduledFuture<?> later(Runnable task, int seconds) {
        if (seconds <= 0) {
            run(task);
            return null;
        }
        try {
            return ticker.schedule(() -> run(task), seconds, TimeUnit.SECONDS);
        } catch (RejectedExecutionException e) {
            return null;
        }
    }

    ScheduledFuture<?> every(Runnable task, int initialSeconds, int periodSeconds) {
        AtomicBoolean inFlight = new AtomicBoolean();
        return ticker.scheduleWithFixedDelay(() -> {
            if (inFlight.compareAndSet(false, true)) {
                run(() -> {
                    try {
                        task.run();
                    } finally {
                        inFlight.set(false);
                    }
                });
            }
        }, initialSeconds, periodSeconds, TimeUnit.SECONDS);
    }

    private void answered() {
        games.answered();
        snapshot.remove("prompt");
    }

    void forget(String... types) {
        for (String type : types) {
            snapshot.remove(type);
        }
    }

    int promptCount() {
        return prompts.get();
    }

    void resendGameAndPrompt() {
        for (String type : List.of("game", "prompt")) {
            String message = snapshot.get(type);
            Outbox out = socket;
            if (message != null && out.isOpen()) {
                out.send(message);
            }
        }
    }

    void status(String state, String text) {
        JsonObject o = Json.message("status");
        o.addProperty("state", state);
        o.addProperty("message", text);
        send(o);
    }

    void info(String text) {
        JsonObject o = Json.message("info");
        o.addProperty("text", ViewMapper.plain(text));
        send(o);
    }

    void error(String text) {
        JsonObject o = Json.message("error");
        o.addProperty("text", ViewMapper.plain(text));
        send(o);
    }

    void send(JsonObject o) {
        String text = o.toString();
        remember(o, text);
        Outbox out = socket;
        if (out.isOpen()) {
            out.send(text);
        }
    }

    private void remember(JsonObject o, String text) {
        String type = o.get("type").getAsString();
        switch (type) {
            case "status" -> {
                if ("connected".equals(o.get("state").getAsString())) {
                    snapshot.put(type, text);
                }
            }
            case "gameStarted" -> {
                forget("tableWaiting", "sideboard", "prompt", "game");
                snapshot.put(type, text);
            }
            case "prompt" -> {
                prompts.incrementAndGet();
                snapshot.put(type, text);
            }
            case "game", "tableWaiting", "sideboard" -> snapshot.put(type, text);
            case "gameEnd", "matchEnded" -> forget("gameStarted", "game", "prompt", "sideboard");
            case "tableClosed" -> forget("tableWaiting");
            case "sideboardDone" -> forget("sideboard");
            default -> { }
        }
    }

    private static String newToken() {
        byte[] bytes = new byte[32];
        new SecureRandom().nextBytes(bytes);
        return HexFormat.of().formatHex(bytes);
    }

    private static ManaType manaType(String code) {
        return switch (code) {
            case "W" -> ManaType.WHITE;
            case "U" -> ManaType.BLUE;
            case "B" -> ManaType.BLACK;
            case "R" -> ManaType.RED;
            case "G" -> ManaType.GREEN;
            default -> ManaType.COLORLESS;
        };
    }
}
