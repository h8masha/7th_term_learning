package ru.tvp.lr;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.io.BufferedWriter;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class Labwork3 {

    private Map<String, String> commands;
    private List<String> alphabet;
    private List<String> variables;
    private List<String> axioms;
    private String word;

    Labwork3(String path) throws IOException {
        parse(path);
    }

    private void parse(String path) throws IOException {
        String file = Files.readString(Path.of(path));
        Pattern pattern = Pattern.compile("\\b(A1|A|X|R)\\s*=\\s*\\{([^}]*)\\}");
        Matcher matcher = pattern.matcher(file);
        Map<String, String> blocks = new LinkedHashMap<>();
        int end = 0;

        while (matcher.find()) {
            if (!file.substring(end, matcher.start()).trim().matches(";?")) {
                throw new IllegalArgumentException("Invalid input before block " + matcher.group(1));
            }
            if (blocks.putIfAbsent(matcher.group(1), matcher.group(2).trim()) != null) {
                throw new IllegalArgumentException("Duplicate block " + matcher.group(1));
            }
            end = matcher.end();
        }

        if (!file.substring(end).trim().matches(";?") ||
                !blocks.keySet().containsAll(List.of("A", "X", "A1", "R"))) {
            throw new IllegalArgumentException("Expected blocks A, X, A1 and R");
        }

        this.alphabet = readSymbols(blocks.get("A"), "A");
        this.variables = readSymbols(blocks.get("X"), "X");
        if (!Collections.disjoint(this.alphabet, this.variables)) {
            throw new IllegalArgumentException("A and X must contain different symbols");
        }

        this.axioms = Arrays.stream(blocks.get("A1").split(",", -1)).map(String::trim).toList();
        for (String axiom : this.axioms) {
            for (int i = 0; i < axiom.length(); i++) {
                String symbol = axiom.substring(i, i + 1);
                if (!this.alphabet.contains(symbol)) {
                    throw new IllegalArgumentException("Symbol '" + symbol + "' is outside A in A1");
                }
            }
        }

        this.commands = new LinkedHashMap<>();
        if (blocks.get("R").isEmpty()) {
            return;
        }

        for (String command : blocks.get("R").split(",", -1)) {
            String[] parts = command.split("->", -1);
            if (parts.length != 2 || parts[0].isBlank()) {
                throw new IllegalArgumentException("Invalid rule: " + command.trim());
            }

            String condition = parts[0].trim();
            String instruction = parts[1].trim();
            checkTemplate(condition, condition, command);
            checkTemplate(instruction, condition, command);
            this.commands.putIfAbsent(condition, instruction);
        }
    }

    private List<String> readSymbols(String block, String name) {
        if (block.isEmpty() && name.equals("X")) {
            return List.of();
        }
        List<String> symbols = new ArrayList<>();
        for (String value : block.split(",", -1)) {
            String symbol = value.trim();
            if (symbol.length() != 1 || symbols.contains(symbol)) {
                throw new IllegalArgumentException("Invalid symbol '" + symbol + "' in " + name);
            }
            symbols.add(symbol);
        }
        return symbols;
    }

    private void checkTemplate(String template, String condition, String command) {
        for (int i = 0; i < template.length(); i++) {
            String symbol = template.substring(i, i + 1);
            if (this.variables.contains(symbol)) {
                if (!condition.contains(symbol)) {
                    throw new IllegalArgumentException("Variable '" + symbol + "' is unbound in " + command.trim());
                }
            } else if (!this.alphabet.contains(symbol)) {
                throw new IllegalArgumentException("Symbol '" + symbol + "' is outside A and X in " + command.trim());
            }
        }
    }
    private boolean iteration(BufferedWriter writer) throws IOException {
        for (var command : this.commands.entrySet()) {
            String condition = command.getKey();
            String instruction = command.getValue();
            Map<String, String> groups = new LinkedHashMap<>();
            StringBuilder regex = new StringBuilder();

            for (int i = 0; i < condition.length(); i++) {
                String symbol = condition.substring(i, i + 1);
                if (!this.variables.contains(symbol)) {
                    regex.append(Pattern.quote(symbol));
                } else if (groups.containsKey(symbol)) {
                    regex.append("\\k<").append(groups.get(symbol)).append(">");
                } else {
                    String group = "g" + groups.size();
                    groups.put(symbol, group);
                    regex.append("(?<").append(group).append(">.*?)");
                }
            }

            Matcher matcher = Pattern.compile(regex.toString()).matcher(this.word);
            if (!matcher.matches()) {
                continue;
            }

            StringBuilder nextWord = new StringBuilder();
            for (int i = 0; i < instruction.length(); i++) {
                String symbol = instruction.substring(i, i + 1);
                if (groups.containsKey(symbol)) {
                    nextWord.append(matcher.group(groups.get(symbol)));
                } else {
                    nextWord.append(symbol);
                }
            }

            writer.write("Word: " + this.word);
            writer.newLine();
            writer.write("Rule: " + condition + " -> " + instruction);
            writer.newLine();
            this.word = nextWord.toString();
            writer.write("Result: " + this.word);
            writer.newLine();
            writer.newLine();
            return true;
        }

        return false;
    }

    public void process(String pathToResult) throws IOException {
        try (BufferedWriter writer = Files.newBufferedWriter(Path.of(pathToResult))) {
            for (String axiom : this.axioms) {
                this.word = axiom;
                writer.write("Axiom: " + axiom);
                writer.newLine();
                while (iteration(writer)) {
                }
                writer.write("Final word: " + this.word);
                writer.newLine();
            }
        }
        System.out.println("Computation completed successfully");
    }
}