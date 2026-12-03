package ru.tvp.lr;

import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.*;

public class Labwork2 {


    private LinkedList<String> line;
    private List<String> alphabet;
    private Map<String, List<String>> commands;
    private int currentCarriage;
    private String currentState;

    Labwork2(String pathToCommands, String pathToAlphabet, String pathToLine) throws Exception {
        this.alphabet = getAlphabet(pathToAlphabet);
        this.commands = getCommands(pathToCommands);
        this.line = getLine(pathToLine);
        this.currentCarriage = 1;
        this.currentState = "q0";
    }

    private Map<String, List<String>> getCommands(String stringPath) throws IOException {
        Map<String, List<String>> commands = new LinkedHashMap<>();
        List<String> lines = Files.readAllLines(Path.of(stringPath));

        for (int i = 0; i < lines.size(); i++) {
            String command = lines.get(i).trim();
            if (command.isEmpty()) {
                continue;
            }

            String[] parts = command.split("->", -1);
            if (parts.length != 2) {
                throw new IllegalArgumentException("Invalid command at line " + (i + 1));
            }

            String[] condition = parts[0].trim().split("\\s+");
            String[] instruction = parts[1].trim().split("\\s+");
            if (condition.length != 2 || instruction.length != 3 ||
                    !List.of("L", "R", "E").contains(instruction[2])) {
                throw new IllegalArgumentException("Invalid command at line " + (i + 1));
            }

            checkSymbol(condition[1], "command line " + (i + 1));
            checkSymbol(instruction[1], "command line " + (i + 1));

            String key = String.join(" ", condition);
            if (commands.putIfAbsent(key, List.of(instruction)) != null) {
                throw new IllegalArgumentException("Duplicate command at line " + (i + 1) + ": " + key);
            }
        }

        return commands;
    }

    private List<String> getAlphabet(String pathToAlphabet) throws IOException {
        List<String> alphabet = Arrays.asList(Files.readString(Path.of(pathToAlphabet)).trim().split("\\s+"));
        for (String symbol : alphabet) {
            if (symbol.length() != 1) {
                throw new IllegalArgumentException("Invalid alphabet symbol: " + symbol);
            }
        }
        if (!alphabet.contains("_")) {
            throw new IllegalArgumentException("The alphabet must contain _");
        }
        return alphabet;
    }

    private void checkSymbol(String symbol, String location) {
        if (!this.alphabet.contains(symbol)) {
            throw new IllegalArgumentException("Symbol '" + symbol + "' is outside the alphabet at " + location);
        }
    }

    private LinkedList<String> getLine(String path) throws IOException {
        String readLine = Files.readString(Path.of(path)).replaceFirst("\\R$", "");
        LinkedList<String> line = new LinkedList<>();
        line.add("_");

        for (int i = 0; i < readLine.length(); i++) {
            String symbol = readLine.substring(i, i + 1);
            checkSymbol(symbol, "tape position " + i);
            line.add(symbol);
        }

        line.add("_");
        return line;
    }
    public String getCurrentLine() {
        StringBuilder builder = new StringBuilder();
        for (var el : this.line) {
            builder.append(el);
        }
        return builder.toString();
    }

    private String getCurrentCondition() {
        return this.currentState + " " + this.line.get(this.currentCarriage);
    }

    private List<String> getInstruction(String condition) {
        List<String> instruction = this.commands.get(condition);
        if (instruction == null) {
            throw new IllegalStateException("No command for " + condition + " at carriage " + this.currentCarriage);
        }
        return instruction;
    }

    public String getCurrentCommand() {
        String condition = getCurrentCondition();
        return condition + " -> " + String.join(" ", getInstruction(condition));
    }

    private void iteration(List<String> instruction) {
        String state = instruction.get(0);
        String value = instruction.get(1);
        String step = instruction.get(2);

        this.line.set(this.currentCarriage, value);
        this.currentState = state;

        if (step.equals("R")) {
            this.currentCarriage++;
        } else if (step.equals("L")) {
            this.currentCarriage--;
        }

        if (this.currentCarriage == this.line.size()) {
            this.line.addLast("_");
        } else if (this.currentCarriage < 0) {
            this.line.addFirst("_");
            this.currentCarriage = 0;
        }
    }

    public void process(String pathToResult) throws IOException {
        try (BufferedWriter writer = Files.newBufferedWriter(Path.of(pathToResult))) {
            int iterator = 0;
            while (!this.currentState.equals("qz")) {
                String condition = getCurrentCondition();
                List<String> instruction = getInstruction(condition);
                writer.write("iteration: " + iterator + " line: " + getCurrentLine() +
                        " carriage: " + this.currentCarriage + " command: " + condition +
                        " -> " + String.join(" ", instruction));
                writer.newLine();
                this.iteration(instruction);
                iterator++;
            }
            writer.write("state: " + this.currentState + " line: " + getCurrentLine() +
                    " carriage: " + this.currentCarriage);
            writer.newLine();
        }
    }
}
