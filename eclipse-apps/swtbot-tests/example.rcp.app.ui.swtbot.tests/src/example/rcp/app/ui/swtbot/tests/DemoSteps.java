package example.rcp.app.ui.swtbot.tests;

import java.io.BufferedWriter;
import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;

final class DemoSteps implements AutoCloseable {
    private final BufferedWriter events;
    private final long holdMillis;
    private final long origin = System.nanoTime();
    private String currentStep;
    private String currentText;
    private boolean complete;

    static DemoSteps fromSystemProperties() {
        String enabled = System.getProperty("testbed.demo", "false");
        if ("false".equals(enabled)) {
            return new DemoSteps(null, 0);
        }
        if (!"true".equals(enabled)) {
            throw new IllegalArgumentException("testbed.demo must be true or false");
        }
        long hold = Long.parseLong(System.getProperty("testbed.demo.holdMillis", "4000"));
        if (hold < 1 || hold > 60_000) {
            throw new IllegalArgumentException("testbed.demo.holdMillis must be 1..60000");
        }
        String destination = System.getProperty("testbed.demo.events");
        if (destination == null || destination.isBlank()) {
            throw new IllegalArgumentException("testbed.demo.events is required for a demo");
        }
        try {
            BufferedWriter writer = Files.newBufferedWriter(Path.of(destination),
                    StandardCharsets.UTF_8, StandardOpenOption.CREATE_NEW, StandardOpenOption.WRITE);
            writer.write("elapsed_ms\tkind\tstep\ttext\n");
            writer.flush();
            return new DemoSteps(writer, hold);
        } catch (IOException ex) {
            throw new UncheckedIOException("Cannot create demo events: " + destination, ex);
        }
    }

    private DemoSteps(BufferedWriter events, long holdMillis) {
        this.events = events;
        this.holdMillis = holdMillis;
    }

    boolean enabled() {
        return events != null;
    }

    long playbackDelay() {
        return enabled() ? 750 : 100;
    }

    synchronized void cue(String step, String text) {
        if (!enabled()) {
            return;
        }
        if (complete || !step.matches("[a-z0-9-]+") || text.isBlank()
                || text.indexOf('\t') >= 0 || text.indexOf('\n') >= 0 || text.indexOf('\r') >= 0) {
            throw new IllegalArgumentException("Invalid demo cue: " + step);
        }
        endCue();
        currentStep = step;
        currentText = text;
        event("start", step, text);
        System.out.println("[Demo] " + step + ": " + text);
    }

    void show(String step, String text) throws InterruptedException {
        cue(step, text);
        if (enabled()) {
            Thread.sleep(holdMillis);
        }
    }

    synchronized void finish() {
        if (enabled()) {
            endCue();
            event("complete", "lifecycle", "Lifecycle assertions passed.");
            complete = true;
        }
    }

    private void endCue() {
        if (currentStep != null) {
            event("end", currentStep, currentText);
            currentStep = null;
        }
    }

    private void event(String kind, String step, String text) {
        try {
            long elapsedMillis = (System.nanoTime() - origin) / 1_000_000;
            events.write(elapsedMillis + "\t" + kind + "\t" + step + "\t" + text + "\n");
            events.flush();
        } catch (IOException ex) {
            throw new UncheckedIOException("Cannot write demo events", ex);
        }
    }

    @Override
    public synchronized void close() {
        if (enabled()) {
            try {
                if (!complete) {
                    endCue();
                    event("aborted", "lifecycle", "Demo did not complete its assertions.");
                }
            } finally {
                try {
                    events.close();
                } catch (IOException ex) {
                    throw new UncheckedIOException("Cannot close demo events", ex);
                }
            }
        }
    }
}
