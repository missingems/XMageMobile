package xmagemobile.bridge;

import com.google.gson.JsonObject;
import mage.players.net.SkipPrioritySteps;
import mage.players.net.UserData;
import mage.players.net.UserSkipPrioritySteps;

import java.util.HashSet;
import java.util.List;
import java.util.Set;

final class Stops {

    private volatile Set<String> yours = Set.of("main1", "main2", "endOfTurn");
    private volatile Set<String> theirs = Set.of("main1", "main2", "endOfTurn");
    private volatile boolean attackers = true;
    private volatile boolean blockers = true;
    private volatile boolean stack = true;

    void update(JsonObject json) {
        if (json.has("yours")) {
            yours = steps(Json.strings(json, "yours"));
        }
        if (json.has("theirs")) {
            theirs = steps(Json.strings(json, "theirs"));
        }
        attackers = Json.bool(json, "attackers", attackers);
        blockers = Json.bool(json, "blockers", blockers);
        stack = Json.bool(json, "stack", stack);
    }

    UserData userData() {
        UserData data = UserData.getDefaultUserDataView();
        UserSkipPrioritySteps skip = data.getUserSkipPrioritySteps();
        apply(skip.getYourTurn(), yours);
        apply(skip.getOpponentTurn(), theirs);
        skip.setStopOnDeclareAttackersDuringSkipActions(attackers);
        skip.setStopOnDeclareBlockersWithAnyPermanents(blockers);
        skip.setStopOnStackNewObjects(stack);
        return data;
    }

    private static Set<String> steps(List<String> values) {
        Set<String> set = new HashSet<>(values);
        set.remove(null);
        return Set.copyOf(set);
    }

    private static void apply(SkipPrioritySteps steps, Set<String> wanted) {
        steps.setUpkeep(wanted.contains("upkeep"));
        steps.setDraw(wanted.contains("draw"));
        steps.setMain1(wanted.contains("main1"));
        steps.setBeforeCombat(wanted.contains("beforeCombat"));
        steps.setEndOfCombat(wanted.contains("endOfCombat"));
        steps.setMain2(wanted.contains("main2"));
        steps.setEndOfTurn(wanted.contains("endOfTurn"));
    }
}
