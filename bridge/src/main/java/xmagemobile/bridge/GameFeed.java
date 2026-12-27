package xmagemobile.bridge;

import com.google.gson.JsonArray;
import com.google.gson.JsonObject;
import mage.constants.PlayerAction;
import mage.interfaces.callback.ClientCallback;
import mage.players.PlayableObjectsList;
import mage.remote.Session;
import mage.view.ChatMessage;
import mage.view.GameClientMessage;
import mage.view.GameEndView;
import mage.view.GameView;
import mage.view.TableClientMessage;

import java.util.EnumSet;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicInteger;

final class GameFeed {

    private static final int RESUME_SECONDS = 15;
    private static final int PROMPT_REPLAY_SECONDS = 4;
    private static final Set<PlayerAction> PASSES = EnumSet.of(
            PlayerAction.PASS_PRIORITY_UNTIL_MY_NEXT_TURN,
            PlayerAction.PASS_PRIORITY_UNTIL_TURN_END_STEP,
            PlayerAction.PASS_PRIORITY_UNTIL_NEXT_TURN,
            PlayerAction.PASS_PRIORITY_UNTIL_NEXT_TURN_SKIP_STACK,
            PlayerAction.PASS_PRIORITY_UNTIL_NEXT_MAIN_PHASE,
            PlayerAction.PASS_PRIORITY_UNTIL_END_STEP_BEFORE_MY_NEXT_TURN,
            PlayerAction.CONCEDE);

    private final ClientSession owner;
    private final ServerLink link;
    private final Lobby lobby;
    private final Sideboarding sideboarding;
    private final Chats chats;
    private final AtomicInteger stateIds = new AtomicInteger();
    private final AtomicInteger inits = new AtomicInteger();

    private volatile UUID gameId;
    private volatile UUID playerId;
    private volatile PlayableObjectsList priorityPlayable;
    private volatile UUID abandonedTableId;
    private volatile UUID abandonedGameId;
    private volatile GameMemory memory = new GameMemory();
    private volatile int playerCount;
    private volatile boolean resuming;
    private volatile boolean stackEmpty = true;

    GameFeed(ClientSession owner, ServerLink link, Lobby lobby, Sideboarding sideboarding, Chats chats) {
        this.owner = owner;
        this.link = link;
        this.lobby = lobby;
        this.sideboarding = sideboarding;
        this.chats = chats;
    }

    boolean active() {
        return gameId != null;
    }

    UUID playerId() {
        return playerId;
    }

    UUID game(JsonObject json) {
        String given = Json.string(json, "gameId", null);
        if (given != null) {
            return UUID.fromString(given);
        }
        if (gameId == null) {
            throw new IllegalStateException("No game in progress");
        }
        return gameId;
    }

    void answered() {
        priorityPlayable = null;
    }

    boolean endsWait(PlayerAction action) {
        if (action == PlayerAction.PASS_PRIORITY_UNTIL_STACK_RESOLVED) {
            return !stackEmpty;
        }
        return PASSES.contains(action);
    }

    void clear() {
        gameId = null;
        priorityPlayable = null;
        resuming = false;
        stackEmpty = true;
    }

    void leave() {
        Session s = link.sessionOrNull();
        UUID g = gameId;
        UUID between = sideboarding.table();
        sideboarding.reset();
        if (s != null && between != null) {
            abandonedTableId = between;
            s.leaveTable(link.roomId(), between);
        } else if (s != null && g != null) {
            abandonedGameId = g;
            s.sendPlayerAction(PlayerAction.CONCEDE, g, null);
            s.quitMatch(g);
        }
        clear();
        owner.forget("gameStarted", "game", "prompt", "sideboard");
    }

    void resumed() {
        UUID g = gameId;
        if (g == null || sideboarding.active()) {
            return;
        }
        resuming = true;
        int before = inits.get();
        owner.later(() -> {
            if (resuming && g.equals(gameId) && inits.get() == before && !sideboarding.active()) {
                clear();
                JsonObject o = Json.message("matchEnded");
                o.addProperty("text", "That game ended while you were away.");
                owner.send(o);
            }
        }, RESUME_SECONDS);
    }

    void onCallback(ClientCallback callback) {
        try {
            callback.decompressData();
            Object data = callback.getData();
            UUID abandoned = abandonedGameId;
            if (abandoned != null && abandoned.equals(callback.getObjectId())) {
                return;
            }
            switch (callback.getMethod()) {
                case START_GAME -> started((TableClientMessage) data);
                case SIDEBOARD -> {
                    TableClientMessage m = (TableClientMessage) data;
                    owner.run(() -> sideboarding.begin(m.getCurrentTableId(), m.getTime(), m.getDeck()));
                }
                case GAME_INIT -> {
                    gameId = callback.getObjectId();
                    initialised();
                    sendGame((GameView) data, null);
                    owner.run(() -> chats.joinGame(gameId));
                }
                case GAME_UPDATE -> sendGame((GameView) data, null);
                case GAME_UPDATE_AND_INFORM -> {
                    GameClientMessage m = (GameClientMessage) data;
                    sendGame(m.getGameView(), null);
                    JsonObject o = Json.message("waiting");
                    o.addProperty("text", ViewMapper.plain(m.getMessage()));
                    owner.send(o);
                }
                case GAME_INFORM_PERSONAL -> owner.info(((GameClientMessage) data).getMessage());
                case GAME_ERROR -> owner.error(String.valueOf(data));
                case GAME_SELECT, GAME_TARGET, GAME_ASK, GAME_PLAY_MANA, GAME_PLAY_XMANA, GAME_GET_AMOUNT,
                     GAME_GET_MULTI_AMOUNT, GAME_CHOOSE_CHOICE, GAME_CHOOSE_ABILITY, GAME_CHOOSE_PILE -> ask(callback.getMethod(), data);
                case GAME_OVER -> {
                    GameClientMessage m = (GameClientMessage) data;
                    JsonObject o = Json.message("gameOver");
                    o.addProperty("text", ViewMapper.plain(m.getMessage()));
                    owner.send(o);
                }
                case END_GAME_INFO -> {
                    GameEndView v = (GameEndView) data;
                    JsonObject o = Json.message("gameEnd");
                    o.addProperty("won", v.hasWon());
                    o.addProperty("gameInfo", ViewMapper.plain(v.getGameInfo()));
                    o.addProperty("matchInfo", ViewMapper.plain(v.getMatchInfo()));
                    gameId = null;
                    owner.send(o);
                }
                case CHATMESSAGE -> {
                    ChatMessage m = (ChatMessage) data;
                    memory.observeLog(ViewMapper.plain(m.getMessage()));
                    chats.receive(callback.getObjectId(), m);
                }
                case SHOW_USERMESSAGE -> userMessage((List<?>) data);
                case SERVER_MESSAGE -> owner.info(String.valueOf(data));
                default -> { }
            }
        } catch (Throwable e) {
            e.printStackTrace();
            owner.error("Callback " + callback.getMethod() + " failed: " + e.getMessage());
        }
    }

    private void started(TableClientMessage m) {
        if (m.getCurrentTableId() != null && m.getCurrentTableId().equals(abandonedTableId)) {
            abandonedGameId = m.getGameId();
            owner.run(() -> {
                Session s = link.sessionOrNull();
                if (s != null) {
                    s.joinGame(m.getGameId());
                    s.sendPlayerAction(PlayerAction.CONCEDE, m.getGameId(), null);
                    s.quitMatch(m.getGameId());
                }
            });
            return;
        }
        boolean known = m.getGameId().equals(gameId);
        lobby.stopWaiting();
        sideboarding.reset();
        gameId = m.getGameId();
        playerId = m.getPlayerId();
        if (!known) {
            memory = new GameMemory();
            playerCount = 0;
        }
        initialised();
        owner.run(() -> {
            if (!known) {
                JsonObject o = Json.message("gameStarted");
                o.addProperty("gameId", ViewMapper.str(m.getGameId()));
                o.addProperty("playerId", ViewMapper.str(m.getPlayerId()));
                Boolean online = lobby.online();
                if (online != null) {
                    o.addProperty("online", online);
                }
                owner.send(o);
            }
            Session s = link.sessionOrNull();
            if (s != null) {
                s.joinGame(m.getGameId());
            }
        });
    }

    private void initialised() {
        inits.incrementAndGet();
        if (resuming) {
            resuming = false;
            int asked = owner.promptCount();
            owner.later(() -> {
                if (owner.promptCount() == asked) {
                    owner.resendGameAndPrompt();
                }
            }, PROMPT_REPLAY_SECONDS);
        }
    }

    private void userMessage(List<?> data) {
        String text = String.join(" — ", data.stream().map(String::valueOf).toList());
        owner.info(text);
        if (data.size() > 1 && "Join Table".equals(data.get(0)) && String.valueOf(data.get(1)).contains("invalid deck")) {
            JsonArray problems = new JsonArray();
            String[] lines = ViewMapper.plain(String.valueOf(data.get(1))).split("\n");
            for (int i = 1; i < lines.length; i++) {
                if (!lines[i].isBlank() && !lines[i].startsWith("Select a deck")) {
                    JsonObject p = new JsonObject();
                    p.addProperty("line", "");
                    p.addProperty("reason", lines[i].trim());
                    problems.add(p);
                }
            }
            JsonObject o = Json.message("deckProblems");
            o.add("problems", problems);
            owner.send(o);
        }
    }

    private void ask(mage.interfaces.callback.ClientCallbackMethod method, Object data) {
        if (gameId == null) {
            return;
        }
        Prompts.Request request = Prompts.build(method, data, gameId, playerId, memory);
        if (method == mage.interfaces.callback.ClientCallbackMethod.GAME_SELECT) {
            priorityPlayable = request.view() == null ? null : request.view().getCanPlayObjects();
        }
        sendGame(request.view(), request.targets());
        JsonObject o = Json.message("prompt");
        o.add("prompt", request.prompt());
        owner.send(o);
    }

    private void sendGame(GameView view, Set<UUID> targets) {
        if (view == null || gameId == null) {
            return;
        }
        stackEmpty = view.getStack().isEmpty();
        PlayableObjectsList playable = priorityPlayable;
        if (playable != null && !playable.isEmpty()
                && (view.getCanPlayObjects() == null || view.getCanPlayObjects().isEmpty())) {
            view.setCanPlayObjects(playable);
        }
        playerCount = view.getPlayers().size();
        memory.observe(view);
        JsonObject o = Json.message("game");
        JsonObject state = new ViewMapper(gameId, playerId, targets, memory).game(view);
        state.addProperty("stateId", stateIds.incrementAndGet());
        o.add("state", state);
        owner.send(o);
    }
}
