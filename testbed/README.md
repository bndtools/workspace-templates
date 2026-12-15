# Fragment Testbed

Exercises the workspace template fragments of this repository with a real
`bnd` CLI, locally and in GitHub Actions
([testbed.yml](../.github/workflows/testbed.yml)).

For every test a clean, empty directory is used. Workspaces of failed tests are
kept for inspection; passing workspaces are deleted (logs stay). All results are
collected in a navigable `REPORT.md` that links to logs, kept workspace files and
the fragment sources.

## What Is Tested

Fragments come from the working tree (uncommitted changes included). Each
`bndtools/workspace-templates/...` entry of [index.bnd](../index.bnd) is zipped
and offered to bnd through a generated local index (`testbed-index.bnd`,
appended to `cnf/build.bnd`), so the real `bnd add fragment` code path including
`require` resolution and `tool.bnd` handling is used.

Two test kinds:

- **individual** - one workspace per fragment (requirements are installed by bnd)
- **all-in-one** - one workspace with all non-archived fragments

Steps per test (each recorded as `PASS`, `WARN`, `FAIL` or `SKIP`):

| Step | Command | Notes |
| --- | --- | --- |
| `workspace` | `bnd add workspace ws` | fresh workspace |
| `fragment` | `bnd add fragment testbed:<slug> ...` | must report `Added N template fragment(s)` |
| `repos` | `bnd repo repos`, `bnd repo list` | loads all repository indexes |
| `build` | `bnd build` | every project directory containing `bnd.bnd`; `WARN` when bnd reports warnings (e.g. empty bundles, unused `-privatepackage`) |
| `resolve` | `bnd resolve resolve -W <file>.bndrun` | all bndruns except include-only files (referenced by another bndrun in the same directory, e.g. `*_shared.bndrun`); `WARN` if committed `-runbundles` drift |
| `run` | `bnd run` / `bnd runtests` | only bndruns matching the host platform (`*_linux.gtk.x86-64.bndrun` etc.) or platform neutral ones; `-XstartOnFirstThread` only on macOS; SWTBot uses a dedicated resolved OSGi launch harness (with headless AWT on macOS) and must produce JUnit XML with at least one test and no failures (0 tests = `FAIL`); other `-tester`/`Test-Cases` bndruns use `runtests`; apps run until `--run-timeout` and pass when the log has no error markers; when the bndrun sets `org.osgi.service.http.port` the port must answer HTTP; Linux without `DISPLAY` uses `xvfb-run` |

## Usage

Prerequisites: bash 4+, Java 21 (`JAVA_HOME`), perl, curl, git, `jar` from the
JDK. The bnd CLI still reads the public master index, so GitHub must be
reachable. The testbed disables the JVM XML general and total entity size limits
for bnd so large repository index entries can be parsed.

```bash
bash testbed/testbed.sh --list                                  # fragment slugs
bash testbed/testbed.sh                                         # release bnd, individual + all-in-one
bash testbed/testbed.sh --bnd snapshot --include-archived
bash testbed/testbed.sh --bnd rc                                # newest release candidate newer than the release
bash testbed/testbed.sh --fragment demo-webapp --fragment eclipse-apps__headless
bash testbed/testbed.sh --bnd 7.4.0 --skip-run --keep-all
bash testbed/testbed.sh --bnd 7.5.0-RC1
bash testbed/testbed.sh --bnd /path/to/biz.aQute.bnd.jar
bash testbed/lib/fetch-bnd.sh --list-rc                         # RC versions newer than the release
```

Options:

| Option | Meaning |
| --- | --- |
| `--bnd release\|snapshot\|rc\|<version>\|<jar>` | bnd CLI; `release` from Maven Central, `snapshot` latest timestamped build and `rc` newest release candidate newer than the release from `bndtools.jfrog.io`; `<version>` like `7.4.0` or `7.5.0-RC1` (default `release`) |
| `--fragment <slug>` | test only this fragment (repeatable) |
| `--individual` / `--all-in-one` | select test kinds (default: both) |
| `--include-archived` | also test archived Eclipse fragments individually |
| `--skip-run` | resolve only |
| `--run-timeout <s>` | launch time for long running apps (default 90) |
| `--keep-all` | keep passing workspaces too |
| `--work-dir <dir>` | output directory (default `testbed/work/<os>-<bnd>-<timestamp>`, must be empty) |
| `--demo` | opt-in paced macOS SWTBot walkthrough; requires exactly `--fragment eclipse-apps__swtbot-tests`, retains workspace |
| `--demo-step-seconds <1..60>` | how long each demo state remains visible (default 4); normal tests keep their existing speed |
| `--demo-record manual\|none` | wait for manual macOS recording (default), or rehearse without recording |

Environment: `JAVA_HOME`; `TESTBED_CURL_OPTS` for extra curl options (for
example `--ssl-no-revoke` behind TLS interception).

Slugs are the fragment path with `/` replaced by `__`, e.g.
`eclipse-apps__app-ui`, `eclipse__eclipse_4.41_platform`.

Exit code is `1` when any step failed.

## Record a macOS Demo

The demo reuses the real build, resolve, SWTBot lifecycle scenario, assertions,
JUnit XML, and report. It activates the RCP window, shows the Sample Part and
its five rows, selects each row, and holds the Quit confirmation before
closing. SWTBot actions use a 750 ms playback delay; meaningful states remain
visible for `--demo-step-seconds`. Ordinary tests keep the 100 ms delay and
have no demo holds. SWTBot may trigger widget events without moving the system
pointer or animating menus.
Demo row changes use the SWT selection API on the UI thread, then immediately
timestamp the result. This avoids extra SWTBot notification delays shifting
the selection captions; holds still run on the background test thread.

Use an unlocked, logged-in Mac and an agreed recording region/time slot,
especially on a shared machine. Close sensitive windows and avoid notifications.
Authorize only the recording application under **System Settings > Privacy &
Security > Screen Recording** if requested; restarting it may be necessary.
Accessibility authorization is not required for in-process SWTBot actions.
No microphone, system preference, or screen recording is enabled by the testbed.

On this Apple Silicon Mac, Homebrew Bash and Java 21 can be selected as follows:

```bash
export JAVA_HOME="$(/usr/libexec/java_home -v 21)"
/opt/homebrew/bin/bash testbed/testbed.sh \
  --bnd snapshot \
  --fragment eclipse-apps__swtbot-tests \
  --demo --demo-step-seconds 4 --demo-record manual
```

The demo prepares and resolves everything **before** its recording checkpoint.
It defaults to a launch deadline of at least 240 seconds, increased for longer
state holds; `--run-timeout` overrides this. Keep enough time for cold startup
and all holds. Preparation failure never prompts you to record.

1. Rehearse first with `--demo-record none`. This opens/closes the real app and
   generates step events, but never starts recording.
2. Run with `--demo-record manual` in an interactive terminal. At **Demo ready**,
   press **Shift-Command-5**, choose **Record Selected Portion**, frame only the
   intended app area, choose a local save location, and set microphone to **None**.
   Leave space for the Quit dialog. A short pilot is recommended before a full take.
3. Start recording, return to the terminal, and type `start` followed by Enter.
   Any other response cancels before launch.
4. After the walkthrough, stop using **Command-Control-Escape** or the menu-bar
   stop button. The testbed does not stop a manually started recording, including
   on failure or cancellation.
5. Save/move the movie to `<work-dir>/eclipse-apps__swtbot-tests/demo/demo.mov`.
   Review the JUnit result and video locally before sharing anything.

Demo outputs live beside the retained workspace, not in temporary runtime storage:

```text
<work-dir>/eclipse-apps__swtbot-tests/demo/
  capture.log           recording instructions and launch completion
  events.tsv            monotonic step starts/ends; completion or abortion
  demo.mov              your manually recorded video, if supplied
  captions.srt          generated after explicit synchronization
  captions.vtt
  timing.tsv
```

The report links existing demo outputs. If you add the movie or subtitles after
the run, regenerate its links with
`perl testbed/lib/report.pl <work-dir> .`.
Demo runs omit full-desktop screenshots from the test; existing app-window
screenshots remain inside the retained workspace. The macOS launch still uses
`-XstartOnFirstThread` and headless **AWT** to avoid a startup deadlock; native
**SWT** windows are not made headless by that setting.

### Add synchronized subtitles

Step events record actual execution, not assumed delays. A demo must complete
its lifecycle assertions before caption conversion accepts its events. Also
check the testbed/JUnit result: later teardown failures are not movie success.
Interrupted or incomplete events are rejected.

Open the movie and find the timestamp where **Sample item 1 first becomes
selected** (`select-1`). Supply that movie time in seconds, up to three decimal
places, and the total movie duration. The converter uses that visual anchor to
align all cues, saves the measured offset, and rejects cues outside the movie.
Do not treat pressing Enter or starting a recorder process as the first frame.

```bash
# Example only: replace paths and measured times for your take.
perl testbed/lib/demo-captions.pl \
  --events <work-dir>/eclipse-apps__swtbot-tests/demo/events.tsv \
  --output-dir <work-dir>/eclipse-apps__swtbot-tests/demo \
  --sync-step select-1 --sync-at 25.350 --duration 70.000
```

Existing caption files are not overwritten. Use a fresh output directory for
a revised alignment. Inspect first selection, confirmation, and shutdown cues;
target alignment within 0.5 seconds.

Optional MP4 with selectable subtitles (requires FFmpeg):

```bash
ffmpeg -i demo.mov -i captions.srt \
  -map 0:v:0 -map 1:0 -c:v libx264 -pix_fmt yuv420p -c:s mov_text \
  -metadata:s:s:0 language=eng -movflags +faststart demo-captioned.mp4
```

Player support varies; keep the external SRT/VTT too. The FFmpeg installation
inspected on this Mac supports `mov_text`, but lacks `subtitles`/`ass` filters,
so burned-in captions are not included. Native CLI recording automation is
also deferred until permission, framing, and reliable movie finalization have
been verified in a consented pilot. `--demo-record native` is not supported.

Only the app walkthrough is recorded by this workflow. Build/resolve output
remains in logs; demonstrating those steps would require a separately framed
terminal recording.

Focused, display-free checks:

```bash
prove testbed/tests/*.t
```

## Output

```
<work-dir>/
  REPORT.md            navigable report (summary, issues with log tails, all steps)
  results.tsv          every step as TSV
  meta.env             os, java, bnd version, git sha, ...
  testbed-index.bnd    generated local fragment index
  zips/<slug>.zip      fragments as offered to bnd
  <test>/
    status.tsv
    logs/NN-<step>-<subject>.log
    ws/                kept only on failure (or --keep-all)
```

In CI, `TESTBED_BND_CHANNELS` in `.github/workflows/testbed.yml` controls the
bnd matrix. It accepts a space- or comma-separated list of `release`,
`snapshot`, and `rc`; `rc` expands to every release candidate newer than the
latest release (newest RC per version). It defaults to `release snapshot`;
the release channel follows the latest published release rather than a fixed version.
Results are visible in GitHub without downloading artifacts:

- **Job summary**: each matrix job writes its `REPORT.md` summary table, plus
  a collapsed *Issues* section with FAIL/WARN details and log tails.
- **Annotations**: `lib/annotate.pl` turns every FAIL/WARN row of
  `results.tsv` into an `::error`/`::warning` annotation on the run.
- **SWTBot check**: `lib/junit.pl` turns the SWTBot JUnit XML
  (`logs/junit-*/TEST-*.xml`) into a job-summary table, `::error` annotations
  on the failing test source line, and a check run `SWTBot / <os> / bnd <bnd>`
  created through the REST API. Fork PRs only get the summary and annotations
  because their token cannot create checks.
- **Combined report**: the `summary` job shows a one-page overview with each
  job's bnd CLI version, Java version, test counts, and aggregated fragment
  outcomes.
- **PR comment**: for same-repository PRs, `lib/pr-comment.sh` posts the
  overview as a single comment and updates it on each run. Set
  `TESTBED_PR_COMMENT` to anything other than `true` to disable it.

The bndtools organization only allows actions owned by bndtools or GitHub, so
these surfaces are implemented with in-repository scripts and `gh api`
instead of marketplace actions.

### Independent CI for bnd master

[Poll bnd master](../.github/workflows/poll-bnd-master.yml) runs every
15 minutes and can also be started manually. It reads the public master
commit SHA from `bndtools/bnd` and compares it with the most recently
dispatched [bnd master fragment testbed](../.github/workflows/bnd-master.yml).
An unchanged SHA does not start another build, including when its previous
run failed or is still running. Failed runs can be rerun in Actions.

For a new SHA, the poller dispatches the source testbed **in this repository**
using its own `GITHUB_TOKEN` with `actions: write`. No cross-repository
credential, webhook, workflow, check, status, or comment is added to bnd.
Only public source reads go to bnd; failures cannot affect its CI or merges.
GitHub schedules and runner availability can delay execution. Multiple
master updates between polls are coalesced to the latest revision, and
GitHub concurrency keeps at most one running and one pending source run.

The source workflow checks out the immutable bnd SHA, builds
`:biz.aQute.bnd:build` with the Gradle wrapper (skipping unit and OSGi tests
covered by bnd's CI), and uploads
`biz.aQute.bnd/generated/biz.aQute.bnd.jar` as a same-run artifact.
It calls the local reusable `testbed.yml` at the same workspace-templates
revision, with archived fragments enabled. For a manual source run, supply
the full bnd master commit SHA as `bnd_sha`.

The reusable workflow requires `bnd_artifact` (the artifact name) and accepts
`templates_ref` (default `master`) and `include_archived` (default `false`).
It checks out **workspace-templates**, not the caller's source tree, downloads
the CLI artifact on each OS, and tests that exact JAR instead of a published
snapshot. A missing JAR fails the job rather than falling back to a snapshot.
Reports, checks, and artifacts belong only to workspace-templates.
Source runs do not post PR comments. Native workspace-templates runs retain
their configured bnd channels, PR comments, and separate concurrency group.
The root [README](../README.md) links both workflow status badges.

Both new workflows must be merged to the default branch before polling and
manual dispatch are available. No change in bnd is needed.

Artifacts are still uploaded for full logs: the whole work directory (minus
repository caches) as `testbed-<os>-<bnd>`, and `testbed-all` with one
`REPORT.md` per matrix entry plus the combined `REPORT.md` and `OVERVIEW.md`.
