package xmagemobile.bridge;

import com.google.gson.JsonArray;
import com.google.gson.JsonObject;
import mage.ObjectColor;
import mage.view.CardView;
import mage.view.CardsView;
import mage.view.CombatGroupView;
import mage.view.CommandObjectView;
import mage.view.CounterView;
import mage.view.GameView;
import mage.view.LookedAtView;
import mage.view.ManaPoolView;
import mage.view.PermanentView;
import mage.view.PlayerView;
import mage.view.RevealedView;
import mage.view.SimpleCardView;
import mage.view.SimpleCardsView;
import mage.view.StackAbilityView;

import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

final class ViewMapper {

    private static final Pattern TAGS = Pattern.compile("<[^>]+>");

    private final UUID gameId;
    private final UUID myPlayerId;
    private final Set<UUID> targets;
    private final GameMemory memory;

    ViewMapper(UUID gameId, UUID myPlayerId, Set<UUID> targets, GameMemory memory) {
        this.memory = memory;
        this.gameId = gameId;
        this.myPlayerId = myPlayerId;
        this.targets = targets == null ? Set.of() : targets;
    }

    JsonObject game(GameView view) {
        JsonObject o = new JsonObject();
        o.addProperty("gameId", str(gameId));
        o.addProperty("turn", view.getTurn());
        o.addProperty("phase", view.getPhase() == null ? null : view.getPhase().name());
        o.addProperty("step", view.getStep() == null ? null : view.getStep().name());
        o.addProperty("activePlayerId", str(view.getActivePlayerId()));
        o.addProperty("isPlayer", view.isPlayer());

        UUID priorityId = null;
        JsonArray players = new JsonArray();
        for (PlayerView p : view.getPlayers()) {
            if (p.hasPriority()) {
                priorityId = p.getPlayerId();
            }
            players.add(player(p, view));
        }
        o.addProperty("priorityPlayerId", str(priorityId));
        o.add("players", players);
        o.add("hand", cards(view.getMyHand(), view, null));
        o.add("stack", stack(view));

        JsonArray combat = new JsonArray();
        for (CombatGroupView group : view.getCombat()) {
            JsonObject g = new JsonObject();
            g.add("attackerIds", ids(group.getAttackers().keySet()));
            g.add("blockerIds", ids(group.getBlockers().keySet()));
            g.addProperty("defenderId", str(group.getDefenderId()));
            g.addProperty("defenderName", group.getDefenderName());
            g.addProperty("blocked", group.isBlocked());
            combat.add(g);
        }
        o.add("combat", combat);
        o.add("revealed", revealed(view));
        o.addProperty("commander", memory.hasCommanders());
        return o;
    }

    private JsonArray stack(GameView view) {
        JsonArray a = new JsonArray();
        for (CardView c : view.getStack().values()) {
            JsonObject o = card(c, view, memory.controller(c, view));
            UUID source = c.getId();
            if (c instanceof StackAbilityView ability) {
                CardView from = ability.getSourceCard();
                source = from.getId();
                o.addProperty("sourceName", from.getName());
                if (from.getExpansionSetCode() != null && !from.getExpansionSetCode().isEmpty()) {
                    o.addProperty("set", from.getExpansionSetCode());
                    o.addProperty("number", from.getCardNumber());
                }
            }
            o.addProperty("sourceId", str(source));
            a.add(o);
        }
        return a;
    }

    private JsonArray revealed(GameView view) {
        JsonArray groups = new JsonArray();
        if (view.getRevealed() != null) {
            for (RevealedView r : view.getRevealed()) {
                groups.add(group("revealed", r.getName(), cards(r.getCards(), view, null)));
            }
        }
        if (view.getLookedAt() != null) {
            for (LookedAtView l : view.getLookedAt()) {
                groups.add(group("lookedAt", l.getName(), simple(l.getCards())));
            }
        }
        if (view.getOpponentHands() != null) {
            for (Map.Entry<String, SimpleCardsView> e : view.getOpponentHands().entrySet()) {
                groups.add(group("hand", e.getKey(), simple(e.getValue())));
            }
        }
        return groups;
    }

    private static JsonObject group(String kind, String title, JsonArray cards) {
        JsonObject g = new JsonObject();
        g.addProperty("kind", kind);
        g.addProperty("title", promptText(title));
        g.add("cards", cards);
        return g;
    }

    private static JsonArray simple(SimpleCardsView cards) {
        JsonArray a = new JsonArray();
        if (cards != null) {
            for (SimpleCardView c : cards.values()) {
                JsonObject o = new JsonObject();
                o.addProperty("id", str(c.getId()));
                o.addProperty("set", c.getExpansionSetCode());
                o.addProperty("number", c.getCardNumber());
                a.add(o);
            }
        }
        return a;
    }

    static String specialPaymentLabel(GameView view) {
        StringBuilder text = new StringBuilder();
        if (view.getStack() != null) {
            for (CardView c : view.getStack().values()) {
                if (c.getRules() != null) {
                    text.append(String.join(" ", c.getRules())).append(' ');
                }
            }
        }
        String rules = text.toString().toLowerCase();
        StringBuilder label = new StringBuilder();
        for (String keyword : List.of("Delve", "Convoke", "Improvise")) {
            if (rules.contains(keyword.toLowerCase())) {
                label.append(label.length() == 0 ? "" : " / ").append(keyword);
            }
        }
        return label.length() == 0 ? "Special" : label.toString();
    }

    JsonArray cards(CardsView cards, GameView view, UUID controllerId) {
        JsonArray a = new JsonArray();
        if (cards != null) {
            for (CardView c : cards.values()) {
                a.add(card(c, view, controllerId));
            }
        }
        return a;
    }

    private JsonObject player(PlayerView p, GameView view) {
        JsonObject o = new JsonObject();
        o.addProperty("id", str(p.getPlayerId()));
        o.addProperty("name", p.getName());
        o.addProperty("life", p.getLife());
        o.addProperty("libraryCount", p.getLibraryCount());
        o.addProperty("handCount", p.getHandCount());
        o.addProperty("isYou", p.getPlayerId().equals(myPlayerId));
        o.addProperty("isActive", p.isActive());
        o.addProperty("hasPriority", p.hasPriority());
        o.addProperty("hasLeft", p.hasLeft());
        o.addProperty("isMonarch", p.isMonarch());
        o.addProperty("choosable", targets.contains(p.getPlayerId()));
        o.addProperty("hasInitiative", p.isInitiative());
        o.addProperty("avatar", p.getUserData() == null ? 0 : p.getUserData().getAvatarId());
        if (view.getPriorityTime() > 0) {
            o.addProperty("secondsLeft", p.getPriorityTimeLeftSecs());
            o.addProperty("bufferLeft", p.getBufferTimeLeft());
            o.addProperty("timerActive", p.isTimerActive());
        }
        o.add("commanders", memory.commanders(p.getPlayerId(), view));

        ManaPoolView pool = p.getManaPool();
        JsonObject mana = new JsonObject();
        if (pool != null) {
            mana.addProperty("W", pool.getWhite());
            mana.addProperty("U", pool.getBlue());
            mana.addProperty("B", pool.getBlack());
            mana.addProperty("R", pool.getRed());
            mana.addProperty("G", pool.getGreen());
            mana.addProperty("C", pool.getColorless());
        }
        o.add("manaPool", mana);
        o.add("counters", counters(p.getCounters()));

        JsonArray battlefield = new JsonArray();
        for (PermanentView perm : p.getBattlefield().values()) {
            battlefield.add(card(perm, view, p.getPlayerId()));
        }
        o.add("battlefield", battlefield);
        o.add("graveyard", cards(p.getGraveyard(), view, p.getPlayerId()));
        o.add("exile", cards(p.getExile(), view, p.getPlayerId()));

        JsonArray command = new JsonArray();
        for (CommandObjectView c : p.getCommandObjectList()) {
            JsonObject co = new JsonObject();
            co.addProperty("id", str(c.getId()));
            co.addProperty("name", c.getName());
            co.addProperty("set", c.getExpansionSetCode());
            co.addProperty("number", c instanceof CardView card ? card.getCardNumber()
                    : c.getImageNumber() > 0 ? String.valueOf(c.getImageNumber()) : null);
            co.add("rules", strings(c.getRules()));
            co.addProperty("playable", isPlayable(view, c.getId()));
            co.addProperty("choosable", targets.contains(c.getId()));
            command.add(co);
        }
        o.add("command", command);

        JsonArray companion = new JsonArray();
        if (view != null && view.getCompanion() != null) {
            String key = p.getName() + "'s companion";
            for (RevealedView revealed : view.getCompanion()) {
                if (key.equals(revealed.getName()) && revealed.getCards() != null) {
                    for (CardView c : revealed.getCards().values()) {
                        companion.add(card(c, view, p.getPlayerId()));
                    }
                }
            }
        }
        o.add("companion", companion);
        return o;
    }

    JsonObject card(CardView c, GameView view, UUID controllerId) {
        JsonObject o = new JsonObject();
        o.addProperty("id", str(c.getId()));
        o.addProperty("name", c.isFaceDown() ? "Face-down" : c.getName());
        o.addProperty("set", c.getExpansionSetCode());
        o.addProperty("number", c.getCardNumber());
        o.addProperty("manaCost", c.getManaCostStr());
        o.addProperty("manaValue", c.getManaValue());
        o.addProperty("typeLine", c.getTypeText());
        o.add("types", strings(c.getCardTypes().stream().map(Object::toString).toList()));
        o.add("colors", colors(c.getColor()));
        o.add("subtypes", strings(c.getSubTypes() == null ? List.of() : c.getSubTypes().stream().map(Object::toString).toList()));
        o.add("superTypes", strings(c.getSuperTypes() == null ? List.of() : c.getSuperTypes().stream().map(Object::toString).toList()));
        if (!c.isFaceDown() && !c.getOriginalColorIdentity().isEmpty()) {
            o.add("colorIdentity", identity(c.getOriginalColorIdentity()));
        }
        o.add("rules", rules(c.getRules(), c.isFaceDown() ? null : c.getName()));
        o.addProperty("power", emptyToNull(c.getPower()));
        o.addProperty("toughness", emptyToNull(c.getToughness()));
        o.addProperty("loyalty", emptyToNull(c.getLoyalty()));
        o.addProperty("defense", emptyToNull(c.getDefense()));
        o.addProperty("isToken", c.isToken());
        o.addProperty("isAbility", c.isAbility());
        o.addProperty("faceDown", c.isFaceDown());
        o.addProperty("rarity", c.getRarity() == null ? null : c.getRarity().getCode());
        o.add("counters", counters(c.getCounters()));
        o.addProperty("playable", isPlayable(view, c.getId()));
        o.addProperty("choosable", c.isChoosable() || targets.contains(c.getId()));
        o.addProperty("selected", c.isSelected());
        o.addProperty("controllerId", str(controllerId));
        if (c.getTargets() != null && !c.getTargets().isEmpty()) {
            o.add("targetIds", ids(c.getTargets()));
        }
        if (c instanceof PermanentView perm) {
            o.addProperty("tapped", perm.isTapped());
            o.addProperty("damage", perm.getDamage());
            o.addProperty("summoningSick", perm.hasSummoningSickness());
            o.addProperty("attachedTo", str(perm.getAttachedTo()));
            o.add("attachmentIds", ids(perm.getAttachments()));
        }
        return o;
    }

    private static boolean isPlayable(GameView view, UUID id) {
        return view != null && view.getCanPlayObjects() != null && view.getCanPlayObjects().containsObject(id);
    }

    private static JsonArray counters(List<CounterView> counters) {
        JsonArray a = new JsonArray();
        if (counters != null) {
            for (CounterView c : counters) {
                JsonObject o = new JsonObject();
                o.addProperty("name", c.getName());
                o.addProperty("count", c.getCount());
                a.add(o);
            }
        }
        return a;
    }

    private static JsonArray colors(ObjectColor color) {
        JsonArray a = new JsonArray();
        if (color != null) {
            if (color.isWhite()) a.add("W");
            if (color.isBlue()) a.add("U");
            if (color.isBlack()) a.add("B");
            if (color.isRed()) a.add("R");
            if (color.isGreen()) a.add("G");
        }
        return a;
    }

    private static JsonArray identity(String symbols) {
        JsonArray a = new JsonArray();
        for (String color : List.of("W", "U", "B", "R", "G")) {
            if (symbols.contains(color)) {
                a.add(color);
            }
        }
        return a;
    }

    static JsonArray strings(Collection<String> values) {
        JsonArray a = new JsonArray();
        if (values != null) {
            for (String s : values) {
                String clean = plain(s);
                if (!clean.isEmpty()) {
                    a.add(clean);
                }
            }
        }
        return a;
    }

    private static JsonArray rules(Collection<String> values, String name) {
        JsonArray a = strings(values);
        if (name == null || name.isEmpty()) {
            return a;
        }
        JsonArray named = new JsonArray();
        for (int i = 0; i < a.size(); i++) {
            named.add(a.get(i).getAsString().replace("{this}", name));
        }
        return named;
    }

    private static final Pattern ID_TAG = Pattern.compile("\\s*\\[[0-9a-f]{3}\\]");
    private static final Pattern GLUED_SYMBOL = Pattern.compile("\\}(?=\\p{L})");

    static String promptText(String html) {
        String s = ID_TAG.matcher(plain(html)).replaceAll("");
        return GLUED_SYMBOL.matcher(s).replaceAll("} ").trim();
    }

    static String plain(String html) {
        if (html == null) {
            return "";
        }
        String s = html.replaceAll("(?i)<br\\s*/?>", "\n");
        s = TAGS.matcher(s).replaceAll("");
        return entities(s).trim();
    }

    private static final Pattern ENTITY = Pattern.compile("&(#x[0-9a-fA-F]+|#[0-9]+|[a-zA-Z]+);");
    private static final Map<String, String> NAMED = Map.ofEntries(
            Map.entry("nbsp", " "), Map.entry("lt", "<"), Map.entry("gt", ">"), Map.entry("amp", "&"),
            Map.entry("quot", "\""), Map.entry("apos", "'"), Map.entry("mdash", "—"), Map.entry("ndash", "–"),
            Map.entry("minus", "−"), Map.entry("lsquo", "‘"), Map.entry("rsquo", "’"),
            Map.entry("ldquo", "“"), Map.entry("rdquo", "”"), Map.entry("hellip", "…"),
            Map.entry("bull", "•"), Map.entry("middot", "·"), Map.entry("times", "×"),
            Map.entry("rarr", "→"), Map.entry("larr", "←"));

    private static String entities(String s) {
        if (s.indexOf('&') < 0) {
            return s;
        }
        Matcher m = ENTITY.matcher(s);
        StringBuilder out = new StringBuilder();
        while (m.find()) {
            String name = m.group(1);
            String value;
            if (name.startsWith("#x") || name.startsWith("#X")) {
                value = new String(Character.toChars(Integer.parseInt(name.substring(2), 16)));
            } else if (name.startsWith("#")) {
                value = new String(Character.toChars(Integer.parseInt(name.substring(1))));
            } else {
                value = NAMED.getOrDefault(name.toLowerCase(), m.group());
            }
            m.appendReplacement(out, Matcher.quoteReplacement(value));
        }
        m.appendTail(out);
        return out.toString();
    }

    private static JsonArray ids(Collection<UUID> ids) {
        JsonArray a = new JsonArray();
        if (ids != null) {
            for (UUID id : ids) {
                a.add(id.toString());
            }
        }
        return a;
    }

    private static String emptyToNull(String s) {
        return s == null || s.isEmpty() ? null : s;
    }

    static String str(UUID id) {
        return id == null ? null : id.toString();
    }
}
