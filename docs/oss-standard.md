# Standard setup for jwcarman OSS Java libraries

Status: **PROPOSAL. Nothing has been changed in any repo.** Survey date 2026-12-13.
Reference repo: `jwcarman/codec`. Surveyed: codec, bulla, nessy, migratory, who, substrate,
continuum, specular, odyssey, occlude, methodical, jpa-utils, bolt-spring-boot, oss-parent.

Rules this standard has to honor: no warning suppression, no star imports, open-source tools
preferred, no secrets handled here (`oss-secrets` owns those), file changes only through PRs.

## 1. What the survey found (the short version)

1. **Labels are the Dependabot error.** Dependabot only applies labels that already exist.
   Missing across the 14 repos: `dependencies` in 8, `automated` in 12, `github-actions` in 12
   (only codec and bulla have the last two). Eight repos lack all three: bolt-spring-boot, jpa-utils,
   methodical, migratory, occlude, odyssey, substrate and oss-parent (which has no Dependabot at all).
2. **continuum's `dependabot.yml` is GitHub's unfilled starter template**: `package-ecosystem: ""`.
   It is invalid and does nothing.
3. **migratory and who label only `dependencies`** (and who adds `javascript` for npm). They also
   ignore all `org.springframework.boot:*` (migratory) and `io.opentelemetry.instrumentation:*`
   (both) with no version bound, so those never update. Deliberate or forgotten, I can't tell.
4. **Only codec guards the release.** Its publish workflow refuses a tag not on `main` and passes the
   tag through `env:`. The other 11 publish workflows lack the main-guard, and 4 of them
   (bolt-spring-boot, methodical, odyssey, specular: no `RELEASE_TAG` env) interpolate the tag name
   straight into a `run:` script. That is a shell-injection shape. bulla has no publish workflow yet.
5. **Only codec has rulesets** (`Protect main`, `Release tags are immutable`). jpa-utils has a
   Copilot-review ruleset only. The other 11 repos have no branch protection at all, so the codec
   publish-guard comment ("main is protected") isn't true for them.
6. **SonarQube Cloud is already uniform.** All 13 library repos use `SonarSource/sonarqube-auth-action`
   at the same pinned SHA (`b372e2c…`, v1.2), `id-token: write`, no `SONAR_TOKEN`, and a pom with
   `sonar.organization=jwcarman`, `sonar.host.url`, `sonar.projectKey=jwcarman_<repo>`. Nothing to fix.
   oss-parent has only `sonar.plugin.version` (it isn't analyzed; fine).
7. **The Sonar step has three shapes.** codec/bulla: `verify`, then a separate `sonar:sonar` step
   (gate not awaited). jpa-utils: one `verify sonar:sonar -Dsonar.qualitygate.wait=true`
   (job fails when the gate fails). Others: one combined `verify sonar:sonar` with no wait.
8. **Nobody uses `oss-parent` as a parent POM.** All 13 libraries carry their own plugin and profile
   config (two use `spring-boot-starter-parent`). oss-parent is 1.0.0-SNAPSHOT with no workflows,
   no Dependabot, no SECURITY.md, and private vulnerability reporting off. Adopting it is a separate
   project; this standard only brings its repo hygiene into line.
9. **No SpotBugs anywhere** (consistent with your bulla decision). Spotless is in every pom.
   JaCoCo is in every pom and wired into the `ci` profile with the Sonar steps; multi-module repos
   (migratory, nessy, who, occlude) point `sonar.coverage.jacoco.xmlReportPaths` at an aggregate
   report. Coverage thresholds were not compared (see section 8).
10. **Two repos use Sonar suppression**: continuum and nessy set `sonar.issue.ignore.multicriteria`
    (S100, S101, S2326 and more). That conflicts with the no-suppression rule. Out of scope for the sync
    script; listed in section 7 so you can decide.
11. **Action versions drift.** codec/bulla/jpa-utils/odyssey/occlude/specular on `checkout@v7`,
    `setup-java@v6` (odyssey: `setup-java@v5`); substrate/methodical/continuum/bolt on `@v6`/`@v5`;
    nessy docs on `checkout@v5`; continuum docs on `deploy-pages@v4`; who/migratory pin everything to
    commit SHAs. bolt-spring-boot builds on JDK 21, everyone else JDK 25.

## 2. Canonical label set

12 labels in every repo. Names and colors are GitHub's defaults plus the three Dependabot labels
(codec's values):

| Label | Color | Description |
|---|---|---|
| bug | d73a4a | Something isn't working |
| documentation | 0075ca | Improvements or additions to documentation |
| duplicate | cfd3d7 | This issue or pull request already exists |
| enhancement | a2eeef | New feature or request |
| good first issue | 7057ff | Good for newcomers |
| help wanted | 008672 | Extra attention is needed |
| invalid | e4e669 | This doesn't seem right |
| question | d876e3 | Further information is requested |
| wontfix | ffffff | This will not be worked on |
| dependencies | 0366d6 | Dependency updates |
| automated | ededed | Automated PRs |
| github-actions | 000000 | GitHub Actions updates |

Exception slot: `javascript` (ffa221-style, "Pull requests that update javascript code") only in repos
whose Dependabot has an `npm` ecosystem (today: who).

Not in the set: `java` (codec/continuum/nessy/specular have it; Dependabot doesn't apply it when
`labels:` is set), `accessibility` (bulla/continuum/migratory/nessy/occlude, stray GitHub default).
The script will **create/update** labels and leave the extras alone unless run with `--prune-labels`.

## 3. `dependabot.yml` template

Copy codec's, with exception slots. Everything outside `# SLOT` markers is identical in every repo.
This is codec's file; changes from codec are marked **(changed)**.

```yaml
version: 2
updates:
  # Maven dependencies
  - package-ecosystem: "maven"
    directory: "/"
    schedule:
      interval: "weekly"
      day: "monday"
      time: "09:00"
      timezone: "America/New_York"
    open-pull-requests-limit: 10
    labels:
      - "dependencies"
      - "automated"
    commit-message:
      prefix: "deps"
      include: "scope"
    reviewers:
      - "jwcarman"
    # SLOT ignore: per-repo, each entry needs a comment saying why and when to remove it.
    groups:
      # standard groups, in every repo
      testing:
        patterns: ["org.junit*", "org.assertj*", "org.mockito*"]
        update-types: ["minor", "patch"]
      build-plugins:
        patterns:
          - "org.apache.maven.plugins*"
          - "org.jacoco*"
          - "org.sonarsource*"
          - "com.diffplug.spotless*"
        update-types: ["minor", "patch"]
      # SLOT groups: only the ones the repo has dependencies for (spring, serialization,
      # jackson, observability, model-providers, slack, publishing, ...)

  # GitHub Actions
  - package-ecosystem: "github-actions"
    directory: "/"
    schedule:
      interval: "weekly"
      day: "monday"
      time: "09:00"
      timezone: "America/New_York"
    open-pull-requests-limit: 5
    labels:
      - "dependencies"
      - "github-actions"
      - "automated"
    commit-message:
      prefix: "ci"
      include: "scope"
    reviewers:
      - "jwcarman"
    # SLOT groups: codeql (who, migratory) so the three codeql-action pins bump together

  # SLOT ecosystems: who adds npm with labels [dependencies, javascript]
```

Notes on the template:
- **codec's `io.github.ascopes*` pattern in `build-plugins` is repo-specific** (it's codec's
  compile-testing plugin) and moves to codec's groups slot. **(changed)**
- codec's `spring` and `serialization` groups move from the base to the slot; every repo's slot is
  seeded from what it has today (see drift table). **(changed)**
- **Preserved exception slot for codec and bulla, verbatim** (including codec's comment, retargeted to
  codec-crypto for codec; bulla gets the same text, since its comment must name its own module):

```yaml
    ignore:
      # Surefire/failsafe 3.6.0 provision a junit-platform that enforces the current
      # ArgumentsProvider SPI, `provideArguments(ParameterDeclarations, ExtensionContext)`.
      # Jazzer's AgentConfiguringArgumentsProvider still implements the old signature, so
      # the fuzz tests fail with a JUnitException and a NoClassDefFoundError for
      # jazzer/utils/UnsafeProvider. Jazzer 0.30.0 is the newest release and does not fix it,
      # so there is nothing to upgrade to. Without this the build-plugins group PR fails every
      # week on one member and holds the other bumps hostage with it.
      # Remove both entries once a Jazzer release supports the current SPI: check
      # https://repo1.maven.org/maven2/com/code-intelligence/jazzer-junit/ for a version
      # above 0.30.0, bump it in the fuzz module's pom.xml, and let the group bump surefire again.
      - dependency-name: "org.apache.maven.plugins:maven-surefire-plugin"
        versions: [">=3.6.0"]
      - dependency-name: "org.apache.maven.plugins:maven-failsafe-plugin"
        versions: [">=3.6.0"]
```

  The sync script must treat an existing `ignore:` block as owned by the repo and never rewrite it.
  Other existing ignores: jpa-utils and nessy `org.apache.maven:apache-maven >= 3.10.0`;
  migratory `org.springframework.boot:*`, `io.opentelemetry.instrumentation:*`; who
  `io.opentelemetry.instrumentation:*`. These are all carried into the slot unchanged.
- `reviewers:` is kept because codec has it. I believe GitHub has been moving Dependabot reviewers to
  CODEOWNERS; I have not verified that, so treat it as a question (section 8).
- The script's mechanism: render the template, then merge the repo's existing `ignore:` and extra
  groups into the slots. It does not guess; where a repo's current file doesn't parse into the
  template (continuum), it uses the base template and says so in the PR.

## 4. Workflow set

| Workflow | In which repos | Notes |
|---|---|---|
| `maven.yml` (CI + Sonar) | all 13 libraries | job id **`build`** (the required check). Sonar via OIDC as in codec. |
| `maven-publish.yml` | all 13 libraries | codec's version: main-guard + tag through `env:`. bulla needs one added. |
| `codeql.yml` | all (today: who, migratory) | `java-kotlin` + `actions` languages, `security-extended`, weekly. |
| `scorecard.yml` | all (today: who, migratory) | OpenSSF Scorecard, weekly. |
| `docs.yml` | repos with a `docs/` + `mkdocs.yml` | copy per repo (repo-specific). |
| `api-docs.yml` | repos publishing Javadoc | copy per repo; on `release` + manual. |
| `fuzz.yml` | only repos with Jazzer tests (codec, who, migratory) | copy per repo, schedules differ today. |
| `native.yml` | only repos with GraalVM tests (who, migratory) | manual only; copy per repo. |

Rules for every workflow:
- `permissions: contents: read` at the top; widen per job only (`id-token: write` for Sonar,
  `security-events: write` for CodeQL).
- Third-party and first-party actions **pinned to commit SHAs with the version in a trailing comment**;
  Dependabot's github-actions ecosystem keeps those current. This is what who/migratory do today and
  what Scorecard's Pinned-Dependencies check wants. (codec uses `@v7` tags; this is a change for it.)
- JDK 25 / Liberica unless a repo documents why not (bolt-spring-boot is on 21: question in section 8).
- Sonar step: **one invocation, `verify sonar:sonar -Dsonar.qualitygate.wait=true`** as in jpa-utils,
  skipped for Dependabot and fork PRs. This differs from codec (separate step, no gate wait); I
  recommend it because the codec shape lets the job go green while the gate is red. Your call.
- Spotless/license checks (`mvn spotless:check license:check`) run in the `ci` profile, not as a
  second job. nessy, occlude, migratory and who run them as a separate `check`/`checks` job today; the
  script won't touch those jobs, it will flag them.

### Reusable workflows or copies?

**Recommendation: a public `jwcarman/.github` repo holding reusable workflows for the four that are
identical by nature (`maven`, `maven-publish`, `codeql`, `scorecard`); copy the repo-specific ones
(`docs`, `api-docs`, `fuzz`, `native`).**

Why reuse for those four:
- They are the security-sensitive ones (OIDC to Sonar, signing key, main-guard, tag handling). Today
  they have drifted: 11 of 12 publish workflows lack the main-guard. One fix in one place beats 13 PRs.
- Callers shrink to ~10 lines and pin the central workflow by SHA, so Dependabot opens a bump PR per
  repo when it changes, and a bad central change reaches repos only when merged there.
- `jwcarman/.github` also is the right home for community-health defaults (CODE_OF_CONDUCT,
  CONTRIBUTING, SECURITY, SUPPORT): continuum, methodical and specular have none of these today.

Costs to be honest about:
- **Secrets**: callers pass `secrets: inherit`; the publish secrets stay per repo, set by `oss-secrets`.
  Unchanged.
- **Required check name changes** from `build` to `build / build` (caller job / called job). The
  ruleset must require the new name. The script sets both in the same step.
- Reusable workflows can't vary much: JDK, an extra `check` job and the Spring Boot matrix would have
  to become inputs. migratory's `spring-boot-latest` job and bolt's JDK 21 become inputs or stay
  local.
- A broken central workflow breaks every repo that pulled it. SHA pinning plus Dependabot makes that a
  per-repo opt-in rather than instant, so I'd accept it.
- Fuzz/docs/native do vary by repo, and parameterizing them costs more than copying.

Copy-only is simpler to roll out first, but I'd expect it to drift again within months, as it did.
If you'd rather not create a repo, the fallback is copies from a template under `dotfiles` and the
script re-syncs them.

## 4a. BOM modules (confirmed by James: who's pattern)

Every `*-bom` module follows who's pattern:
- The BOM **has a `<parent>`** (the repo's root pom). No parentless BOMs.
- `org.codehaus.mojo:flatten-maven-plugin` is **bound only in the BOM module**, with
  `<flattenMode>bom</flattenMode>`: execution `flatten` at `process-resources` (goal `flatten`) and
  execution `flatten-clean` at `clean` (goal `clean`). No plugin config in the root build.
- The plugin **version lives in the root `pluginManagement`**, from a property, with a comment that it
  is for the `*-bom` module only. Property name: `flatten-maven-plugin.version` (who, nessy, occlude,
  migratory). `maven-publish.yml` then needs no `-DprocessAllModules=true`.
- The BOM's module order in the root `<modules>` stays first among the modules that read its flattened
  pom (who and migratory carry a comment saying so).

```xml
<!-- root pom.xml, pluginManagement: for the *-bom module only -->
<plugin>
    <groupId>org.codehaus.mojo</groupId>
    <artifactId>flatten-maven-plugin</artifactId>
    <version>${flatten-maven-plugin.version}</version>
</plugin>

<!-- <name>-bom/pom.xml -->
<plugin>
    <groupId>org.codehaus.mojo</groupId>
    <artifactId>flatten-maven-plugin</artifactId>
    <configuration><flattenMode>bom</flattenMode></configuration>
    <executions>
        <execution><id>flatten</id><phase>process-resources</phase><goals><goal>flatten</goal></goals></execution>
        <execution><id>flatten-clean</id><phase>clean</phase><goals><goal>clean</goal></goals></execution>
    </executions>
</plugin>
```

| Repo | BOM today | Drift |
|---|---|---|
| who, nessy, occlude, migratory | pattern as above | none |
| substrate | pattern, but property named `flatten.plugin.version` | rename to `flatten-maven-plugin.version` |
| bulla | being switched to the pattern now (by James) | none once merged |
| **codec** | older **parentless** BOM (its comment says so), duplicated metadata and plugin versions; publish workflow needs `-DprocessAllModules=true` | **drift**: add parent + flatten, drop `processAllModules` from `maven-publish.yml` |
| **methodical** | `methodical-bom` has a parent but **no flatten** | **drift**: add flatten in the BOM (to check: what the published BOM currently contains) |
| **continuum** | `continuum-bom` has **no parent and no flatten**, with its own plugin versions | **drift**: parent + flatten |
| specular, odyssey, jpa-utils, bolt-spring-boot | no BOM module | n/a |

No repo is changed for this yet; the pom changes need James's approval, then go in as PRs
(not part of `oss-sync` today).

## 5. Repo settings

| Setting | Standard | Today |
|---|---|---|
| Private vulnerability reporting | on | off in migratory, oss-parent |
| Secret scanning + push protection | on | off in bulla |
| Dependabot security updates | on | off in bulla, jpa-utils, oss-parent |
| Delete branch on merge | **on** | off in **all 14** |
| Merge commits | **off** (squash + rebase) | on everywhere; codec's ruleset already rejects them |
| Squash / rebase | on | on everywhere |
| Squash commit title/message | PR title / commit messages (current) | same everywhere |
| Auto-merge allowed | off (current) | off everywhere |
| Wiki | **off** (docs live in `docs/`) | on in 11, off in bulla, jpa-utils, nessy |
| Projects | off | on in 13, off in jpa-utils |
| Ruleset `Protect main` | on, copy of codec's | codec only |
| Ruleset `Release tags are immutable` | on, copy of codec's | codec only |

`Protect main` (codec's): no deletion, no force-push, linear history, PR required (0 approvals since
you work alone, stale reviews dismissed, threads resolved, squash/rebase only), required status check
`build`, no bypass actors. `Release tags are immutable`: pattern `refs/tags/[0-9]*.[0-9]*.[0-9]*`,
no deletion, no update, no force-push.

jpa-utils's `Copilot review for default branch` ruleset is kept as a repo exception.

**Repo exception: bulla.** James decided feature work on bulla goes straight to `main`, so bulla's
`Protect main` ruleset (id 29398155) has a bypass actor: `RepositoryRole` admin (actor_id 5),
`bypass_mode: always`. The standard keeps `bypass_actors: []`; the admin bypass is **not** part of the
standard for other repos unless James decides otherwise (open question). `oss-sync` only creates a
ruleset when none with that name exists and never updates one, so it does not strip this bypass.
Any future change that updates existing rulesets must preserve bypass actors.

Risk to name: with `Protect main` and 0 required approvals, Dependabot PRs need the `build` check to
pass, and Dependabot PRs skip Sonar by design, so they pass on `verify` alone. Fine, but this is the
only thing that changes how you merge dependency bumps. Direct pushes to `main` stop working in the 11
repos that have no ruleset today.

## 6. Per-repo drift table

`=` means same as the standard/codec. Settings columns are only listed where they differ.

| Repo | dependabot.yml | Labels missing | Workflows (vs. what the repo should have) | maven.yml | publish | Settings drift | Other |
|---|---|---|---|---|---|---|---|
| **codec** | reference | none (has stray `java`) | maven, publish, docs, api-docs, fuzz. Add codeql, scorecard | reference | reference (guard + env) | delete-branch off; merge commits on; wiki/projects on | has both rulesets |
| **bulla** | = codec incl. Jazzer ignore | none (stray `accessibility`) | **only maven.yml.** Missing publish, docs, api-docs, codeql, scorecard | = codec (0 diff) | **missing** | secret scanning, push protection, Dependabot security updates **off**; wiki off | no rulesets |
| **nessy** | = + extra groups, `apache-maven>=3.10.0` ignore | automated, github-actions | maven, publish, docs. Missing api-docs | separate `check` job, `./mvnw` | env ok, **no main-guard** | wiki off; standard drift | docs.yml on `checkout@v5` |
| **migratory** | labels **[dependencies] only**, groups `codeql`; ignores `springframework.boot:*`, `otel-instrumentation:*` (unbounded) | all three | all 8 incl. codeql, scorecard, fuzz, native | `checks` + `build` + `spring-boot-latest` jobs | env ok, **no guard** | **PVR off**; standard drift | SHA-pinned |
| **who** | labels `[dependencies]` + npm `[dependencies, javascript]`; ignore `otel-instrumentation:*`; groups `codeql` | automated, github-actions | all 8 | `checks` + `build` jobs, `-Plicense` | env ok, no guard, 126-line diff | standard drift | SHA-pinned; stray `javascript` label is legitimate (npm) |
| **substrate** | = (no ignore) | all three | maven, publish, docs, api-docs | combined `verify sonar:sonar`, `@v6`/`@v5` | env ok, no guard | standard drift | spring-boot parent |
| **continuum** | **invalid: empty `package-ecosystem`** | automated, github-actions | maven, publish, docs. Missing api-docs | combined, `@v6`/`@v5` | env ok, no guard | standard drift | docs.yml on v4/v5 actions; **no SECURITY/CoC/CONTRIBUTING**; Sonar ignore rules |
| **specular** | **no `reviewers`**; groups `publishing`, `actions` (action group is not in the standard) | automated, github-actions | maven, publish, docs. Missing api-docs | combined, `@v7`/`@v6` | **no env, no guard (tag interpolated)** | standard drift | no SECURITY/CoC/CONTRIBUTING; no mvnw |
| **odyssey** | = (no ignore) | all three | maven, publish. Missing docs/api-docs | combined, `setup-java@v5` | **no env, no guard** | standard drift | has `ralph-loop.sh`, `progress.txt` in root (not in scope) |
| **occlude** | groups `jackson`, no spring | all three | maven, publish, docs | separate `check` job | env ok, no guard | standard drift | |
| **methodical** | = (no ignore) | all three | maven, publish. Missing docs | combined, `@v6`/`@v5` | **no env, no guard** | standard drift | spring-boot parent; no SECURITY/CoC/CONTRIBUTING; no mvnw |
| **jpa-utils** | `apache-maven>=3.10.0` ignore | all three | maven, publish, docs, api-docs | combined **with `qualitygate.wait=true`** (best of the set) | env ok, no guard | Dependabot security updates off; wiki/projects off | has Copilot ruleset |
| **bolt-spring-boot** | = + `slack` group | all three | maven, publish. Missing docs | **JDK 21**, `@v6`/`@v5` | **no env, no guard** | standard drift | no mvnw |
| **oss-parent** | **none** | all three | **none** | n/a | n/a | **PVR off**, Dependabot security updates off | no SECURITY.md; unused as a parent by all 13 |

"standard drift" = delete-branch-on-merge off, merge commits allowed, wiki/projects on, no rulesets.

## 7. Things the sync script must not paper over (needs your decision, not automation)

- continuum and nessy `sonar.issue.ignore.multicriteria` in their poms: suppression by another name.
- migratory/who ignores of `springframework.boot:*` and `io.opentelemetry.instrumentation:*`: either
  add a reason comment and a version bound or drop them.
- bulla has no publish/docs workflow; whether it's pre-release or just unfinished decides whether
  `maven-publish.yml` goes in the rollout PR.
- oss-parent adoption (making libraries inherit it) is a separate project.

## 8. Open questions for you

1. Reusable workflows from `jwcarman/.github` for maven/publish/codeql/scorecard (recommended), or
   copies only?
2. SHA-pin all actions (recommended; changes codec), or keep version tags?
3. Sonar step: adopt jpa-utils's `qualitygate.wait=true` single invocation (recommended)?
4. Keep `reviewers: [jwcarman]` in `dependabot.yml`? I believe GitHub is deprecating it in favor of
   CODEOWNERS but haven't checked; codec uses it.
5. Wiki off, projects off, merge commits off, delete-branch-on-merge on: agree? (Merge commits off
   and linear history make the ruleset consistent with the setting.)
6. Roll `Protect main` + immutable-tag rulesets to all 13? It stops direct pushes to `main`
   everywhere.
7. bolt-spring-boot on JDK 21: intentional (consumers on 21) or lag?
8. Should CodeQL and Scorecard go to all repos? They exist only in who and migratory today.
9. Coverage thresholds: every pom has a JaCoCo `check`, but I did not compare the limits. Want them
   standardized, or left per repo?

## 9. What `oss-sync` will do (Phase 2, only after approval)

CLI mirrors `oss-secrets`: `oss-sync [--dry-run] (--all | <owner/repo>...)`, plus `--prune-labels`.
- **Direct API changes** (idempotent, no PR): create/update the 12 labels; repo settings and security
  settings from section 5; the two rulesets.
- **One PR per repo** from a branch `chore/oss-standard` (never to `main` directly): `dependabot.yml`
  rendered from the template with the repo's ignores/groups merged in, the workflow set from section 4,
  and the community-health files where missing. No secrets touched.
- **Ordering**: labels first (clears Dependabot's errors immediately), then settings, then the PRs, then
  the ruleset last so the required check name matches the merged workflow.
- `--dry-run` prints every label, setting, ruleset and file diff it would apply and opens nothing.
