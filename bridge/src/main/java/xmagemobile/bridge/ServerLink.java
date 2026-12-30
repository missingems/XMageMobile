package xmagemobile.bridge;

import com.google.gson.JsonObject;
import mage.interfaces.MageClient;
import mage.interfaces.callback.ClientCallback;
import mage.players.PlayerType;
import mage.players.net.UserData;
import mage.remote.Connection;
import mage.remote.Session;
import mage.remote.SessionImpl;
import mage.utils.MageVersion;

import java.util.ArrayDeque;
import java.util.Arrays;
import java.util.Deque;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

final class ServerLink {

    static final MageVersion VERSION = new MageVersion(MageClient.class);

    private static final int PING_SECONDS = 20;
    private static final int RETRY_WINDOW_SECONDS = 150;
    private static final int RETRY_MAX_DELAY_SECONDS = 15;
    private static final int LOSS_LIMIT = 5;
    private static final long LOSS_LIMIT_WINDOW_NANOS = TimeUnit.MINUTES.toNanos(2);

    record Target(String server, int port, String username) {
    }

    private final ClientSession owner;
    private final ScheduledExecutorService pinger = Executors.newSingleThreadScheduledExecutor(r -> {
        Thread t = new Thread(r, "bridge-ping");
        t.setDaemon(true);
        return t;
    });
    private final Deque<Long> losses = new ArrayDeque<>();

    private volatile Link link;
    private volatile Target target;
    private volatile String restoreSessionId = "";
    private volatile UUID roomId;
    private volatile boolean ready;
    private volatile boolean reconnecting;
    private volatile int generation;

    ServerLink(ClientSession owner) {
        this.owner = owner;
        pinger.scheduleWithFixedDelay(this::ping, PING_SECONDS, PING_SECONDS, TimeUnit.SECONDS);
    }

    Session session() {
        Link l = link;
        if (l == null || !ready) {
            throw new IllegalStateException(reconnecting ? "Reconnecting to the server" : "Not connected");
        }
        return l.session;
    }

    Session sessionOrNull() {
        Link l = link;
        return l != null && ready ? l.session : null;
    }

    UUID roomId() {
        return roomId;
    }

    Target target() {
        return target;
    }

    String username() {
        Target t = target;
        return t == null ? "" : t.username();
    }

    boolean isSameTarget(String server, int port, String username) {
        return new Target(server, port, username).equals(target);
    }

    void connect(Target next, String restore) {
        generation++;
        reconnecting = false;
        losses.clear();
        target = next;
        restoreSessionId = restore == null ? "" : restore;
        owner.status("connecting", "Connecting to " + next.server() + ":" + next.port());
        String failure = open();
        if (failure != null) {
            target = null;
            owner.status("error", failure.isEmpty() ? "Couldn't connect to " + next.server() + ":" + next.port() : ViewMapper.plain(failure));
            return;
        }
        announce(false);
    }

    void disconnect() {
        generation++;
        reconnecting = false;
        boolean wasReady = ready;
        ready = false;
        target = null;
        restoreSessionId = "";
        Link l = link;
        link = null;
        if (l != null) {
            l.retired = true;
            if (wasReady && l.session.isConnected()) {
                l.session.connectStop(false, false);
            }
        }
    }

    void shutdown() {
        pinger.shutdownNow();
    }

    void reconnect() {
        if (target == null) {
            owner.status("disconnected", "Nothing to reconnect");
            return;
        }
        if (reconnecting) {
            return;
        }
        reconnecting = true;
        ready = false;
        int attempt = ++generation;
        owner.status("reconnecting", "Reconnecting to " + target.server());
        retire(link);
        retry(attempt, System.nanoTime() + TimeUnit.SECONDS.toNanos(RETRY_WINDOW_SECONDS), 1);
    }

    private void retry(int attempt, long deadline, int delay) {
        if (attempt != generation) {
            return;
        }
        if (open() == null) {
            reconnecting = false;
            announce(true);
            owner.resumed();
            return;
        }
        retire(link);
        if (System.nanoTime() > deadline) {
            reconnecting = false;
            owner.status("disconnected", "Couldn't reconnect to the server");
            return;
        }
        owner.later(() -> retry(attempt, deadline, Math.min(delay * 2, RETRY_MAX_DELAY_SECONDS)), delay);
    }

    private String open() {
        Target t = target;
        Link next = new Link();
        SessionImpl session = new SessionImpl(next);
        next.session = session;
        Connection con = new Connection();
        con.setHost(t.server());
        con.setPort(t.port());
        con.setUsername(t.username());
        con.setProxyType(Connection.ProxyType.NONE);
        con.setUserData(owner.userData());
        session.setRestoreSessionId(restoreSessionId);
        link = next;
        try {
            if (!session.connectStart(con)) {
                String reason = session.getLastError();
                return reason == null ? "" : reason;
            }
            roomId = session.getMainRoomId();
            restoreSessionId = session.getSessionId();
            ready = true;
            return null;
        } catch (RuntimeException e) {
            e.printStackTrace();
            return String.valueOf(e.getMessage());
        }
    }

    private void announce(boolean resumed) {
        Session s = session();
        JsonObject o = Json.message("status");
        o.addProperty("state", "connected");
        o.addProperty("message", "Connected as " + target.username());
        o.addProperty("server", target.server());
        o.addProperty("username", target.username());
        o.addProperty("sessionId", restoreSessionId);
        o.addProperty("resumeToken", owner.token());
        o.addProperty("resumed", resumed);
        List<PlayerType> offered = Arrays.asList(s.getPlayerTypes());
        o.addProperty("allowsComputer", offered.contains(PlayerType.COMPUTER_MAD) || offered.contains(PlayerType.COMPUTER_MONTE_CARLO));
        String[] deckTypes = s.getDeckTypes();
        o.add("deckTypes", ViewMapper.strings(deckTypes == null ? List.of() : Arrays.stream(deckTypes)
                .filter(type -> type.startsWith("Constructed") || type.startsWith("Variant Magic"))
                .toList()));
        o.add("gameTypes", GameTypes.describe(s.getGameTypes()));
        owner.send(o);
    }

    private void retire(Link old) {
        if (old == null || old.retired) {
            return;
        }
        old.retired = true;
        Thread closer = new Thread(() -> old.session.connectStop(false, true), "bridge-retire");
        closer.setDaemon(true);
        closer.start();
        try {
            closer.join(3000);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
        }
    }

    private void ping() {
        try {
            Link l = link;
            if (l != null && ready) {
                l.session.ping();
            }
        } catch (Throwable e) {
            e.printStackTrace();
        }
    }

    void simulateLoss() {
        Link l = link;
        if (l != null && ready) {
            l.session.connectStop(false, true);
            lost(l);
        }
    }

    private void lost(Link from) {
        owner.later(() -> {
            if (from != link || !ready || reconnecting) {
                return;
            }
            long now = System.nanoTime();
            losses.addLast(now);
            while (now - losses.peekFirst() > LOSS_LIMIT_WINDOW_NANOS) {
                losses.removeFirst();
            }
            if (losses.size() > LOSS_LIMIT) {
                ready = false;
                retire(from);
                owner.status("disconnected", "The connection to the server keeps dropping");
                return;
            }
            reconnect();
        }, 0);
    }

    private final class Link implements MageClient {

        private volatile SessionImpl session;
        private volatile boolean retired;

        @Override
        public MageVersion getVersion() {
            return VERSION;
        }

        @Override
        public void connected(String message) {
        }

        @Override
        public void disconnected(boolean askToReconnect, boolean keepMySessionActive) {
            if (!retired && askToReconnect) {
                lost(this);
            }
        }

        @Override
        public void showMessage(String message) {
            if (!retired && !reconnecting) {
                owner.info(message);
            }
        }

        @Override
        public void showError(String message) {
            if (!retired && !reconnecting && !(message != null && message.startsWith("Network error"))) {
                owner.error(message);
            }
        }

        @Override
        public void onNewConnection() {
        }

        @Override
        public void onCallback(ClientCallback callback) {
            if (!retired) {
                owner.callback(callback);
            }
        }
    }
}
