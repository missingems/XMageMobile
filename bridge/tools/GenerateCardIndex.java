import mage.cards.ExpansionSet;
import mage.cards.Sets;

import java.io.BufferedWriter;
import java.io.OutputStreamWriter;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.zip.GZIPOutputStream;

public class GenerateCardIndex {

    public static void main(String[] args) throws Exception {
        List<ExpansionSet> sets = new ArrayList<>(Sets.getInstance().values());
        sets.sort(Comparator.<ExpansionSet>comparingInt(GenerateCardIndex::rank)
                .thenComparing(ExpansionSet::getReleaseDate, Comparator.reverseOrder())
                .thenComparing(ExpansionSet::getCode));
        Map<String, Map<String, List<ExpansionSet.SetCardInfo>>> cards = new TreeMap<>();
        for (ExpansionSet set : sets) {
            for (ExpansionSet.SetCardInfo card : set.getSetCardInfo()) {
                cards.computeIfAbsent(card.getName(), name -> new LinkedHashMap<>())
                        .computeIfAbsent(set.getCode(), code -> new ArrayList<>())
                        .add(card);
            }
        }
        try (BufferedWriter out = new BufferedWriter(new OutputStreamWriter(
                new GZIPOutputStream(Files.newOutputStream(Path.of(args[0]))), StandardCharsets.UTF_8))) {
            for (Map.Entry<String, Map<String, List<ExpansionSet.SetCardInfo>>> card : cards.entrySet()) {
                out.write(card.getKey());
                char separator = '\t';
                for (Map.Entry<String, List<ExpansionSet.SetCardInfo>> set : card.getValue().entrySet()) {
                    out.write(separator);
                    out.write(set.getKey());
                    char numbers = ':';
                    for (ExpansionSet.SetCardInfo printing : set.getValue().stream()
                            .sorted(Comparator.comparingInt(ExpansionSet.SetCardInfo::getCardNumberAsInt))
                            .toList()) {
                        out.write(numbers);
                        out.write(printing.getCardNumber());
                        numbers = ',';
                    }
                    separator = ';';
                }
                out.write('\n');
            }
        }
        System.out.println(cards.size() + " card names from " + sets.size() + " sets");
    }

    private static int rank(ExpansionSet set) {
        return switch (set.getSetType()) {
            case CORE, EXPANSION, SUPPLEMENTAL_STANDARD_LEGAL -> 0;
            case SUPPLEMENTAL, SUPPLEMENTAL_MODERN_LEGAL, REMIX -> 1;
            case MAGIC_ARENA, MAGIC_ONLINE -> 2;
            case PROMOTIONAL -> 3;
            default -> 4;
        };
    }
}
