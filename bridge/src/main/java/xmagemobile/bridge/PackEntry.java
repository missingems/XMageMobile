package xmagemobile.bridge;

import com.google.gson.JsonObject;
import com.google.gson.JsonParser;

import java.io.File;
import java.nio.file.Paths;
import java.util.Arrays;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;

public final class PackEntry {

    private static final LinkedBlockingQueue<String> OUTBOX = new LinkedBlockingQueue<>();
    private static volatile ClientSession session;
    private static volatile AtomicBoolean sessionAlive;
    private static volatile DeckLibrary decks;

    private PackEntry() {
    }

    public static int open(String decksDirs) {
        try {
            close();
            if (decks == null) {
                decks = new DeckLibrary(Arrays.stream(decksDirs.split(File.pathSeparator))
                        .filter(path -> !path.isEmpty())
                        .map(Paths::get)
                        .toList());
            }
            OUTBOX.clear();
            AtomicBoolean alive = new AtomicBoolean(true);
            ClientSession s = new ClientSession(new Outbox() {
                @Override
                public boolean isOpen() {
                    return alive.get();
                }

                @Override
                public void send(String message) {
                    OUTBOX.offer(message);
                }
            }, decks, "beta.xmage.today", 17171);
            session = s;
            sessionAlive = alive;
            s.hello();
            return 0;
        } catch (Throwable e) {
            e.printStackTrace();
            return 1;
        }
    }

    public static int send(String json) {
        ClientSession s = session;
        if (s == null) {
            return 1;
        }
        try {
            JsonObject o = JsonParser.parseString(json).getAsJsonObject();
            s.handle(o);
            return 0;
        } catch (RuntimeException e) {
            s.error("Bad message: " + e.getMessage());
            return 2;
        }
    }

    public static String poll(int timeoutMillis) {
        try {
            return OUTBOX.poll(timeoutMillis, TimeUnit.MILLISECONDS);
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            return null;
        }
    }

    public static void close() {
        ClientSession s = session;
        AtomicBoolean alive = sessionAlive;
        session = null;
        sessionAlive = null;
        if (alive != null) {
            alive.set(false);
        }
        if (s != null) {
            s.closeAndWait();
        }
    }
}
