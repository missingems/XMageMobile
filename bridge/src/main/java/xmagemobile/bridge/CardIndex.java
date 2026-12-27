package xmagemobile.bridge;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.UncheckedIOException;
import java.nio.charset.StandardCharsets;
import java.text.Normalizer;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.zip.GZIPInputStream;

final class CardIndex {

    record Printing(String name, String set, String number) {
    }

    private static volatile Map<String, String> entries;

    private CardIndex() {
    }

    static Optional<Printing> find(String name, String set, String number) {
        String entry = entries().get(key(name));
        if (entry == null) {
            int split = name.indexOf("//");
            if (split > 0) {
                entry = entries().get(key(name.substring(0, split)));
            }
        }
        if (entry == null) {
            return Optional.empty();
        }
        int tab = entry.indexOf('\t');
        String canonical = entry.substring(0, tab);
        String[] sets = entry.substring(tab + 1).split(";");
        String wanted = set == null ? null : set.toUpperCase(Locale.ROOT);
        for (String printings : sets) {
            int colon = printings.indexOf(':');
            if (printings.substring(0, colon).equalsIgnoreCase(wanted)) {
                String[] numbers = printings.substring(colon + 1).split(",");
                for (String candidate : numbers) {
                    if (candidate.equalsIgnoreCase(number)) {
                        return Optional.of(new Printing(canonical, wanted, candidate));
                    }
                }
                return Optional.of(new Printing(canonical, wanted, numbers[0]));
            }
        }
        int colon = sets[0].indexOf(':');
        String first = sets[0].substring(colon + 1).split(",")[0];
        return Optional.of(new Printing(canonical, sets[0].substring(0, colon), first));
    }

    static Map<String, String> names(Set<String> wanted) {
        Map<String, String> found = new HashMap<>();
        for (String entry : entries().values()) {
            int tab = entry.indexOf('\t');
            for (String printings : entry.substring(tab + 1).split(";")) {
                int colon = printings.indexOf(':');
                String set = printings.substring(0, colon);
                for (String number : printings.substring(colon + 1).split(",")) {
                    String key = set + ":" + number;
                    if (wanted.contains(key)) {
                        found.put(key, entry.substring(0, tab));
                    }
                }
            }
        }
        return found;
    }

    static boolean knows(String name) {
        return entries().containsKey(key(name));
    }

    private static String key(String name) {
        String plain = Normalizer.normalize(name, Normalizer.Form.NFD).replaceAll("\\p{M}", "");
        return plain.replace('’', '\'').replace("Æ", "Ae").replace("æ", "ae")
                .replaceAll("\\s*/{1,3}\\s*", " // ").replaceAll("\\s+", " ").trim().toLowerCase(Locale.ROOT);
    }

    private static Map<String, String> entries() {
        Map<String, String> loaded = entries;
        if (loaded != null) {
            return loaded;
        }
        synchronized (CardIndex.class) {
            if (entries != null) {
                return entries;
            }
            Map<String, String> map = new HashMap<>(48_000);
            try (InputStream in = CardIndex.class.getResourceAsStream("cards.tsv.gz")) {
                if (in == null) {
                    throw new IOException("Card index is missing");
                }
                BufferedReader reader = new BufferedReader(new InputStreamReader(new GZIPInputStream(in), StandardCharsets.UTF_8));
                for (String line = reader.readLine(); line != null; line = reader.readLine()) {
                    map.put(key(line.substring(0, line.indexOf('\t'))), line);
                }
            } catch (IOException e) {
                throw new UncheckedIOException(e);
            }
            entries = map;
            return map;
        }
    }
}
