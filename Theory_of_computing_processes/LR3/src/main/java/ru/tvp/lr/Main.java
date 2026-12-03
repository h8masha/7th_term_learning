package ru.tvp.lr;

import java.nio.file.Path;

public class Main {
    public static void main(String ... args) {
        //labwork2
        /*String pathToAlphabet = "C:\\Users\\gsk-1\\Desktop\\java\\lr1-tvp\\src\\main\\java\\resources\\alphabet.txt";
        String pathToLine = "C:\\Users\\gsk-1\\Desktop\\java\\lr1-tvp\\src\\main\\java\\resources\\line.txt";
        String pathToCommands = "C:\\Users\\gsk-1\\Desktop\\java\\lr1-tvp\\src\\main\\java\\resources\\commands.txt";
        try {
            Labwork2 lab2 = new Labwork2(pathToCommands, pathToAlphabet, pathToLine);
            lab2.process(java.nio.file.Path.of(pathToLine).resolveSibling("result.txt").toString());
        } catch (Exception e) {
            System.out.println(e.getMessage());
        }*/
        String pathToLab3File = args.length == 0 ? "src/main/java/resources/instruction_for_lab3.txt" : args[0];
        try {
            Labwork3 lab3 = new Labwork3(pathToLab3File);
            lab3.process(Path.of(pathToLab3File).resolveSibling("result_lab3.txt").toString());
        } catch (Exception e) {
            System.out.println(e.getMessage());
        }
    }
}
