package xmagemobile.bridge;

import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import org.java_websocket.WebSocket;
import org.java_websocket.handshake.ClientHandshake;
import org.java_websocket.server.WebSocketServer;

import java.net.InetSocketAddress;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.ScheduledFuture;
import java.util.concurrent.TimeUnit;

final class BridgeServer extends WebSocketServer {

    private static final int PARK_SECONDS = 175;

    private final DeckLibrary decks;
    private final String defaultServer;
    private final int defaultServerPort;
    private final Map<WebSocket, ClientSession> sessions = new ConcurrentHashMap<>();
    private final Set<WebSocket> untouched = ConcurrentHashMap.newKeySet();
    private final Map<ClientSession, ScheduledFuture<?>> parked = new ConcurrentHashMap<>();
    private final ScheduledExecutorService expiry = Executors.newSingleThreadScheduledExecutor(r -> {
        Thread t = new Thread(r, "bridge-expiry");
        t.setDaemon(true);
        return t;
    });

    BridgeServer(InetSocketAddress address, DeckLibrary decks, String defaultServer, int defaultServerPort) {
        super(address);
        this.decks = decks;
        this.defaultServer = defaultServer;
        this.defaultServerPort = defaultServerPort;
        setConnectionLostTimeout(30);
    }

    @Override
    public void onOpen(WebSocket conn, ClientHandshake handshake) {
        ClientSession session = new ClientSession(outbox(conn), decks, defaultServer, defaultServerPort);
        sessions.put(conn, session);
        untouched.add(conn);
        System.out.println("App connected from " + conn.getRemoteSocketAddress());
        session.hello();
    }

    @Override
    public void onClose(WebSocket conn, int code, String reason, boolean remote) {
        untouched.remove(conn);
        ClientSession session = sessions.remove(conn);
        if (session != null) {
            if (session.busy()) {
                park(session);
            } else {
                session.close();
            }
        }
        System.out.println("App disconnected (" + code + " " + reason + ")");
    }

    @Override
    public void onMessage(WebSocket conn, String message) {
        ClientSession session = sessions.get(conn);
        if (session == null) {
            return;
        }
        try {
            JsonObject json = JsonParser.parseString(message).getAsJsonObject();
            if (resume(conn, json)) {
                return;
            }
            session.handle(json);
        } catch (RuntimeException e) {
            session.error("Bad message: " + e.getMessage());
        }
    }

    @Override
    public void onError(WebSocket conn, Exception ex) {
        System.err.println("WebSocket error: " + ex);
    }

    @Override
    public void onStart() {
    }

    private void park(ClientSession session) {
        session.detach();
        parked.put(session, expiry.schedule(() -> {
            if (parked.remove(session) != null) {
                session.close();
            }
        }, PARK_SECONDS, TimeUnit.SECONDS));
    }

    private synchronized boolean resume(WebSocket conn, JsonObject json) {
        String type = json.get("type").getAsString();
        boolean reconnecting = type.equals("reconnect");
        if (!reconnecting && !type.equals("connect") || !untouched.contains(conn)) {
            return false;
        }
        untouched.remove(conn);
        String name = Json.string(json, "username", null);
        String token = Json.string(json, "resumeToken", null);
        if (name == null || token == null) {
            return false;
        }
        ClientSession session = parked.keySet().stream()
                .filter(s -> s.hasToken(token) && s.connectedAs(Json.string(json, "server", defaultServer),
                        Json.integer(json, "port", defaultServerPort), name))
                .findFirst()
                .orElse(null);
        if (session == null) {
            return false;
        }
        ScheduledFuture<?> timer = parked.remove(session);
        if (timer == null) {
            return false;
        }
        timer.cancel(false);
        ClientSession fresh = sessions.put(conn, session);
        if (fresh != null) {
            fresh.close();
        }
        session.attach(outbox(conn));
        return true;
    }

    private static Outbox outbox(WebSocket conn) {
        return new Outbox() {
            @Override
            public boolean isOpen() {
                return conn.isOpen();
            }

            @Override
            public void send(String message) {
                conn.send(message);
            }
        };
    }
}
