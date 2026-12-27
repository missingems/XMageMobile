package xmagemobile.bridge;

import com.google.gson.JsonObject;
import mage.remote.Session;
import mage.view.ChatMessage;

import java.util.UUID;

final class Chats {

    private static final int MAX_LENGTH = 500;

    private final ClientSession owner;
    private final ServerLink link;

    private volatile UUID lobbyChatId;
    private volatile UUID tableChatId;
    private volatile UUID gameChatId;
    private volatile boolean watchingLobby;

    Chats(ClientSession owner, ServerLink link) {
        this.owner = owner;
        this.link = link;
    }

    void reset() {
        lobbyChatId = null;
        tableChatId = null;
        gameChatId = null;
    }

    void watch(String channel, boolean on) {
        if (!channel.equals("lobby")) {
            return;
        }
        watchingLobby = on;
        if (on) {
            joinLobby();
        }
    }

    void joinTable(UUID tableId) {
        Session s = link.sessionOrNull();
        if (s == null) {
            return;
        }
        s.getTableChatId(tableId).ifPresent(id -> {
            tableChatId = id;
            s.joinChat(id);
        });
    }

    void joinGame(UUID gameId) {
        Session s = link.sessionOrNull();
        if (s == null || gameId == null) {
            return;
        }
        s.getGameChatId(gameId).ifPresent(id -> {
            gameChatId = id;
            s.joinChat(id);
        });
    }

    void resumed() {
        lobbyChatId = null;
        if (watchingLobby) {
            joinLobby();
        }
    }

    void say(String channel, String text) {
        String message = text.strip();
        if (message.isEmpty()) {
            return;
        }
        Session s = link.session();
        UUID id = switch (channel) {
            case "lobby" -> joinLobby();
            case "table" -> tableChatId;
            case "game" -> gameChatId;
            default -> null;
        };
        if (id == null) {
            owner.error("There is no " + channel + " chat right now.");
            return;
        }
        s.sendChatMessage(id, message.length() > MAX_LENGTH ? message.substring(0, MAX_LENGTH) : message);
    }

    void receive(UUID chatId, ChatMessage m) {
        ChatMessage.MessageType type = m.getMessageType();
        if (type == ChatMessage.MessageType.GAME) {
            JsonObject o = Json.message("log");
            o.addProperty("text", ViewMapper.plain(m.getMessage()));
            o.addProperty("kind", type.name());
            o.addProperty("turnInfo", m.getTurnInfo());
            o.addProperty("user", m.getUsername());
            owner.send(o);
            return;
        }
        String channel = channel(chatId);
        if (channel == null || channel.equals("lobby") && !watchingLobby) {
            return;
        }
        String user = m.getUsername() == null ? "" : m.getUsername();
        boolean system = type == ChatMessage.MessageType.STATUS || type == ChatMessage.MessageType.USER_INFO || user.isEmpty();
        JsonObject o = Json.message("chat");
        o.addProperty("channel", channel);
        o.addProperty("user", user);
        o.addProperty("text", ViewMapper.plain(m.getMessage()));
        o.addProperty("time", m.getTime() == null ? System.currentTimeMillis() : m.getTime().getTime());
        o.addProperty("kind", system ? "system" : "talk");
        o.addProperty("mine", !system && user.equals(owner.username()));
        owner.send(o);
    }

    private String channel(UUID chatId) {
        if (chatId == null) {
            return null;
        }
        if (chatId.equals(gameChatId)) {
            return "game";
        }
        if (chatId.equals(tableChatId)) {
            return "table";
        }
        return chatId.equals(lobbyChatId) ? "lobby" : null;
    }

    private UUID joinLobby() {
        Session s = link.sessionOrNull();
        if (s == null) {
            return null;
        }
        if (lobbyChatId == null) {
            s.getRoomChatId(link.roomId()).ifPresent(id -> {
                lobbyChatId = id;
                s.joinChat(id);
            });
        }
        return lobbyChatId;
    }
}
