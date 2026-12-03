package ru.tvp.lr;

import java.nio.file.Path;

public class Main {
    public static void main(String[] args) throws Exception {
        if (args.length > 1) {
            throw new IllegalArgumentException("Usage: java ru.tvp.lr.Main [output-file]");
        }

        Path resources = Path.of("src", "main", "java", "resources");
        String output = args.length == 0 ? "result.txt" : args[0];
        Labwork2 lab = new Labwork2(
                resources.resolve("commands.txt").toString(),
                resources.resolve("alphabet.txt").toString(),
                resources.resolve("line.txt").toString());
        lab.process(output);
    }
}
