# oss-secrets Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Bash command that sets the four Maven Central publishing secrets on one or all of James's OSS repositories, reading the values from gpg and the login keychain.

**Architecture:** One script, `home/.local/bin/oss-secrets`, built from small functions. Tests run it with fake `gh`, `gpg`, `security` and `curl` executables first on `PATH`, which record their calls and stdin in a temporary directory.

**Tech Stack:** Bash 3.2+ (macOS) with `set -euo pipefail`, GitHub CLI, GnuPG, macOS `security`, bats-core, shellcheck.

**Spec:** `docs/superpowers/specs/2026-12-05-oss-secrets-design.md`

## Global Constraints

- Values never on a command line, in output, or in a log: `gh secret set` reads them on stdin; output names secrets only.
- Keychain service `oss-secrets`, accounts `gpg-passphrase`, `central-username`, `central-token`.
- Secret names `GPG_SIGNING_KEY`, `GPG_SIGNING_KEY_PASSWORD`, `CENTRAL_TOKEN_USERNAME`, `CENTRAL_TOKEN_PASSWORD`.
- `--all` = `gh repo list jwcarman --source --no-archived --visibility public` filtered to repos with a workflow containing `server-id: central`.
- All values read before the first repository is touched.
- shellcheck clean, no `# shellcheck disable`.

## Review Focus

1. A keychain item missing: the run stops before any `gh secret set`, printing the `security add-generic-password` command. Test in Task 1.
2. Two valid signing keys: error naming both, nothing set. Test in Task 1.
3. A repository whose secret set fails: the others still run, exit is non-zero. Test in Task 2.
4. A fork or archived repository never appears in `--all` (the `gh repo list` flags carry it; asserted by the fake's recorded arguments). Test in Task 2.
5. `--drop-sonar-token` on a repository without OIDC Sonar leaves its `SONAR_TOKEN`. Test in Task 3.

---

### Task 1: Reading the values

**Files:** Create `home/.local/bin/oss-secrets`, `test/oss-secrets.bats`, `test/fakes/{gh,gpg,security,curl}`; modify `Brewfile` (add `shellcheck`, `bats-core`).

**Interfaces:** the script, when sourced with `OSS_SECRETS_SOURCED=1`, defines functions without running `main`. Produces `signing_key_id [--gpg-key id]` (prints the key id) and `keychain_value <account>` (prints the value).

- [ ] Write failing tests: `signing key is the one valid signing key` (fake gpg lists a revoked ed25519 key and a valid RSA key → `B0A0CD5A0947944B`); `two valid signing keys is an error naming both`; `--gpg-key wins`; `a missing keychain item stops the run before any secret is set and prints the add command` (fake security exits 44 for `central-token`; recorded gh calls contain no `secret set`; output contains `security add-generic-password -s oss-secrets -a central-token -w`).
- [ ] Run `bats test/oss-secrets.bats` → fails (no script).
- [ ] Implement: parse `gpg --list-secret-keys --with-colons` `sec` records (field 2 validity not `r`/`e`, field 12 contains `s`/`S`, field 5 key id).
- [ ] Run → pass; `shellcheck home/.local/bin/oss-secrets test/fakes/*` → clean.
- [ ] Commit `feat: oss-secrets reads the signing key and keychain values`.

### Task 2: Repositories, setting, dry run

**Interfaces:** `publishing_repos` (prints `owner/repo` per line); `set_secrets <repo>`; `main "$@"`.

- [ ] Failing tests: `--all lists source, public, unarchived repos that publish` (fake gh: three repos, one whose workflow lacks `server-id: central`; recorded `repo list` args include `--source --no-archived --visibility public`); `setting a repo sends each value on stdin, never as an argument` (recorded args contain no value; recorded stdin of `secret set CENTRAL_TOKEN_PASSWORD` equals the keychain fake's value); `--dry-run sets nothing and names missing secrets`; `a failing repo does not stop the others and the exit is non-zero`; `no repository argument and no --all prints usage and exits 2`.
- [ ] Run → fail. Implement. Run → pass; shellcheck clean.
- [ ] Commit `feat: oss-secrets sets the publishing secrets on one or all repositories`.

### Task 3: Sonar cleanup and keyserver warning

- [ ] Failing tests: `--drop-sonar-token deletes it only where the workflows use sonarqube-auth-action`; `a key missing from keyserver.ubuntu.com is warned about, not fatal` (fake curl exits 22).
- [ ] Run → fail. Implement. Run → pass; shellcheck clean.
- [ ] Commit `feat: oss-secrets drops SONAR_TOKEN after OIDC and checks the keyserver`.

### Task 4: Live check (read-only)

- [ ] `brew bundle install --file=Brewfile`; `./install.sh` links the script (or `ln -s` it if the full install is unwanted).
- [ ] `oss-secrets --dry-run --all`: expect the 15 publishing repositories plus `jwcarman/mimeo`, Mimeo missing all four. (Needs the keychain items James adds; without them it stops with the add commands, which is also a pass of Review Focus 1.)
- [ ] The real run on Mimeo is James's: `oss-secrets jwcarman/mimeo`.
