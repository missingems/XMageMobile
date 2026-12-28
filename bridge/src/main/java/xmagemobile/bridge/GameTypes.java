package xmagemobile.bridge;

import com.google.gson.JsonArray;
import com.google.gson.JsonObject;
import mage.view.GameTypeView;

import java.util.List;

final class GameTypes {

    static final String DUEL = "Two Player Duel";
    static final String FREE_FOR_ALL = "Free For All";
    static final String FREEFORM_DECK = "Constructed - Freeform Unlimited";
    static final String FREEFORM_COMMANDER_DECK = "Variant Magic - Freeform Unlimited Commander";

    private GameTypes() {
    }

    static boolean isCommander(String gameType) {
        return gameType != null && (gameType.contains("Commander") || gameType.contains("Brawl")
                || gameType.contains("Oathbreaker") || gameType.contains("Tiny Leaders")
                || gameType.contains("Highlander") && gameType.contains("Commander"));
    }

    static boolean takesAnyDeck(String deckType) {
        return deckType.equals(FREEFORM_DECK) || deckType.equals(FREEFORM_COMMANDER_DECK);
    }

    static String deckType(String gameType) {
        if (!isCommander(gameType)) {
            return FREEFORM_DECK;
        }
        if (gameType.startsWith("Freeform Unlimited")) {
            return FREEFORM_COMMANDER_DECK;
        }
        if (gameType.startsWith("Freeform")) {
            return "Variant Magic - Freeform Commander";
        }
        if (gameType.startsWith("Brawl")) {
            return "Variant Magic - Brawl";
        }
        if (gameType.startsWith("Oathbreaker")) {
            return "Variant Magic - Oathbreaker";
        }
        if (gameType.startsWith("Tiny Leaders")) {
            return "Variant Magic - Tiny Leaders";
        }
        if (gameType.startsWith("Penny Dreadful")) {
            return "Variant Magic - Penny Dreadful Commander";
        }
        return "Variant Magic - Commander";
    }

    static JsonArray describe(List<GameTypeView> types) {
        JsonArray array = new JsonArray();
        if (types != null) {
            for (GameTypeView type : types) {
                JsonObject o = new JsonObject();
                o.addProperty("name", type.getName());
                o.addProperty("minPlayers", type.getMinPlayers());
                o.addProperty("maxPlayers", type.getMaxPlayers());
                o.addProperty("commander", isCommander(type.getName()));
                array.add(o);
            }
        }
        return array;
    }
}
