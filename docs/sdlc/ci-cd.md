# CI/CD — universal pipeline reference

The pipeline is identical in every project. It never contains technology-specific steps:
it calls the **task contract** (`sdlc setup | lint | test | build | deploy`), and the project's
`.sdlc/config.yml` decides what those commands do.

> **In plain words:** every proposed change (pull request) is checked automatically — is the folder
> structure intact, is the code clean, do the tests pass, does it build? Only when all of that is green
> *and* the approvals are there can it be merged. A merged change is installed on the test environment
> (*staging*) by itself; going to *production* is a deliberate release that a Release Manager approves.

```mermaid
flowchart LR
  subgraph PR[Every pull request]
    S[Structure] --> L[Lint] & T[Test]
    S --> DR[Dependency review]
    L & T --> B[Build]
    B & DR --> G{{SDLC Gate}}
    GOV{{sdlc/gates<br/>governance}}
  end
  subgraph Main[Merge to main]
    CB[Build] --> STG[Deploy staging]
  end
  subgraph Rel[Release · manual]
    PF[Preflight G5] --> RB[Test & build] --> DRAFT[Draft release] --> PROD[Deploy production<br/>G6 approval] --> PUB[Publish release]
  end
  PR -->|squash merge| Main --> Rel
```

## Workflows

| File | Name in UI | Trigger | Jobs / purpose |
|---|---|---|---|
| `ci.yml` | **CI** | `pull_request`, push to `main`, manual | `Structure` → `Lint` ∥ `Test` → `Build`; `Dependency review` (PRs); **`SDLC Gate`** aggregates everything — the single required check |
| `sdlc-governance.yml` | SDLC governance | issue opened/edited/labeled/unlabeled; PR opened/edited/synchronize/ready/draft/closed | gate-label guard, **`sdlc/gates`** commit status, phase labels, Project sync, `ai:copilot` label |
| `cd.yml` | **CD** | push to `main` (code changes), manual | `Build` → `Deploy → staging` |
| `release.yml` | **Release** | manual — Release Manager | `Preflight` → `Test & build` → `Draft release` → `Deploy → production` (G6) → `Publish release` |
| `_deploy.yml` | (reusable) | `workflow_call` | runs `sdlc deploy <env>` inside a GitHub Environment |
| `copilot-setup-steps.yml` | Copilot Setup Steps | used by the Copilot cloud agent | installs the same toolchain as CI |
| `sdlc-bootstrap.yml` | SDLC · Bootstrap | first commit of a new repo | labels + 🚀 initialization issue |
| `sdlc-init.yml` | SDLC · Initialize project | manual — Project Admin | deterministic initialization |
| `sdlc-tour.yml` | SDLC · Guided tour | manual — anyone with write access | creates / closes the practice items of the [guided tour](tutorial.md) |

Shared building block: **`.github/actions/sdlc-setup`** — reads `.sdlc/config.yml`, installs the
toolchain (`actions/setup-node|python|java|go|dotnet`, `rustup`; C/C++ and Swift use the compilers of the
runner image, a pinned Swift version is installed with swiftly), puts `sdlc` on `PATH` and runs `sdlc setup`.

**Runner.** The jobs that compile and test (`Lint`, `Test`, `Build`, `Deploy`) run on the runner named in
`stack.runner` — `ubuntu-latest` by default, `macos-latest` for Xcode builds. The framework's own jobs
(structure, governance, gate) always run on Linux. The scripts are written for Linux and macOS runners;
Windows runners are not supported.

In the template repository, CI additionally runs the framework's self-tests (job *Framework self-test*,
`sdlc selftest`); in projects that job is skipped.

## Tests on every pull request

`Test` runs `sdlc test` on every PR and every push to `main`. Reports found in `test-results/`,
`coverage/`, `**/surefire-reports/` or `**/TestResults/` are uploaded as the `test-reports` artifact.

Guard against "green because nothing ran": with `governance.require_tests: true` (default), the job
**fails** when `src/` contains code but no test command resolves for the stack.

## Required checks (rulesets)

| Check | Type | Produced by |
|---|---|---|
| `SDLC Gate` | check run | `ci.yml` → job `gate` |
| `sdlc/gates` | commit status | `sdlc-governance.yml` (re-evaluated when the PR or a linked issue changes) |

Because the names never change, the same ruleset works for every technology.

## The task contract

| Command | CI job | Default when `commands.<task>` is empty |
|---|---|---|
| `sdlc setup` | every job (via `sdlc-setup`) | node: `npm ci`/`pnpm install --frozen-lockfile`/`yarn install --frozen-lockfile` · python: `pip install -e '.[dev]'` or requirements · go: `go mod download` · dotnet: `dotnet restore` · rust: `cargo fetch` · cpp: `cmake -S . -B build -DCMAKE_BUILD_TYPE=Release` (+ vcpkg toolchain with a `vcpkg.json`) · swift: `swift package resolve` |
| `sdlc lint` | Lint | node: `npm run lint` (if defined) · python: `ruff check .` (if installed) · java/gradle: `gradle check -x test` · go: `go vet ./...` · dotnet: `dotnet format --verify-no-changes` · rust: `cargo fmt --check && cargo clippy` · cpp: `clang-format --dry-run --Werror` over `src/` and `tests/` (with a `.clang-format`) · swift: `swiftlint lint --strict` (with a `.swiftlint.yml`) or `swift format lint --strict` (with a `.swift-format`) |
| `sdlc test` | Test | node: `npm run test` (if defined) · python: `pytest` · java: `mvn test` / `gradle test` · go: `go test ./...` · dotnet: `dotnet test` · rust: `cargo test` · cpp: `cmake --build build` + `ctest --test-dir build` · swift: `swift test` |
| `sdlc build` | Build, CD, Release | node: `npm run build` · python: `python -m build` · java: `mvn package` / `gradle assemble` (+ copy jars to `dist/`) · go: `go build -o dist/` · dotnet: `dotnet build -c Release` · rust: `cargo build --release` · cpp: `cmake --build build` + `cmake --install build --prefix dist` · swift: `swift build -c release` (+ copy executables to `dist/`) |
| `sdlc deploy <env>` | Deploy | **no default** — deployment is always explicit |

Override any of them in `.sdlc/config.yml`:

```yaml
commands:
  test: "npm run test -- --coverage"
  build: "docker build -t app:$GITHUB_SHA . && mkdir -p dist && docker save app:$GITHUB_SHA -o dist/app.tar"
  deploy: "./src/deploy/deploy.sh"   # keep deploy scripts inside src/ or call a CLI directly
```

See exactly what runs: `.sdlc/bin/sdlc doctor`. A default applies only when the stack's manifest exists
(`package.json`, `CMakeLists.txt`, `Package.swift` …) and, for lint, when the tool and its configuration file
are present — otherwise the task has nothing to run and says so. Notes per stack, including Xcode projects:
[configuration.md → Stacks](configuration.md#stacks).

## Deployment

1. Implement deployment as **one command** in `commands.deploy`. It receives:
   - `SDLC_ENVIRONMENT` — `staging` or `production`
   - `SDLC_ARTIFACT_DIR` — the build output (`commands.artifact_path`, default `dist/`) of the same commit
   - **every repository/organization/environment secret and variable as an environment variable of the same name**
     (e.g. environment secret `AZURE_CLIENT_ID` → `$AZURE_CLIENT_ID`).
2. Store credentials as **environment secrets** (*Settings → Environments → production → Add secret*), so
   staging jobs can never read production credentials. Prefer **OpenID Connect** (`id-token: write` is
   granted) — e.g. `azure/login`, `aws-actions/configure-aws-credentials` or `google-github-actions/auth`
   federated credentials — over long-lived keys.
3. Set the variables `STAGING_URL` / `PRODUCTION_URL` (repository or environment variables) to show
   links on deployments.
4. Until `commands.deploy` is set, the deploy jobs succeed with a warning — the flow (and G6) can be
   exercised before the infrastructure exists.

Example deploy commands (all run from the repository root):

| Target | `commands.deploy` |
|---|---|
| GitHub Pages / static | use `actions/deploy-pages` in a framework PR, or `gh` CLI to push to a `gh-pages` branch |
| Container to GHCR | `echo "$GITHUB_TOKEN" \| docker login ghcr.io -u "$GITHUB_ACTOR" --password-stdin && docker push ghcr.io/<owner>/<app>:$GITHUB_SHA` |
| Kubernetes | `kubectl apply -k src/deploy/overlays/$SDLC_ENVIRONMENT` |
| Azure Web App | `az webapp deploy --name app-$SDLC_ENVIRONMENT --src-path $SDLC_ARTIFACT_DIR/app.zip` |

## Releases

1. Release Manager: *Actions → Release → Run workflow* — `version` (SemVer, e.g. `1.4.0`) and `milestone`.
2. **Preflight** — runs from `main` only; the actor must be a Release Manager; tag must be new;
   every story/bug in the milestone closed **and** QA-verified (G5).
3. **Test & build** the exact commit; **draft release** `v1.4.0` with generated notes (`.github/release.yml`) and the artifact.
4. **Deploy → production** waits for an environment reviewer (**G6**): the run pauses, a Release Manager opens
   it and clicks *Review deployments* → `production` → *Approve and deploy*. The person who started the run
   cannot approve it (unless there is only one Release Manager).
5. **Publish** — the draft becomes the latest release; the tag `v1.4.0` is created and immutable.

Rejected or failed deployment → the release stays a draft; delete it and fix forward.

## Security in the pipeline

- Default `GITHUB_TOKEN` is read-only; each job requests only the permissions it needs.
- Untrusted event data (titles, labels, bodies) is passed through `env:`, never interpolated in scripts.
- Dependency review on PRs (fails on *high* severity), CodeQL default setup, secret scanning push protection
  (when GitHub Advanced Security / Code Security is enabled).
- Dependabot keeps actions, packages and the devcontainer up to date (`chore(deps)` PRs, Security owns the config).
  C/C++ dependencies are covered through a vcpkg manifest; CMake `FetchContent` and Conan dependencies are not —
  review them by hand.
- Workflow files are owned by the Release Manager **and** the Security Champion (CODEOWNERS).

## Git hooks (local)

`sdlc hooks` sets `core.hooksPath=.githooks` (done automatically in Codespaces):

| Hook | Checks |
|---|---|
| `pre-commit` | no commits on `main` (create a branch first); canonical structure; obvious secrets; files > 5 MB |
| `commit-msg` | Conventional Commits |
| `pre-push` | `sdlc lint` + `sdlc test` (skip once with `SDLC_SKIP_PREPUSH=1`) |

Hooks give fast feedback; CI enforces the same rules on GitHub.
