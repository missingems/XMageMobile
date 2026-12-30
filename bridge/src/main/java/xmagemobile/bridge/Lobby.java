package xmagemobile.bridge;

import com.google.gson.JsonArray;
import com.google.gson.JsonObject;
import mage.cards.decks.DeckCardLists;
import mage.constants.MatchBufferTime;
import mage.constants.MatchTimeLimit;
import mage.constants.MultiplayerAttackOption;
import mage.constants.RangeOfInfluence;
import mage.constants.TableState;
import mage.game.match.MatchOptions;
import mage.players.PlayerType;
import mage.remote.MageRemoteException;
import mage.remote.Session;
import mage.view.GameTypeView;
import mage.view.RoomUsersView;
import mage.view.SeatView;
import mage.view.TableView;
import mage.view.UsersView;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.concurrent.ScheduledFuture;

final class Lobby {

    private static final int MAX_SEATS = 4;

    private final ClientSession owner;
    private final ServerLink link;
    private final DeckLibrary decks;
    private final Sideboarding sideboarding;
    private final Chats chats;

    private volatile UUID waitingTableId;
    private volatile boolean waitingAsOwner;
    private volatile boolean startRequested;
    private volatile boolean startsWhenFull;
    private volatile Boolean online;
    private volatile ScheduledFuture<?> waitingPoll;
    private volatile ScheduledFuture<?> tablesPoll;

    Lobby(ClientSession owner, ServerLink link, DeckLibrary decks, Sideboarding sideboarding, Chats chats) {
        this.owner = owner;
        this.link = link;
        this.decks = decks;
        this.sideboarding = sideboarding;
        this.chats = chats;
    }

    boolean waiting() {
        return waitingTableId != null;
    }

    Boolean online() {
        return online;
    }

    void forgetMatch() {
        online = null;
    }

    void startAIGame(JsonObject json) {
        Session s = link.session();
        leaveTable();
        int wanted = Math.max(1, Json.integer(json, "opponents", 1));
        String typeName = Json.string(json, "gameType", wanted > 1 ? GameTypes.FREE_FOR_ALL : GameTypes.DUEL);
        GameTypeView gameType = gameType(s, typeName);
        if (gameType == null) {
            return;
        }
        int opponents = Math.clamp(wanted, Math.max(1, gameType.getMinPlayers() - 1), Math.min(MAX_SEATS, gameType.getMaxPlayers()) - 1);
        Optional<PlayerType> ai = computer(s);
        if (ai.isEmpty()) {
            owner.error("This server doesn't allow games against the computer.");
            return;
        }
        boolean commander = GameTypes.isCommander(typeName);
        Optional<DeckCardLists> mine = deck(json, commander);
        if (mine.isEmpty()) {
            return;
        }
        List<String> names = Json.strings(json, "opponentDecks");
        if (names.isEmpty()) {
            names = Arrays.asList(Json.string(json, "opponentDeck", null));
        }
        List<DeckCardLists> theirs = computerDecks(names, opponents, commander);
        if (theirs == null) {
            return;
        }

        MatchOptions options = options(owner.username() + " vs Computer", typeName,
                offeredDeckType(s, Json.string(json, "deckType", null), commander ? GameTypes.FREEFORM_COMMANDER_DECK : GameTypes.FREEFORM_DECK));
        options.getPlayerTypes().add(PlayerType.HUMAN);
        theirs.forEach(d -> options.getPlayerTypes().add(ai.get()));

        TableView table = s.createTable(link.roomId(), options);
        if (table == null) {
            owner.error("Server refused to create a table: " + ViewMapper.plain(s.getLastError()));
            return;
        }
        UUID tableId = table.getTableId();
        if (!s.joinTable(link.roomId(), tableId, owner.username(), PlayerType.HUMAN, 1, mine.get(), "")) {
            owner.error(joinFailure(s, mine.get().getName()));
            s.removeTable(link.roomId(), tableId);
            return;
        }
        if (!seatComputers(s, tableId, ai.get(), theirs, "")) {
            return;
        }
        sideboarding.remember(mine.get());
        online = false;
        chats.joinTable(tableId);
        JsonObject o = Json.message("tableReady");
        o.addProperty("deck", mine.get().getName());
        o.addProperty("opponentDeck", theirs.get(0).getName());
        o.add("opponentDecks", ViewMapper.strings(theirs.stream().map(DeckCardLists::getName).toList()));
        owner.send(o);
        if (!s.startMatch(link.roomId(), tableId)) {
            owner.error("Couldn't start the match: " + ViewMapper.plain(s.getLastError()));
        }
    }

    void createTable(JsonObject json) {
        Session s = link.session();
        leaveTable();
        int wanted = Math.clamp(Json.integer(json, "seats", 2), 2, MAX_SEATS);
        String typeName = Json.string(json, "gameType", wanted > 2 ? GameTypes.FREE_FOR_ALL : GameTypes.DUEL);
        GameTypeView gameType = gameType(s, typeName);
        if (gameType == null) {
            return;
        }
        int seats = Math.clamp(wanted, Math.max(2, gameType.getMinPlayers()), Math.min(MAX_SEATS, gameType.getMaxPlayers()));
        int computers = Math.clamp(Json.integer(json, "computers", 0), 0, seats - 1);
        boolean commander = GameTypes.isCommander(typeName);
        Optional<PlayerType> ai = computer(s);
        if (computers > 0 && ai.isEmpty()) {
            owner.error("This server doesn't allow games against the computer.");
            return;
        }
        Optional<DeckCardLists> mine = deck(json, commander);
        if (mine.isEmpty()) {
            return;
        }
        String deckType = offeredDeckType(s, Json.string(json, "deckType", null), GameTypes.deckType(typeName));
        List<String> named = Json.strings(json, "computerDecks");
        List<DeckCardLists> theirs = computerDecks(named, GameTypes.takesAnyDeck(deckType) ? computers : Math.min(computers, named.size()), commander);
        if (theirs == null) {
            return;
        }
        while (theirs.size() < computers) {
            theirs.add(mine.get());
        }
        String name = Json.string(json, "name", null);
        String password = Json.string(json, "password", "");
        MatchOptions options = options(name == null || name.isBlank() ? owner.username() + "'s table" : name, typeName, deckType);
        for (int i = 0; i < seats; i++) {
            options.getPlayerTypes().add(i < seats - computers ? PlayerType.HUMAN : ai.get());
        }
        options.setWinsNeeded(Json.integer(json, "bestOf", 1) >= 3 ? 2 : 1);
        options.setRated(Json.bool(json, "rated", false));
        options.setMatchTimeLimit(timeLimit(Json.integer(json, "minutes", 0)));
        options.setMatchBufferTime(bufferTime(Json.integer(json, "bufferSeconds", 0)));
        options.setPassword(password);

        TableView table = s.createTable(link.roomId(), options);
        if (table == null) {
            owner.error("Server refused to create a table: " + ViewMapper.plain(s.getLastError()));
            return;
        }
        UUID tableId = table.getTableId();
        if (!s.joinTable(link.roomId(), tableId, owner.username(), PlayerType.HUMAN, 1, mine.get(), password)) {
            owner.error(joinFailure(s, mine.get().getName()));
            s.removeTable(link.roomId(), tableId);
            return;
        }
        if (computers > 0 && !seatComputers(s, tableId, ai.get(), theirs, password)) {
            return;
        }
        sideboarding.remember(mine.get());
        online = true;
        startWaiting(tableId, true, Json.bool(json, "autoStart", true));
    }

    void joinTable(JsonObject json) {
        Session s = link.session();
        leaveTable();
        UUID tableId = UUID.fromString(json.get("tableId").getAsString());
        boolean commander = s.getTable(link.roomId(), tableId)
                .map(t -> GameTypes.isCommander(t.getGameType()))
                .orElse(false);
        Optional<DeckCardLists> mine = deck(json, commander);
        if (mine.isEmpty()) {
            return;
        }
        if (!s.joinTable(link.roomId(), tableId, owner.username(), PlayerType.HUMAN, 1, mine.get(), Json.string(json, "password", ""))) {
            owner.error(joinFailure(s, mine.get().getName()));
            return;
        }
        sideboarding.remember(mine.get());
        online = true;
        startWaiting(tableId, false, false);
    }

    void leaveTable() {
        UUID id = waitingTableId;
        boolean wasOwner = waitingAsOwner;
        stopWaiting();
        owner.forget("tableWaiting");
        Session s = link.sessionOrNull();
        if (s != null && id != null) {
            if (wasOwner) {
                s.removeTable(link.roomId(), id);
            } else {
                s.leaveTable(link.roomId(), id);
            }
        }
    }

    void stopWaiting() {
        ScheduledFuture<?> f = waitingPoll;
        waitingPoll = null;
        waitingTableId = null;
        if (f != null) {
            f.cancel(false);
        }
    }

    void resumed() {
        UUID id = waitingTableId;
        if (id != null) {
            chats.joinTable(id);
        }
    }

    void watchTables(boolean on) {
        stopWatchingTables();
        if (on) {
            tablesPoll = owner.every(this::sendTables, 0, 4);
        }
    }

    void stopWatchingTables() {
        ScheduledFuture<?> f = tablesPoll;
        tablesPoll = null;
        if (f != null) {
            f.cancel(false);
        }
    }

    private void startWaiting(UUID tableId, boolean asOwner, boolean autoStart) {
        stopWaiting();
        waitingTableId = tableId;
        waitingAsOwner = asOwner;
        startRequested = false;
        startsWhenFull = autoStart;
        chats.joinTable(tableId);
        waitingPoll = owner.every(this::pollWaiting, 0, 2);
    }

    private void pollWaiting() {
        Session s = link.sessionOrNull();
        UUID id = waitingTableId;
        if (s == null || id == null) {
            return;
        }
        Optional<TableView> found = s.getTable(link.roomId(), id);
        if (!id.equals(waitingTableId) || link.sessionOrNull() != s) {
            return;
        }
        if (found.isEmpty()) {
            if (!s.isConnected()) {
                return;
            }
            stopWaiting();
            JsonObject o = Json.message("tableClosed");
            o.addProperty("text", "The table was closed.");
            owner.send(o);
            return;
        }
        TableView t = found.get();
        JsonObject o = Json.message("tableWaiting");
        o.add("table", table(t, ratings(s, link.roomId())));
        o.addProperty("isOwner", waitingAsOwner);
        owner.send(o);
        if (startsWhenFull && waitingAsOwner && t.getTableState() == TableState.READY_TO_START) {
            start(s, id);
        }
    }

    void startTable() {
        Session s = link.session();
        UUID id = waitingTableId;
        if (id == null || !waitingAsOwner) {
            owner.error("Only the player who opened the table can start it.");
            return;
        }
        start(s, id);
    }

    private void start(Session s, UUID id) {
        if (startRequested) {
            return;
        }
        startRequested = true;
        if (!s.startMatch(link.roomId(), id)) {
            startRequested = false;
            owner.error("Couldn't start the match: " + ViewMapper.plain(s.getLastError()));
        }
    }

    private void sendTables() {
        Session s = link.sessionOrNull();
        UUID room = link.roomId();
        if (s == null || room == null || tablesPoll == null) {
            return;
        }
        Collection<TableView> all;
        try {
            all = s.getTables(room);
        } catch (MageRemoteException e) {
            return;
        }
        UUID mine = waitingTableId;
        Map<String, Integer> ratings = ratings(s, room);
        JsonArray list = new JsonArray();
        all.stream()
                .filter(t -> !t.isTournament() && !t.isLimited())
                .filter(t -> t.getSeats().size() >= 2 && t.getSeats().size() <= MAX_SEATS)
                .filter(t -> t.getTableState() == TableState.WAITING)
                .filter(t -> freeSeats(t) > 0)
                .filter(t -> !t.getTableId().equals(mine))
                .sorted(Comparator.comparing(TableView::getCreateTime, Comparator.nullsLast(Comparator.reverseOrder())))
                .forEach(t -> list.add(table(t, ratings)));
        JsonObject o = Json.message("tables");
        o.add("tables", list);
        o.addProperty("rating", ratings.get(owner.username()));
        JsonArray players = new JsonArray();
        ratings.entrySet().stream()
                .sorted(Map.Entry.<String, Integer>comparingByValue().reversed())
                .forEach(entry -> {
                    JsonObject player = new JsonObject();
                    player.addProperty("name", entry.getKey());
                    player.addProperty("rating", entry.getValue());
                    players.add(player);
                });
        o.add("players", players);
        owner.send(o);
    }

    private GameTypeView gameType(Session s, String name) {
        Optional<GameTypeView> found = s.getGameTypes().stream()
                .filter(t -> t.getName().equals(name))
                .findFirst();
        if (found.isEmpty()) {
            owner.error("This server has no " + name + " games.");
        }
        return found.orElse(null);
    }

    private static Optional<PlayerType> computer(Session s) {
        List<PlayerType> offered = Arrays.asList(s.getPlayerTypes());
        return java.util.stream.Stream.of(PlayerType.COMPUTER_MAD, PlayerType.COMPUTER_MONTE_CARLO)
                .filter(offered::contains)
                .findFirst();
    }

    private static String offeredDeckType(Session s, String requested, String fallback) {
        String[] offered = s.getDeckTypes();
        List<String> types = offered == null ? List.of() : Arrays.asList(offered);
        if (requested != null && types.contains(requested)) {
            return requested;
        }
        return types.contains(fallback) ? fallback : GameTypes.FREEFORM_DECK;
    }

    private static MatchOptions options(String name, String gameType, String deckType) {
        MatchOptions options = new MatchOptions(name, gameType, false);
        options.setDeckType(deckType);
        options.setLimited(false);
        options.setAttackOption(MultiplayerAttackOption.MULTIPLE);
        options.setRange(RangeOfInfluence.ALL);
        options.setWinsNeeded(1);
        options.setMatchTimeLimit(MatchTimeLimit.NONE);
        options.setQuitRatio(100);
        options.setMinimumRating(0);
        return options;
    }

    static MatchTimeLimit timeLimit(int minutes) {
        return Arrays.stream(MatchTimeLimit.values())
                .filter(limit -> limit.getPrioritySecs() >= minutes * 60)
                .findFirst()
                .orElse(MatchTimeLimit.MIN_120);
    }

    static MatchBufferTime bufferTime(int seconds) {
        return Arrays.stream(MatchBufferTime.values())
                .filter(buffer -> buffer.getBufferSecs() >= seconds)
                .findFirst()
                .orElse(MatchBufferTime.SEC__30);
    }

    private Optional<DeckCardLists> deck(JsonObject json, boolean commander) {
        String text = Json.string(json, "deckText", null);
        if (text != null) {
            DeckText.Result result = DeckText.parse(text, Json.string(json, "deckName", null));
            List<DeckText.Problem> problems = new ArrayList<>(result.problems());
            if (commander && problems.isEmpty() && result.deck().getSideboard().isEmpty()) {
                problems.add(new DeckText.Problem("", "No commander found. Put it under a line that says Commander."));
            }
            if (!problems.isEmpty()) {
                deckProblems(problems);
                return Optional.empty();
            }
            return Optional.of(result.deck());
        }
        String name = Json.string(json, "deck", null);
        return load(name != null ? name : decks.randomName(commander ? "Commander" : "AI"));
    }

    private Optional<DeckCardLists> load(String name) {
        Optional<DeckCardLists> deck = decks.load(name);
        if (deck.isEmpty()) {
            owner.error("Couldn't load deck " + name);
        }
        return deck;
    }

    private List<DeckCardLists> computerDecks(List<String> names, int count, boolean commander) {
        List<DeckCardLists> loaded = new ArrayList<>();
        for (int i = 0; i < count; i++) {
            String name = i < names.size() ? names.get(i) : null;
            Optional<DeckCardLists> deck = load(name != null ? name : decks.randomName(commander ? "Commander" : "AI"));
            if (deck.isEmpty()) {
                return null;
            }
            loaded.add(deck.get());
        }
        return loaded;
    }

    private void deckProblems(List<DeckText.Problem> problems) {
        JsonObject o = Json.message("deckProblems");
        JsonArray array = new JsonArray();
        for (DeckText.Problem problem : problems) {
            JsonObject p = new JsonObject();
            p.addProperty("line", problem.line());
            p.addProperty("reason", problem.reason());
            array.add(p);
        }
        o.add("problems", array);
        owner.send(o);
    }

    private boolean seatComputers(Session s, UUID tableId, PlayerType ai, List<DeckCardLists> theirs, String password) {
        for (int i = 0; i < theirs.size(); i++) {
            String name = theirs.size() == 1 ? "Computer" : "Computer " + (i + 1);
            if (!s.joinTable(link.roomId(), tableId, name, ai, 4, theirs.get(i), password)) {
                owner.error("Couldn't seat the computer (" + ai + ") with " + theirs.get(i).getName() + ": " + ViewMapper.plain(s.getLastError()));
                s.removeTable(link.roomId(), tableId);
                return false;
            }
        }
        return true;
    }

    private static String joinFailure(Session s, String deck) {
        String reason = ViewMapper.plain(s.getLastError());
        return reason.isEmpty() ? "Couldn't join the table with " + deck + "." : "Couldn't join the table: " + reason;
    }

    private static long freeSeats(TableView t) {
        return t.getSeats().stream()
                .filter(seat -> seat.getPlayerName().isEmpty() && seat.getPlayerType() == PlayerType.HUMAN)
                .count();
    }

    private static Map<String, Integer> ratings(Session s, UUID room) {
        Map<String, Integer> ratings = new LinkedHashMap<>();
        try {
            for (RoomUsersView roomUsers : s.getRoomUsers(room)) {
                for (UsersView user : roomUsers.getUsersView()) {
                    if (user.getConstructedRating() > 0) {
                        ratings.put(user.getUserName(), user.getConstructedRating());
                    }
                }
            }
        } catch (MageRemoteException e) {
            return ratings;
        }
        return ratings;
    }

    private static JsonObject table(TableView t, Map<String, Integer> ratings) {
        JsonObject o = new JsonObject();
        o.addProperty("id", t.getTableId().toString());
        o.addProperty("name", ViewMapper.plain(t.getTableName()));
        String controller = t.getControllerName() == null ? "" : t.getControllerName();
        int comma = controller.indexOf(", ");
        String owner = comma >= 0 ? controller.substring(0, comma) : controller;
        o.addProperty("owner", owner);
        o.addProperty("ownerRating", ratings.get(owner));
        o.addProperty("gameType", t.getGameType());
        o.addProperty("commander", GameTypes.isCommander(t.getGameType()));
        o.addProperty("deckType", t.getDeckType());
        o.addProperty("state", t.getTableState().name());
        o.addProperty("info", ViewMapper.plain(t.getAdditionalInfoShort()));
        o.addProperty("passworded", t.isPassworded());
        o.addProperty("rated", t.isRated());
        o.addProperty("skill", t.getSkillLevel() == null ? null : t.getSkillLevel().toString());
        o.addProperty("createdAt", t.getCreateTime() == null ? 0 : t.getCreateTime().getTime());
        o.addProperty("freeSeats", freeSeats(t));
        JsonArray seats = new JsonArray();
        for (SeatView seat : t.getSeats()) {
            JsonObject so = new JsonObject();
            so.addProperty("name", seat.getPlayerName());
            so.addProperty("rating", ratings.get(seat.getPlayerName()));
            so.addProperty("type", seat.getPlayerType() == null ? null : seat.getPlayerType().toString());
            seats.add(so);
        }
        o.add("seats", seats);
        return o;
    }
}
