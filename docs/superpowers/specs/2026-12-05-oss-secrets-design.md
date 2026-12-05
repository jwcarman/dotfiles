# oss-secrets: Maven Central publishing secrets for James's OSS repositories

Status: design, approved approach (script + login keychain), not built.

## Why

Fifteen of James's own public repositories publish to Maven Central, and every one carries the same
four Actions secrets: `GPG_SIGNING_KEY`, `GPG_SIGNING_KEY_PASSWORD`, `CENTRAL_TOKEN_USERNAME`,
`CENTRAL_TOKEN_PASSWORD`. They live on a personal account, which has no shared secrets, so each new
repository (Mimeo today) means pasting them by hand, and a new key means doing all of them again
(the last rotation, to the RSA key `B0A0CD5A0947944B` on 2026-12-03, touched 15 repositories).

## Goals

- One command for both jobs: set up a new repository, and replace the values everywhere.
- The values never appear on a command line, in a terminal, a log, or a Claude conversation: James
  runs the script; it reads them itself and pipes them to `gh secret set` on stdin.
- A dry run that shows what would change, by secret name and last-updated date only.

## Non-goals

- Shared secrets through a GitHub organization (rejected: moving 17 repositories).
- Sonar setup. Repositories move to secretless OIDC analysis one by one, as Mimeo did.
- Forks (`spring-security`, `anthropic-sdk-java`, `typescript-sdk` carry upstream publish workflows).

## Approaches considered

1. **A script James runs** (picked): one place to change, works for new repositories and rotation.
2. **A GitHub organization with shared secrets**: set once, but every repository moves.
3. Where the values come from: **macOS login keychain** (picked: Apple's Passwords app has no
   command-line access, and James prefers no pasting), or a hidden prompt each run.

## The design

- **Command:** `oss-secrets [--dry-run] [--drop-sonar-token] [--gpg-key <id>] (--all | <owner/repo>...)`,
  a Bash script (`set -euo pipefail`) at `dotfiles/home/.local/bin/oss-secrets`, linked onto the
  PATH by the existing `install.sh`.
- **Values:**
  - `GPG_SIGNING_KEY`: `gpg --armor --export-secret-keys <id>`. Without `--gpg-key`, the one secret
    key that can sign and is neither revoked nor expired; none or several is an error naming them.
  - The other three from login-keychain generic passwords, service `oss-secrets`, accounts
    `gpg-passphrase`, `central-username`, `central-token`, read with
    `security find-generic-password -s oss-secrets -a <account> -w`. A missing item stops the run
    with the command to create it: `security add-generic-password -s oss-secrets -a <account> -w`
    (with no value after `-w`, `security` prompts for it, so it stays out of shell history).
- **Repositories for `--all`:** `gh repo list jwcarman --source --no-archived --visibility public`,
  kept when a file in `.github/workflows/` contains `server-id: central`.
- **Setting:** for each repository and secret, `gh secret set <NAME> -R <repo>` with the value on
  stdin. All values are read before the first repository is touched, so a failure leaves nothing
  half-done because of a missing value.
- **Report:** a line per repository: the secrets set (or, with `--dry-run`, missing or last
  updated), then the count. Exit non-zero if any repository failed.
- **`--drop-sonar-token`:** deletes `SONAR_TOKEN` only from repositories whose workflows use
  `SonarSource/sonarqube-auth-action`; others are reported and left alone.
- **Keyserver check:** before setting anything, warn if the key's public half isn't on
  `keyserver.ubuntu.com` (Central verifies signatures against public keyservers).

## Verification

- `shellcheck` clean (added to the Brewfile).
- `oss-secrets --dry-run --all` lists the 15 repositories plus Mimeo, with Mimeo missing all four.
- `oss-secrets jwcarman/mimeo`, then `gh secret list -R jwcarman/mimeo` shows the four names updated now.

## Left to the builder

- Output formatting, helper function layout, and the exact error wording.
