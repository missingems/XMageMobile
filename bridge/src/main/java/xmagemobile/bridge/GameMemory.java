package xmagemobile.bridge;

import com.google.gson.JsonArray;
import com.google.gson.JsonObject;
import mage.view.CardView;
import mage.view.CommandObjectView;
import mage.view.CommanderView;
import mage.view.GameView;
import mage.view.PermanentView;
import mage.view.PlayerView;
import mage.view.StackAbilityView;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Stream;

final class GameMemory {

    private static final Pattern CASTS = Pattern.compile("^Commander (\\d+) times? played from the command zone");
    private static final Pattern DAMAGE = Pattern.compile("^Commander did (\\d+) combat damage to player (.+?)\\.?$");
    private static final Pattern CAST_LOG = Pattern.compile("^(.+?) casts (.+?) \\[[0-9a-f]{3}]");

    private static final class Commander {
        private String name;
        private String set;
        private String number;
        private int casts;
        private final Map<String, Integer> damage = new LinkedHashMap<>();
    }

    private final Map<UUID, Map<UUID, Commander>> commanders = new LinkedHashMap<>();
    private final Map<String, String> casters = new ConcurrentHashMap<>();
    private final Map<UUID, String> spellCasters = new ConcurrentHashMap<>();
    private final Map<UUID, UUID> firstPriority = new ConcurrentHashMap<>();

    void observeLog(String text) {
        Matcher m = CAST_LOG.matcher(text);
        if (m.find()) {
            casters.put(m.group(2), m.group(1));
        }
    }

    synchronized void observe(GameView view) {
        UUID priority = view.getPlayers().stream()
                .filter(PlayerView::hasPriority)
                .map(PlayerView::getPlayerId)
                .findFirst()
                .orElse(null);
        if (priority != null) {
            view.getStack().keySet().forEach(id -> firstPriority.putIfAbsent(id, priority));
        }
        for (PlayerView player : view.getPlayers()) {
            for (CommandObjectView object : player.getCommandObjectList()) {
                if (object instanceof CommanderView card) {
                    register(player.getPlayerId(), card);
                }
            }
        }
        for (PlayerView player : view.getPlayers()) {
            Stream.of(player.getCommandObjectList().stream().filter(CommanderView.class::isInstance).map(CommanderView.class::cast),
                            player.getBattlefield().values().stream(),
                            player.getGraveyard().values().stream(),
                            player.getExile().values().stream())
                    .flatMap(s -> s)
                    .forEach(card -> update(player.getPlayerId(), (CardView) card));
        }
        Stream.concat(view.getStack().values().stream(), view.getMyHand().values().stream())
                .forEach(card -> update(null, card));
    }

    private void register(UUID playerId, CardView card) {
        Commander commander = commanders.computeIfAbsent(playerId, id -> new LinkedHashMap<>())
                .computeIfAbsent(card.getId(), id -> new Commander());
        commander.name = card.getName();
        commander.set = card.getExpansionSetCode();
        commander.number = card.getCardNumber();
    }

    private void update(UUID holder, CardView card) {
        List<String> rules = card.getRules();
        if (rules == null) {
            return;
        }
        Commander commander = find(card.getId());
        for (String raw : rules) {
            if (raw == null || !raw.contains("Commander")) {
                continue;
            }
            String line = ViewMapper.plain(raw);
            Matcher casts = CASTS.matcher(line);
            Matcher damage = DAMAGE.matcher(line);
            boolean cast = casts.find();
            boolean hurt = damage.find();
            if (commander == null && (cast || hurt) && holder != null) {
                register(holder, card);
                commander = find(card.getId());
            }
            if (commander != null && cast) {
                commander.casts = Math.max(commander.casts, Integer.parseInt(casts.group(1)));
            }
            if (commander != null && hurt) {
                commander.damage.merge(damage.group(2), Integer.parseInt(damage.group(1)), Math::max);
            }
        }
    }

    private Commander find(UUID id) {
        return commanders.values().stream()
                .map(map -> map.get(id))
                .filter(Objects::nonNull)
                .findFirst()
                .orElse(null);
    }

    synchronized boolean hasCommanders() {
        return !commanders.isEmpty();
    }

    synchronized JsonArray commanders(UUID playerId, GameView view) {
        JsonArray array = new JsonArray();
        commanders.getOrDefault(playerId, Map.of()).forEach((id, c) -> {
            JsonObject o = new JsonObject();
            o.addProperty("id", id.toString());
            o.addProperty("name", c.name);
            o.addProperty("set", c.set);
            o.addProperty("number", c.number);
            o.addProperty("casts", c.casts);
            o.addProperty("tax", c.casts * 2);
            JsonArray damage = new JsonArray();
            c.damage.forEach((name, amount) -> view.getPlayers().stream()
                    .filter(p -> p.getName().equals(name))
                    .findFirst()
                    .ifPresent(p -> {
                        JsonObject d = new JsonObject();
                        d.addProperty("playerId", p.getPlayerId().toString());
                        d.addProperty("amount", amount);
                        damage.add(d);
                    }));
            o.add("damage", damage);
            array.add(o);
        });
        return array;
    }

    UUID controller(CardView card, GameView view) {
        if (card instanceof StackAbilityView ability) {
            CardView source = ability.getSourceCard();
            for (PlayerView p : view.getPlayers()) {
                if (p.getBattlefield().containsKey(source.getId())) {
                    return p.getPlayerId();
                }
            }
            if (!(source instanceof PermanentView)) {
                for (PlayerView p : view.getPlayers()) {
                    if (p.getGraveyard().containsKey(source.getId()) || p.getExile().containsKey(source.getId())
                            || p.getControlled() && view.getMyHand().containsKey(source.getId())
                            || p.getCommandObjectList().stream().anyMatch(o -> o.getId().equals(source.getId()))) {
                        return p.getPlayerId();
                    }
                }
            }
        } else {
            String name = spellCasters.computeIfAbsent(card.getId(),
                    id -> card.getName() == null ? null : casters.get(card.getName()));
            if (name != null) {
                for (PlayerView p : view.getPlayers()) {
                    if (p.getName().equals(name)) {
                        return p.getPlayerId();
                    }
                }
            }
        }
        return firstPriority.get(card.getId());
    }
}
