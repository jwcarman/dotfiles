#!/usr/bin/env bats
# update-tools.sh, run against fake brew, mise and osascript (test/fakes) that record their calls.

setup() {
  export FAKE_DIR="$BATS_TEST_TMPDIR/fake"
  mkdir -p "$FAKE_DIR"
  export UPDATE_TOOLS_PATH_PREFIX="$BATS_TEST_DIRNAME/fakes"
  export UPDATE_TOOLS_LOG="$BATS_TEST_TMPDIR/update-tools.log"
  SCRIPT="$BATS_TEST_DIRNAME/../update-tools.sh"
}

# On Bash 3.2 a failing [[ ]] or ! command mid-test does not fail it: assertions end in
# `|| false`, and negations go through refute.
refute() { if "$@"; then echo "expected to fail: $*" >&2; return 1; fi; }

# --- what gets upgraded ----------------------------------------------------------------------

@test "unattended runs install missing Brewfile entries without upgrading anything" {
  run "$SCRIPT" </dev/null
  [ "$status" -eq 0 ]
  grep -qx "brew bundle install --no-upgrade --file=$(cd "$BATS_TEST_DIRNAME/.." && pwd)/Brewfile" "$FAKE_DIR/calls"
}

@test "unattended runs upgrade command-line tools but never apps" {
  run "$SCRIPT" </dev/null
  [ "$status" -eq 0 ]
  grep -qx "brew upgrade --formula" "$FAKE_DIR/calls"
  refute grep -qx "brew upgrade" "$FAKE_DIR/calls"
  refute grep -q "brew upgrade --cask" "$FAKE_DIR/calls"
  grep -q "apps skipped" "$UPDATE_TOOLS_LOG"
}

@test "interactive runs upgrade apps too, where sudo can ask for a password" {
  UPDATE_TOOLS_INTERACTIVE=1 run "$SCRIPT"
  [ "$status" -eq 0 ]
  grep -qx "brew upgrade" "$FAKE_DIR/calls"
}

# --- reporting failures ----------------------------------------------------------------------

@test "a clean run reports success" {
  run "$SCRIPT" </dev/null
  [ "$status" -eq 0 ]
  grep -q "done: all steps succeeded" "$UPDATE_TOOLS_LOG"
  grep -q "All tooling up to date" "$FAKE_DIR/calls"
}

@test "an Error: line fails the step even when brew exits 0" {
  printf '==> Upgrading docker-desktop\nError: docker-desktop: Failure while executing\n' > "$FAKE_DIR/brew-bundle.out"
  run "$SCRIPT" </dev/null
  [ "$status" -eq 1 ]
  grep -q '!!! brew bundle failed' "$UPDATE_TOOLS_LOG"
  grep -q "Failed: brew bundle" "$FAKE_DIR/calls"
  refute grep -q "All tooling up to date" "$FAKE_DIR/calls"
}

@test "a non-zero exit still fails the step and later steps still run" {
  echo 1 > "$FAKE_DIR/brew-update-exit"
  run "$SCRIPT" </dev/null
  [ "$status" -eq 1 ]
  grep -q '!!! brew update failed' "$UPDATE_TOOLS_LOG"
  grep -qx "mise upgrade --yes" "$FAKE_DIR/calls"
}
