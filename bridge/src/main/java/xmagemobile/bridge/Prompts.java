package xmagemobile.bridge;

import com.google.gson.JsonArray;
import com.google.gson.JsonObject;
import mage.choices.Choice;
import mage.interfaces.callback.ClientCallbackMethod;
import mage.util.MultiAmountMessage;
import mage.view.AbilityPickerView;
import mage.view.CardsView;
import mage.view.CombatGroupView;
import mage.view.GameClientMessage;
import mage.view.GameView;

import java.io.Serializable;
import java.util.Collection;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

final class Prompts {

    record Request(JsonObject prompt, GameView view, Set<UUID> targets) {
    }

    private Prompts() {
    }

    static Request build(ClientCallbackMethod method, Object data, UUID gameId, UUID playerId, GameMemory memory) {
        if (method == ClientCallbackMethod.GAME_CHOOSE_ABILITY) {
            AbilityPickerView v = (AbilityPickerView) data;
            JsonObject p = prompt("ability", gameId, v.getMessage(), null);
            JsonArray choices = new JsonArray();
            for (Map.Entry<UUID, String> e : v.getChoices().entrySet()) {
                choices.add(choiceItem(e.getKey().toString(), e.getValue()));
            }
            p.add("choices", choices);
            return new Request(p, v.getGameView(), null);
        }
        GameClientMessage m = (GameClientMessage) data;
        GameView view = m.getGameView();
        Map<String, Serializable> options = m.getOptions();
        Set<UUID> targets = null;
        JsonObject p;
        switch (method) {
            case GAME_SELECT -> {
                targets = combatChoices(options, view);
                p = prompt("select", gameId, m.getMessage(), options);
                p.addProperty("doneLabel", label(options, "UI.right.btn.text", "Done"));
                String mode = options != null && options.containsKey("possibleAttackers") ? "attack"
                        : options != null && options.containsKey("possibleBlockers") ? "block" : "priority";
                p.addProperty("mode", mode);
                p.addProperty("isPriority", mode.equals("priority"));
                return new Request(p, view, targets);
            }
            case GAME_TARGET -> {
                targets = targetsOf(m);
                p = prompt("target", gameId, m.getMessage(), options);
                p.addProperty("required", m.isFlag());
                JsonArray ids = new JsonArray();
                targets.forEach(id -> ids.add(id.toString()));
                p.add("targetIds", ids);
                CardsView cards = m.getCardsView1();
                if (cards != null && !cards.isEmpty()) {
                    p.add("cards", new ViewMapper(gameId, playerId, targets, memory).cards(cards, view, null));
                }
            }
            case GAME_ASK -> {
                p = prompt("ask", gameId, m.getMessage(), options);
                p.addProperty("yesLabel", label(options, "UI.left.btn.text", "Yes"));
                p.addProperty("noLabel", label(options, "UI.right.btn.text", "No"));
            }
            case GAME_PLAY_MANA -> {
                p = prompt("mana", gameId, m.getMessage(), options);
                if (view != null && view.getSpecial() && !p.has("specialLabel")) {
                    p.addProperty("specialLabel", ViewMapper.specialPaymentLabel(view));
                }
            }
            case GAME_PLAY_XMANA -> p = prompt("xmana", gameId, m.getMessage(), options);
            case GAME_GET_AMOUNT -> {
                p = prompt("amount", gameId, m.getMessage(), options);
                p.addProperty("min", m.getMin());
                p.addProperty("max", m.getMax());
            }
            case GAME_GET_MULTI_AMOUNT -> {
                p = prompt("multiAmount", gameId, m.getMessage(), options);
                p.addProperty("min", m.getMin());
                p.addProperty("max", m.getMax());
                JsonArray rows = new JsonArray();
                for (MultiAmountMessage row : m.getMessages()) {
                    JsonObject r = new JsonObject();
                    r.addProperty("label", ViewMapper.plain(row.message));
                    r.addProperty("min", row.min);
                    r.addProperty("max", row.max);
                    r.addProperty("value", row.defaultValue);
                    rows.add(r);
                }
                p.add("rows", rows);
            }
            case GAME_CHOOSE_CHOICE -> {
                Choice choice = m.getChoice();
                String text = choice.getMessage();
                if (choice.getSubMessage() != null && !choice.getSubMessage().isEmpty()) {
                    text = text + "\n" + choice.getSubMessage();
                }
                p = prompt("choice", gameId, text, options);
                p.addProperty("required", choice.isRequired());
                JsonArray choices = new JsonArray();
                if (choice.isKeyChoice()) {
                    for (Map.Entry<String, String> e : choice.getKeyChoices().entrySet()) {
                        choices.add(choiceItem(e.getKey(), e.getValue()));
                    }
                } else {
                    for (String c : choice.getChoices()) {
                        choices.add(choiceItem(c, c));
                    }
                }
                p.add("choices", choices);
            }
            case GAME_CHOOSE_PILE -> {
                ViewMapper mapper = new ViewMapper(gameId, playerId, null, memory);
                p = prompt("pile", gameId, m.getMessage(), options);
                p.add("pile1", mapper.cards(m.getCardsView1(), view, null));
                p.add("pile2", mapper.cards(m.getCardsView2(), view, null));
            }
            default -> throw new IllegalArgumentException("Not a prompt: " + method);
        }
        p.add("mode", null);
        p.addProperty("isPriority", false);
        return new Request(p, view, targets);
    }

    private static Set<UUID> combatChoices(Map<String, Serializable> options, GameView view) {
        Set<UUID> ids = new LinkedHashSet<>();
        if (options == null) {
            return ids;
        }
        boolean attacking = options.get("possibleAttackers") instanceof Collection<?>;
        boolean blocking = options.get("possibleBlockers") instanceof Collection<?>;
        for (String key : List.of("possibleAttackers", "possibleBlockers")) {
            if (options.get(key) instanceof Collection<?> possible) {
                for (Object id : possible) {
                    if (id instanceof UUID uuid) {
                        ids.add(uuid);
                    }
                }
            }
        }
        if (view != null && view.getCombat() != null) {
            for (CombatGroupView group : view.getCombat()) {
                if (attacking) {
                    ids.addAll(group.getAttackers().keySet());
                }
                if (blocking) {
                    ids.addAll(group.getBlockers().keySet());
                }
            }
        }
        return ids;
    }

    private static Set<UUID> targetsOf(GameClientMessage m) {
        Set<UUID> targets = new LinkedHashSet<>();
        if (m.getTargets() != null) {
            targets.addAll(m.getTargets());
        }
        if (m.getOptions() != null && m.getOptions().get("possibleTargets") instanceof Collection<?> possible) {
            for (Object id : possible) {
                if (id instanceof UUID uuid) {
                    targets.add(uuid);
                }
            }
        }
        return targets;
    }

    private static JsonObject prompt(String kind, UUID gameId, String text, Map<String, Serializable> options) {
        JsonObject p = new JsonObject();
        p.addProperty("kind", kind);
        p.addProperty("gameId", ViewMapper.str(gameId));
        p.addProperty("message", ViewMapper.promptText(text));
        if (options != null) {
            Object special = options.get("specialButton") instanceof String s ? s : options.get("UI.special.btn.text");
            if (special instanceof String label) {
                p.addProperty("specialLabel", ViewMapper.plain(label));
            }
        }
        return p;
    }

    private static String label(Map<String, Serializable> options, String key, String fallback) {
        if (options != null && options.get(key) instanceof String s && !s.isEmpty()) {
            return ViewMapper.plain(s);
        }
        return fallback;
    }

    private static JsonObject choiceItem(String id, String label) {
        JsonObject o = new JsonObject();
        o.addProperty("id", id);
        o.addProperty("label", ViewMapper.plain(label));
        return o;
    }
}
