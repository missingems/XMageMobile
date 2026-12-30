package xmagemobile.bridge;

import com.google.gson.JsonArray;
import com.google.gson.JsonObject;
import mage.cards.decks.DeckCardInfo;
import mage.cards.decks.DeckCardLists;
import mage.constants.TableState;
import mage.remote.Session;
import mage.view.DeckView;
import mage.view.SimpleCardView;
import mage.view.TableView;

import java.util.ArrayList;
import java.util.Collection;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.ScheduledFuture;
import java.util.concurrent.TimeUnit;
import java.util.stream.Collectors;
import java.util.stream.Stream;

final class Sideboarding {

    private static final int MARGIN_SECONDS = 8;

    private final ClientSession owner;
    private final ServerLink link;

    private volatile DeckCardLists matchDeck;
    private volatile UUID tableId;
    private volatile ScheduledFuture<?> fallback;
    private volatile UUID betweenGamesTableId;
    private volatile ScheduledFuture<?> betweenGamesPoll;
    private volatile long deadlineNanos;

    Sideboarding(ClientSession owner, ServerLink link) {
        this.owner = owner;
        this.link = link;
    }

    void remember(DeckCardLists deck) {
        matchDeck = deck;
    }

    boolean active() {
        return tableId != null || betweenGamesTableId != null;
    }

    UUID table() {
        UUID id = tableId;
        return id != null ? id : betweenGamesTableId;
    }

    int remaining() {
        return (int) Math.max(0, TimeUnit.NANOSECONDS.toSeconds(deadlineNanos - System.nanoTime()));
    }

    void begin(UUID table, int seconds, DeckView held) {
        if (matchDeck == null && held != null) {
            matchDeck = restore(held);
        }
        DeckCardLists deck = matchDeck;
        if (deck == null || table == null) {
            return;
        }
        end();
        tableId = table;
        deadlineNanos = System.nanoTime() + TimeUnit.SECONDS.toNanos(seconds);
        watchBetweenGames(table);
        JsonObject o = Json.message("sideboard");
        o.addProperty("seconds", seconds);
        o.addProperty("deck", deck.getName());
        o.add("main", deckCards(deck.getCards()));
        o.add("sideboard", deckCards(deck.getSideboard()));
        owner.send(o);
        fallback = owner.later(() -> {
            if (table.equals(tableId)) {
                submit(table, matchDeck, true);
            }
        }, Math.max(1, seconds - MARGIN_SECONDS));
    }

    void reset() {
        end();
        stopWatching();
    }

    void resumed() {
        ScheduledFuture<?> f = fallback;
        if (f != null) {
            f.cancel(false);
        }
    }

    void submit(JsonObject json) {
        UUID table = tableId;
        DeckCardLists original = matchDeck;
        if (table == null || original == null) {
            reject("Sideboarding is already over.");
            return;
        }
        DeckCardLists deck = new DeckCardLists();
        deck.setName(original.getName());
        deck.setAuthor(original.getAuthor());
        deck.getCards().addAll(readCards(json.getAsJsonArray("main")));
        deck.getSideboard().addAll(readCards(json.getAsJsonArray("sideboard")));
        if (!cardTotals(deck).equals(cardTotals(original))) {
            reject("Only swap cards between your deck and sideboard.");
            return;
        }
        submit(table, deck, false);
    }

    private void submit(UUID table, DeckCardLists deck, boolean automatic) {
        Session s = link.sessionOrNull();
        if (s == null || deck == null) {
            return;
        }
        if (s.submitDeck(table, deck)) {
            end();
            matchDeck = deck;
            JsonObject o = Json.message("sideboardDone");
            o.addProperty("automatic", automatic);
            owner.send(o);
        } else {
            String reason = ViewMapper.plain(s.getLastError());
            reject(reason.isEmpty() ? "The server didn't accept this deck." : reason);
        }
    }

    private void reject(String text) {
        JsonObject o = Json.message("sideboardRejected");
        o.addProperty("text", text);
        owner.send(o);
    }

    private void end() {
        tableId = null;
        ScheduledFuture<?> f = fallback;
        fallback = null;
        if (f != null) {
            f.cancel(false);
        }
    }

    private void watchBetweenGames(UUID table) {
        stopWatching();
        betweenGamesTableId = table;
        betweenGamesPoll = owner.every(this::pollBetweenGames, 3, 3);
    }

    private void stopWatching() {
        betweenGamesTableId = null;
        ScheduledFuture<?> f = betweenGamesPoll;
        betweenGamesPoll = null;
        if (f != null) {
            f.cancel(false);
        }
    }

    private void pollBetweenGames() {
        Session s = link.sessionOrNull();
        UUID id = betweenGamesTableId;
        if (s == null || id == null) {
            return;
        }
        Optional<TableView> found = s.getTable(link.roomId(), id);
        if (!id.equals(betweenGamesTableId) || !s.isConnected()) {
            return;
        }
        if (found.isEmpty() || found.get().getTableState() == TableState.FINISHED) {
            reset();
            JsonObject o = Json.message("matchEnded");
            o.addProperty("text", "Your opponent left the match.");
            owner.send(o);
        }
    }

    private static DeckCardLists restore(DeckView view) {
        Set<String> wanted = Stream.of(view.getCards().values(), view.getSideboard().values())
                .flatMap(Collection::stream)
                .map(card -> card.getExpansionSetCode() + ":" + card.getCardNumber())
                .collect(Collectors.toSet());
        Map<String, String> names = CardIndex.names(wanted);
        if (names.size() != wanted.size()) {
            return null;
        }
        DeckCardLists deck = new DeckCardLists();
        deck.setName(view.getName());
        for (SimpleCardView card : view.getCards().values()) {
            deck.getCards().add(restore(card, names));
        }
        for (SimpleCardView card : view.getSideboard().values()) {
            deck.getSideboard().add(restore(card, names));
        }
        return deck;
    }

    private static DeckCardInfo restore(SimpleCardView card, Map<String, String> names) {
        String name = names.get(card.getExpansionSetCode() + ":" + card.getCardNumber());
        return new DeckCardInfo(name, card.getCardNumber(), card.getExpansionSetCode(), 1);
    }

    private static JsonArray deckCards(List<DeckCardInfo> cards) {
        Map<String, DeckCardInfo> merged = new LinkedHashMap<>();
        Map<String, Integer> counts = new LinkedHashMap<>();
        for (DeckCardInfo card : cards) {
            String key = card.getSetCode() + "/" + card.getCardNumber() + "/" + card.getCardName();
            merged.putIfAbsent(key, card);
            counts.merge(key, card.getAmount(), Integer::sum);
        }
        JsonArray array = new JsonArray();
        merged.forEach((key, card) -> {
            JsonObject o = new JsonObject();
            o.addProperty("name", card.getCardName());
            o.addProperty("set", card.getSetCode());
            o.addProperty("number", card.getCardNumber());
            o.addProperty("count", counts.get(key));
            array.add(o);
        });
        return array;
    }

    private static List<DeckCardInfo> readCards(JsonArray array) {
        List<DeckCardInfo> cards = new ArrayList<>();
        if (array == null) {
            return cards;
        }
        for (var element : array) {
            JsonObject o = element.getAsJsonObject();
            int count = Json.integer(o, "count", 0);
            if (count > 0) {
                cards.add(new DeckCardInfo(o.get("name").getAsString(), o.get("number").getAsString(), o.get("set").getAsString(), count));
            }
        }
        return cards;
    }

    private static Map<String, Integer> cardTotals(DeckCardLists deck) {
        Map<String, Integer> totals = new HashMap<>();
        for (List<DeckCardInfo> list : List.of(deck.getCards(), deck.getSideboard())) {
            for (DeckCardInfo card : list) {
                totals.merge(card.getSetCode() + "/" + card.getCardNumber() + "/" + card.getCardName(), card.getAmount(), Integer::sum);
            }
        }
        return totals;
    }
}
