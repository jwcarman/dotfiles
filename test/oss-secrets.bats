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

calls() { cat "$FAKE_DIR/calls"; }

# --- the signing key -------------------------------------------------------------------------

@test "the signing key is the one key that can sign and is neither revoked nor expired" {
  run "$SCRIPT" --dry-run jwcarman/mimeo
  [ "$status" -eq 0 ]
  [[ "$output" == *"signing key B0A0CD5A0947944B"* ]]
}

@test "two valid signing keys is an error naming both, and nothing is set" {
  echo 'sec:u:4096:1:1111222233334444:1764720000:::u:::scSC:::+:::23::0:' >> "$FAKE_DIR/gpg-keys"
  run "$SCRIPT" jwcarman/mimeo
  [ "$status" -eq 1 ]
  [[ "$output" == *"B0A0CD5A0947944B"* && "$output" == *"1111222233334444"* ]]
  [[ "$output" == *"--gpg-key"* ]]
  ! grep -q "secret set" "$FAKE_DIR/calls"
}

@test "--gpg-key picks the key" {
  run "$SCRIPT" --dry-run --gpg-key 1111222233334444 jwcarman/mimeo
  [ "$status" -eq 0 ]
  [[ "$output" == *"signing key 1111222233334444"* ]]
}

# --- the keychain ----------------------------------------------------------------------------

@test "a missing keychain item stops the run before any secret is set, with the add command" {
  rm "$FAKE_DIR/keychain/central-token"
  run "$SCRIPT" jwcarman/mimeo
  [ "$status" -eq 1 ]
  [[ "$output" == *"security add-generic-password -s oss-secrets -a central-token -w"* ]]
  ! grep -q "secret set" "$FAKE_DIR/calls"
}
