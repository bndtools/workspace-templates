package example.rcp.app.ui.swtbot.tests;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

public class DemoStepsTest {
    public static void main(String[] args) throws Exception {
        Path directory = Path.of(args[0]);
        Path events = directory.resolve("events.tsv");
        System.setProperty("testbed.demo.events", events.toString());
        try (DemoSteps disabled = DemoSteps.fromSystemProperties()) {
            disabled.show("ignored", "No demo.");
            disabled.finish();
            check(disabled.playbackDelay() == 100, "ordinary playback unchanged");
        }
        check(!Files.exists(events), "ordinary run creates no demo files");

        System.setProperty("testbed.demo", "true");
        System.setProperty("testbed.demo.holdMillis", "20");
        try (DemoSteps demo = DemoSteps.fromSystemProperties()) {
            check(demo.playbackDelay() == 750, "demo playback delay");
            demo.show("select-1", "Select the first item.");
            demo.finish();
        }
        List<String> lines = Files.readAllLines(events);
        check(lines.size() == 4, "header, start, end and completion");
        long start = Long.parseLong(lines.get(1).split("\t")[0]);
        long end = Long.parseLong(lines.get(2).split("\t")[0]);
        check(end - start >= 20, "state remains visible for the configured hold");
        check(lines.get(3).contains("\tcomplete\t"), "completed demo recorded");

        expectFailure(() -> DemoSteps.fromSystemProperties(), "existing events preserved");
        System.setProperty("testbed.demo.events", directory.resolve("aborted.tsv").toString());
        try (DemoSteps demo = DemoSteps.fromSystemProperties()) {
            demo.cue("window", "Open.");
        }
        check(Files.readString(directory.resolve("aborted.tsv")).contains("\taborted\t"),
                "unfinished walkthrough explicitly marked aborted");

        System.setProperty("testbed.demo.holdMillis", "0");
        expectFailure(() -> DemoSteps.fromSystemProperties(), "zero hold rejected");
        System.setProperty("testbed.demo.holdMillis", "invalid");
        expectFailure(() -> DemoSteps.fromSystemProperties(), "invalid hold rejected");
        System.setProperty("testbed.demo", "yes");
        expectFailure(() -> DemoSteps.fromSystemProperties(), "invalid enable flag rejected");
        System.out.println("DemoSteps checks passed");
    }

    private static void check(boolean condition, String message) {
        if (!condition) {
            throw new AssertionError(message);
        }
    }

    private static void expectFailure(Runnable action, String message) {
        try {
            action.run();
        } catch (IllegalArgumentException | java.io.UncheckedIOException expected) {
            return;
        }
        throw new AssertionError(message);
    }
}
