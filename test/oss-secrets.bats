#!/usr/bin/env bats
# oss-secrets, run against fake gh, gpg, security and curl (test/fakes) that record their calls.

setup() {
  export FAKE_DIR="$BATS_TEST_TMPDIR/fake"
  mkdir -p "$FAKE_DIR/keychain" "$FAKE_DIR/workflows/jwcarman/mimeo"
  export PATH="$BATS_TEST_DIRNAME/fakes:$PATH"
  SCRIPT="$BATS_TEST_DIRNAME/../home/.local/bin/oss-secrets"
  # A revoked ed25519 key and the current RSA signing key.
  cat > "$FAKE_DIR/gpg-keys" <<'KEYS'
sec:r:255:22:0DE19C9D88B89E43:1733184000::::::sc:::+:::23::0:
uid:r::::1733184000::AAAA::James Carman <jwcarman@gmail.com>::::::::::0:
sec:u:4096:1:B0A0CD5A0947944B:1764720000:1859328000::u:::scSC:::+:::23::0:
uid:u::::1764720000::BBBB::James Carman <jwcarman@gmail.com>::::::::::0:
KEYS
  printf 'the-passphrase' > "$FAKE_DIR/keychain/gpg-passphrase"
  printf 'the-username' > "$FAKE_DIR/keychain/central-username"
  printf 'the-token' > "$FAKE_DIR/keychain/central-token"
  printf 'jwcarman/mimeo\n' > "$FAKE_DIR/repos"
  printf 'server-id: central\n' > "$FAKE_DIR/workflows/jwcarman/mimeo/maven-publish.yml"
}

# On Bash 3.2 a failing [[ ]] or ! command mid-test does not fail it: assertions end in
# `|| false`, and negations go through refute.
refute() { if "$@"; then echo "expected to fail: $*" >&2; return 1; fi; }

# --- the signing key -------------------------------------------------------------------------

@test "the signing key is the one key that can sign and is neither revoked nor expired" {
  run "$SCRIPT" --dry-run jwcarman/mimeo
  [ "$status" -eq 0 ]
  [[ "$output" == *"signing key B0A0CD5A0947944B"* ]] || false
}

@test "two valid signing keys is an error naming both, and nothing is set" {
  echo 'sec:u:4096:1:1111222233334444:1764720000:::u:::scSC:::+:::23::0:' >> "$FAKE_DIR/gpg-keys"
  run "$SCRIPT" jwcarman/mimeo
  [ "$status" -eq 1 ]
  [[ "$output" == *"B0A0CD5A0947944B"* && "$output" == *"1111222233334444"* ]] || false
  [[ "$output" == *"--gpg-key"* ]] || false
  refute grep -q "secret set" "$FAKE_DIR/calls"
}

@test "--gpg-key picks the key" {
  run "$SCRIPT" --dry-run --gpg-key 1111222233334444 jwcarman/mimeo
  [ "$status" -eq 0 ]
  [[ "$output" == *"signing key 1111222233334444"* ]] || false
}

# --- the keychain ----------------------------------------------------------------------------

@test "a missing keychain item stops the run before any secret is set, with the add command" {
  rm "$FAKE_DIR/keychain/central-token"
  run "$SCRIPT" jwcarman/mimeo
  [ "$status" -eq 1 ]
  [[ "$output" == *"security add-generic-password -s oss-secrets -a central-token -w"* ]] || false
  refute grep -q "secret set" "$FAKE_DIR/calls"
}

# --- repositories and setting ----------------------------------------------------------------

@test "--all lists source, public, unarchived repositories whose workflows publish to Central" {
  printf 'jwcarman/mimeo\njwcarman/codec\njwcarman/dotfiles\n' > "$FAKE_DIR/repos"
  mkdir -p "$FAKE_DIR/workflows/jwcarman/codec" "$FAKE_DIR/workflows/jwcarman/dotfiles"
  printf 'server-id: central\n' > "$FAKE_DIR/workflows/jwcarman/codec/release.yml"
  printf 'runs-on: ubuntu-latest\n' > "$FAKE_DIR/workflows/jwcarman/dotfiles/ci.yml"
  run "$SCRIPT" --dry-run --all
  [ "$status" -eq 0 ]
  [[ "$output" == *"jwcarman/mimeo"* && "$output" == *"jwcarman/codec"* ]] || false
  [[ "$output" != *"jwcarman/dotfiles"* ]] || false
  grep -q -- "gh repo list jwcarman --source --no-archived --visibility public" "$FAKE_DIR/calls"
}

@test "setting a repository sends each value on stdin, never as an argument" {
  run "$SCRIPT" jwcarman/mimeo
  [ "$status" -eq 0 ]
  refute grep -q -e the-passphrase -e the-username -e the-token "$FAKE_DIR/calls"
  [ "$(cat "$FAKE_DIR/set/jwcarman_mimeo_CENTRAL_TOKEN_PASSWORD")" = "the-token" ]
  [ "$(cat "$FAKE_DIR/set/jwcarman_mimeo_CENTRAL_TOKEN_USERNAME")" = "the-username" ]
  [ "$(cat "$FAKE_DIR/set/jwcarman_mimeo_GPG_SIGNING_KEY_PASSWORD")" = "the-passphrase" ]
  grep -q "key B0A0CD5A0947944B" "$FAKE_DIR/set/jwcarman_mimeo_GPG_SIGNING_KEY"
  [[ "$output" != *the-token* && "$output" != *"PRIVATE KEY"* ]] || false
}

@test "--dry-run sets nothing, exports no key, and names the missing secrets" {
  mkdir -p "$FAKE_DIR/secrets"
  printf 'GPG_SIGNING_KEY 2026-12-03T13:52:00Z\n' > "$FAKE_DIR/secrets/jwcarman_mimeo"
  run "$SCRIPT" --dry-run jwcarman/mimeo
  [ "$status" -eq 0 ]
  [ ! -d "$FAKE_DIR/set" ]
  refute grep -q "export-secret-keys" "$FAKE_DIR/calls"
  [[ "$output" == *"GPG_SIGNING_KEY 2026-12-03"* ]] || false
  [[ "$output" == *"missing"*"CENTRAL_TOKEN_PASSWORD"* ]] || false
}

@test "a failing repository does not stop the others, and the exit is non-zero" {
  printf 'jwcarman/codec\njwcarman/mimeo\n' > "$FAKE_DIR/repos"
  mkdir -p "$FAKE_DIR/fail"; touch "$FAKE_DIR/fail/jwcarman_codec"
  run "$SCRIPT" jwcarman/codec jwcarman/mimeo
  [ "$status" -eq 1 ]
  [ -f "$FAKE_DIR/set/jwcarman_mimeo_CENTRAL_TOKEN_PASSWORD" ]
  [[ "$output" == *"jwcarman/codec"*"failed"* ]] || false
}

@test "no repository and no --all prints the usage and exits 2" {
  run "$SCRIPT"
  [ "$status" -eq 2 ]
  [[ "$output" == *"usage: oss-secrets"* ]] || false
}

# --- Sonar cleanup and the keyserver ---------------------------------------------------------

@test "--drop-sonar-token deletes it only where the workflows use sonarqube-auth-action" {
  printf 'jwcarman/mimeo\njwcarman/codec\n' > "$FAKE_DIR/repos"
  mkdir -p "$FAKE_DIR/workflows/jwcarman/codec" "$FAKE_DIR/secrets"
  printf 'server-id: central\n' > "$FAKE_DIR/workflows/jwcarman/codec/release.yml"
  printf 'uses: SonarSource/sonarqube-auth-action@b372e2c\n' > "$FAKE_DIR/workflows/jwcarman/mimeo/ci.yml"
  printf 'SONAR_TOKEN 2026-01-01T00:00:00Z\n' > "$FAKE_DIR/secrets/jwcarman_mimeo"
  printf 'SONAR_TOKEN 2026-01-01T00:00:00Z\n' > "$FAKE_DIR/secrets/jwcarman_codec"
  run "$SCRIPT" --drop-sonar-token jwcarman/mimeo jwcarman/codec
  [ "$status" -eq 0 ]
  [ -f "$FAKE_DIR/deleted/jwcarman_mimeo_SONAR_TOKEN" ]
  [ ! -f "$FAKE_DIR/deleted/jwcarman_codec_SONAR_TOKEN" ]
  [[ "$output" == *"jwcarman/codec"*"SONAR_TOKEN kept"* ]] || false
}

@test "--drop-sonar-token with --dry-run deletes nothing" {
  printf 'uses: SonarSource/sonarqube-auth-action@b372e2c\n' > "$FAKE_DIR/workflows/jwcarman/mimeo/ci.yml"
  mkdir -p "$FAKE_DIR/secrets"; printf 'SONAR_TOKEN 2026-01-01T00:00:00Z\n' > "$FAKE_DIR/secrets/jwcarman_mimeo"
  run "$SCRIPT" --dry-run --drop-sonar-token jwcarman/mimeo
  [ "$status" -eq 0 ]
  [ ! -d "$FAKE_DIR/deleted" ]
  [[ "$output" == *"SONAR_TOKEN would be deleted"* ]] || false
}

@test "a key missing from keyserver.ubuntu.com is warned about, not fatal" {
  echo 22 > "$FAKE_DIR/curl-exit"
  run "$SCRIPT" jwcarman/mimeo
  [ "$status" -eq 0 ]
  [[ "$output" == *"warning"*"B0A0CD5A0947944B"*"keyserver.ubuntu.com"* ]] || false
  grep -q "keyserver.ubuntu.com/pks/lookup?op=get&search=0xB0A0CD5A0947944B" "$FAKE_DIR/calls"
  [ -f "$FAKE_DIR/set/jwcarman_mimeo_GPG_SIGNING_KEY" ]
}

# --- GitHub errors are failures, never silent skips ------------------------------------------

@test "--all stops before setting anything when the repositories cannot be listed" {
  touch "$FAKE_DIR/fail-repo-list"
  run "$SCRIPT" --all
  [ "$status" -eq 1 ]
  [[ "$output" == *"could not list"* ]] || false
  [ ! -d "$FAKE_DIR/set" ]
}

@test "--all stops before setting anything when a repository's workflows cannot be read" {
  printf 'jwcarman/mimeo\njwcarman/codec\n' > "$FAKE_DIR/repos"
  mkdir -p "$FAKE_DIR/fail-api"; touch "$FAKE_DIR/fail-api/jwcarman_codec"
  run "$SCRIPT" --all
  [ "$status" -eq 1 ]
  [[ "$output" == *"could not read the workflows of jwcarman/codec"* ]] || false
  [ ! -d "$FAKE_DIR/set" ]
}

@test "a repository with no workflows directory is simply not publishing" {
  printf 'jwcarman/mimeo\njwcarman/empty\n' > "$FAKE_DIR/repos"
  run "$SCRIPT" --dry-run --all
  [ "$status" -eq 0 ]
  [[ "$output" != *"jwcarman/empty"* ]] || false
}

@test "a set that fails part way names the failed secret and those already set" {
  mkdir -p "$FAKE_DIR/fail"; printf 'GPG_SIGNING_KEY_PASSWORD' > "$FAKE_DIR/fail/jwcarman_mimeo"
  run "$SCRIPT" jwcarman/mimeo
  [ "$status" -eq 1 ]
  [[ "$output" == *"jwcarman/mimeo: failed at GPG_SIGNING_KEY_PASSWORD (already set: GPG_SIGNING_KEY)"* ]] || false
}

@test "--drop-sonar-token counts a repository whose secrets cannot be listed as failed" {
  mkdir -p "$FAKE_DIR/fail-list"; touch "$FAKE_DIR/fail-list/jwcarman_mimeo"
  run "$SCRIPT" --drop-sonar-token jwcarman/mimeo
  [ "$status" -eq 1 ]
  [[ "$output" == *"jwcarman/mimeo: SONAR_TOKEN not deleted"* ]] || false
}

# --- the passphrase --------------------------------------------------------------------------

@test "the key is exported with the keychain passphrase on a descriptor, without a prompt" {
  run "$SCRIPT" jwcarman/mimeo
  [ "$status" -eq 0 ]
  grep -q -- "--pinentry-mode loopback --passphrase-fd" "$FAKE_DIR/calls"
  # A passphrase cached in gpg-agent would skip the check: the key's cache entries go first.
  grep -q "gpg-connect-agent clear_passphrase --mode=normal AAAAGRIP /bye" "$FAKE_DIR/calls"
  grep -q "gpg-connect-agent clear_passphrase --mode=normal BBBBGRIP /bye" "$FAKE_DIR/calls"
  refute grep -q the-passphrase "$FAKE_DIR/calls"
  grep -q "key B0A0CD5A0947944B" "$FAKE_DIR/set/jwcarman_mimeo_GPG_SIGNING_KEY"
}

@test "a keychain passphrase that does not unlock the key stops the run before anything is set" {
  printf 'the-real-passphrase' > "$FAKE_DIR/gpg-passphrase"
  run "$SCRIPT" jwcarman/mimeo
  [ "$status" -eq 1 ]
  [[ "$output" == *"gpg-passphrase"*"does not unlock"*"B0A0CD5A0947944B"* ]] || false
  [ ! -d "$FAKE_DIR/set" ]
}
