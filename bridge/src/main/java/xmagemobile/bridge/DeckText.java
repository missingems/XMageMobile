package xmagemobile.bridge;

import mage.cards.decks.DeckCardInfo;
import mage.cards.decks.DeckCardLists;

import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

final class DeckText {

    record Problem(String line, String reason) {
    }

    record Result(DeckCardLists deck, List<Problem> problems) {
    }

    private enum Section {
        MAIN, SIDE, SKIP
    }

    private record Entry(String line, int count, String name, String set, String number, Section section, int block) {
    }

    private static final int MAX_COPIES = 250;
    private static final Pattern HEADER = Pattern.compile(
            "(?i)^(commanders?|companion|sideboard|side ?board|deck|main ?deck|main ?board|main|maybe ?board|considering|tokens?|creatures?|instants?|sorcery|sorceries|artifacts?|enchantments?|planeswalkers?|lands?|spells?|battles?)\\s*(\\(\\d+\\))?\\s*:?$");
    private static final Pattern COUNTED = Pattern.compile("^(\\d{1,9})\\s*[xX×]?\\s+(.+)$");
    private static final Pattern XMAGE = Pattern.compile("^\\[([^:\\]]+):([^\\]]+)]\\s*(.+)$");
    private static final Pattern CATEGORY = Pattern.compile("\\s*\\[([^\\]]*)]\\s*$");
    private static final Pattern LABEL = Pattern.compile("\\s*\\^[^^]*\\^\\s*$");
    private static final Pattern MARKER = Pattern.compile("\\s*\\*([A-Za-z]+)\\*\\s*$");
    private static final Pattern PRINTING = Pattern.compile("\\s+\\(([A-Za-z0-9]{2,6})\\)(?:\\s+([A-Za-z0-9★†-]+))?\\s*$");

    private DeckText() {
    }

    static Result parse(String text, String name) {
        List<Entry> entries = new ArrayList<>();
        List<Problem> problems = new ArrayList<>();
        String deckName = name;
        Section section = Section.MAIN;
        boolean headers = false;
        int block = 0;
        boolean blank = false;
        for (String raw : text.replace("\uFEFF", "").split("\r\n|\r|\n")) {
            String line = raw.replace('\u00a0', ' ').trim();
            if (line.isEmpty()) {
                blank = !entries.isEmpty();
                continue;
            }
            boolean comment = line.startsWith("//") || line.startsWith("#");
            String body = comment ? line.replaceFirst("^[/#]+\\s*", "") : line;
            Matcher header = HEADER.matcher(body);
            if (header.matches()) {
                section = section(header.group(1));
                headers = true;
                continue;
            }
            if (comment || line.equalsIgnoreCase("About") || line.startsWith("LAYOUT ")) {
                continue;
            }
            if (line.startsWith("NAME:") || line.startsWith("Name ")) {
                if (deckName == null || deckName.isBlank()) {
                    deckName = line.substring(5).trim();
                }
                continue;
            }
            if (blank) {
                block++;
                blank = false;
            }
            Entry entry = entry(line, section, block);
            if (entry == null) {
                problems.add(new Problem(line, "Start the line with the number of copies, like \"1 Sol Ring\"."));
            } else {
                entries.add(entry);
            }
        }

        boolean trailingSideboard = !headers && block == 1
                && entries.stream().noneMatch(e -> e.section() != Section.MAIN)
                && entries.stream().filter(e -> e.block() == 1).mapToLong(Entry::count).sum() <= 15;

        DeckCardLists deck = new DeckCardLists();
        deck.setName(deckName == null || deckName.isBlank() ? "Imported deck" : deckName);
        for (Entry e : entries) {
            Section target = trailingSideboard && e.block() == 1 ? Section.SIDE : e.section();
            if (target == Section.SKIP) {
                continue;
            }
            if (e.count() < 1 || e.count() > MAX_COPIES) {
                problems.add(new Problem(e.line(), "The number of copies must be between 1 and " + MAX_COPIES + "."));
                continue;
            }
            var found = CardIndex.find(e.name(), e.set(), e.number());
            if (found.isEmpty()) {
                problems.add(new Problem(e.line(), "XMage doesn't know a card called \"" + e.name() + "\"."));
                continue;
            }
            CardIndex.Printing printing = found.get();
            DeckCardInfo info = new DeckCardInfo(printing.name(), printing.number(), printing.set(), e.count());
            (target == Section.SIDE ? deck.getSideboard() : deck.getCards()).add(info);
        }
        if (deck.getCards().isEmpty() && problems.isEmpty()) {
            problems.add(new Problem("", "No cards found in this deck."));
        }
        return new Result(deck, problems);
    }

    private static Section section(String header) {
        String h = header.toLowerCase().replace(" ", "");
        if (h.startsWith("commander") || h.equals("companion") || h.equals("sideboard")) {
            return Section.SIDE;
        }
        if (h.equals("maybeboard") || h.equals("considering") || h.startsWith("token")) {
            return Section.SKIP;
        }
        return Section.MAIN;
    }

    private static Entry entry(String line, Section section, int block) {
        String rest = line;
        Section target = section;
        if (rest.regionMatches(true, 0, "SB:", 0, 3)) {
            rest = rest.substring(3).trim();
            target = Section.SIDE;
        }
        int count = 1;
        boolean counted = false;
        Matcher number = COUNTED.matcher(rest);
        if (number.matches()) {
            count = Integer.parseInt(number.group(1));
            rest = number.group(2).trim();
            counted = true;
        }
        Matcher xmage = XMAGE.matcher(rest);
        if (xmage.matches()) {
            return new Entry(line, count, xmage.group(3).trim(), xmage.group(1).trim(), xmage.group(2).trim(), target, block);
        }
        for (boolean stripped = true; stripped; ) {
            stripped = false;
            Matcher label = LABEL.matcher(rest);
            if (label.find()) {
                rest = rest.substring(0, label.start());
                stripped = true;
            }
            Matcher marker = MARKER.matcher(rest);
            if (marker.find()) {
                if (marker.group(1).equalsIgnoreCase("CMDR")) {
                    target = Section.SIDE;
                }
                rest = rest.substring(0, marker.start());
                stripped = true;
            }
            Matcher category = CATEGORY.matcher(rest);
            if (category.find()) {
                String tag = category.group(1).toLowerCase();
                if (tag.contains("maybeboard") || tag.contains("{nodeck}")) {
                    target = Section.SKIP;
                } else if (tag.startsWith("commander") || tag.startsWith("sideboard") || tag.startsWith("companion")) {
                    target = Section.SIDE;
                }
                rest = rest.substring(0, category.start());
                stripped = true;
            }
        }
        String set = null;
        String collector = null;
        Matcher printing = PRINTING.matcher(rest);
        if (printing.find()) {
            set = printing.group(1);
            collector = printing.group(2);
            rest = rest.substring(0, printing.start());
        }
        rest = rest.trim();
        if (rest.isEmpty() || (!counted && !CardIndex.knows(rest))) {
            return null;
        }
        return new Entry(line, count, rest, set, collector, target, block);
    }
}
