#!/usr/bin/env bash
# Opt-in macOS demo helpers. Source after common.sh.

demo_validate_options() {
  if (( DEMO == 0 )); then
    [[ -z "$DEMO_STEP_SECONDS" && -z "$DEMO_RECORD" ]] || die "demo options require --demo" 2
    return 0
  fi
  is_macos || die "--demo currently supports macOS only" 2
  (( ${#FRAGMENTS[@]} == 1 )) && [[ "${FRAGMENTS[0]}" == eclipse-apps__swtbot-tests ]] ||
    die "--demo requires exactly --fragment eclipse-apps__swtbot-tests" 2
  (( INDIVIDUAL == 0 && ALL_IN_ONE == 0 && INCLUDE_ARCHIVED == 0 && SKIP_RUN == 0 && LIST == 0 )) ||
    die "--demo cannot be combined with --individual, --all-in-one, --include-archived, --skip-run or --list" 2
  DEMO_STEP_SECONDS="${DEMO_STEP_SECONDS:-4}"
  [[ "$DEMO_STEP_SECONDS" =~ ^([1-9]|[1-5][0-9]|60)$ ]] ||
    die "--demo-step-seconds must be an integer from 1 to 60" 2
  DEMO_RECORD="${DEMO_RECORD:-manual}"
  case "$DEMO_RECORD" in
    manual) [[ -t 0 ]] || die "manual recording requires an interactive terminal; use --demo-record none for a rehearsal" 2 ;;
    none) ;;
    *) die "--demo-record must be manual or none (automatic recording is not enabled)" 2 ;;
  esac
  if (( RUN_TIMEOUT_SET == 0 )); then
    RUN_TIMEOUT=$((120 + DEMO_STEP_SECONDS * 10))
    (( RUN_TIMEOUT >= 240 )) || RUN_TIMEOUT=240
  fi
  KEEP_ALL=1
}

demo_harness_properties() {
  cat <<EOF

-runproperties.testbed-demo: \\
	testbed.demo=true,\\
	testbed.demo.holdMillis=$((DEMO_STEP_SECONDS * 1000)),\\
	testbed.demo.events='\${workspace}/../demo/events.tsv'
EOF
}

demo_ready() {
  local answer
  mkdir -p "$DEMO_DIR" || return 1
  {
    printf 'Demo ready: Eclipse RCP lifecycle; %ss per state; launch deadline %ss.\n' "$DEMO_STEP_SECONDS" "$RUN_TIMEOUT"
    printf 'Outputs: %s\n' "$DEMO_DIR"
    if [[ "$DEMO_RECORD" == manual ]]; then
      printf 'Use an agreed private screen region and time slot on this shared machine.\n'
      printf 'Press Shift-Command-5, choose Record Selected Portion, microphone None.\n'
      printf 'Start recording, return here, then type start. Anything else cancels.\n'
    else
      printf 'Rehearsal only: no screen recording will be started.\n'
    fi
  } | tee "$DEMO_DIR/capture.log" >&2 || return 1
  if [[ "$DEMO_RECORD" == manual ]]; then
    if ! IFS= read -r answer || [[ "$answer" != start ]]; then
      printf 'Demo cancelled before launch. Stop any manual recording.\n' | tee -a "$DEMO_DIR/capture.log" >&2
      return 1
    fi
  fi
}

demo_finished() {
  {
    if [[ "$DEMO_RECORD" == manual ]]; then
      printf 'The launch ended. Stop recording with Command-Control-Escape or the menu-bar stop button.\n'
      printf 'Save the recording as %s/demo.mov. Inspect the JUnit result before sharing.\n' "$DEMO_DIR"
    fi
    printf 'Step events: %s/events.tsv\n' "$DEMO_DIR"
    printf 'For subtitles, locate the first selected row (select-1) in the movie and follow testbed/README.md.\n'
  } | tee -a "$DEMO_DIR/capture.log" >&2
}
