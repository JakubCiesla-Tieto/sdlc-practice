# Configuration reference

## `.sdlc/config.yml`

The only file that differs between projects. Deliberately simple: **two levels, scalar values**
(read with `awk`, so no YAML tooling is needed locally or in CI). Read/write it with
`sdlc config get <section> <key>` / `sdlc config set <section> <key> <value>`; `sdlc doctor` shows the
result in one view.

| Key | Default | Set by | Meaning |
|---|---|---|---|
| `framework.version` | `1.1.0` | template | framework version, used for upgrades |
| `project.name` / `description` | — | init | shown in README, Project title |
| `project.initialized` | `false` | init | `true` after initialization; never edit by hand |
| `project.github_project` | — | init | number of the linked GitHub Project (for phase sync) |
| `stack.language` | `generic` | init | `node` `python` `java` `go` `dotnet` `rust` `cpp` `swift` `generic` — see [Stacks](#stacks) |
| `stack.version` | — | init | toolchain version for CI, Codespaces and the Copilot agent (not used by `cpp`) |
| `stack.build_tool` | auto | init / Architect | `npm` `pnpm` `yarn` · `maven` `gradle` |
| `stack.runner` | `ubuntu-latest` | Architect / Release Manager | GitHub Actions runner of the lint, test, build and deploy jobs — one label, e.g. `macos-latest` for Xcode builds |
| `commands.setup` `lint` `test` `build` `deploy` | stack default | Architect / Release Manager | the task contract — see [ci-cd.md](ci-cd.md#the-task-contract) |
| `commands.artifact_path` | `dist` | Architect | build output handed from build to deploy |
| `roles.*` | — | init | GitHub handles per role (`@user`, `@org/team`, space-separated) |
| `roles.ux_designer` | — | init | optional; when empty, the Product Owner approves UX designs and owns `docs/design/` |
| `design.tool` | — | init / UX Designer | `figma` `penpot` `sketch` `other`; empty = no design tool — see [design-tools.md](design-tools.md) |
| `design.url` | — | init / UX Designer | link to the project's design file or workspace (README, *New issue* dialog) |
| `governance.required_approvals` | `1` | Architect | approvals required by ruleset `sdlc-main`; `0` = solo project (set by the initializer when one person holds every role; also drops code-owner and last-push approval) |
| `governance.admin_bypass` | `false` | Project Admin | admins may bypass the main ruleset (solo/sandbox only) |
| `governance.require_tests` | `true` | QA | fail CI when code exists but no test command resolves |
| `governance.copilot_code_review` | `true` | Architect | automatic Copilot review on every PR |
| `environments.staging_url` / `production_url` | — | Release Manager | written to `STAGING_URL` / `PRODUCTION_URL` variables by `admin-setup.sh environments` |
| `security.ghas` | `false` | init (detected) | run dependency review (and expect CodeQL) |

Changes to `governance.*`, `roles.*` or `environments.*` take effect on GitHub after
`.sdlc/scripts/admin-setup.sh rulesets|environments` (or `all`) is run by an admin. Changing roles?
Also regenerate CODEOWNERS: `sdlc init --force …` with the new handles, or edit `.github/CODEOWNERS`
consistently in the same PR.

A key that is missing from an older `config.yml` behaves like an empty one, and `sdlc config set` adds it —
so the file never has to be rewritten for a framework upgrade.

## Stacks

`stack.language` selects the toolchain that CI installs and the default commands of the task contract
(full table in [ci-cd.md](ci-cd.md#the-task-contract)). The first code of a project comes from the fixed recipe
of the `/scaffold-stack` skill.

| Stack | Technology | Detected by | Dependency updates (Dependabot) |
|---|---|---|---|
| `node` | JavaScript / TypeScript | `package.json` | `npm` |
| `python` | Python | `pyproject.toml` / `requirements*.txt` | `pip` |
| `java` | Java | `pom.xml` / `build.gradle*` | `maven` / `gradle` |
| `go` | Go | `go.mod` | `gomod` |
| `dotnet` | C# / .NET | `*.sln`, `*.csproj` | `nuget` |
| `rust` | Rust | `Cargo.toml` | `cargo` |
| `cpp` | C and C++ with CMake | `CMakeLists.txt` | `vcpkg` when a `vcpkg.json` manifest exists |
| `swift` | Swift Package Manager | `Package.swift` | `swift` |
| `generic` | anything else | — | — (set `commands.*` yourself) |

**C / C++ (`cpp`).** One CMake build tree in `build/` (Release). `setup` configures it, `test` builds and runs
CTest, `build` installs into `dist/`, `lint` runs `clang-format` when a `.clang-format` file exists.
The compilers, CMake, Ninja and vcpkg of the GitHub runner are used — `stack.version` has no effect; set the
language standard in `CMakeLists.txt`. With a `vcpkg.json` manifest the vcpkg toolchain file is passed to CMake
automatically (`VCPKG_ROOT`, on GitHub runners `VCPKG_INSTALLATION_ROOT`). Other build systems (Make, Meson,
Bazel, Conan) work through `commands.*`:

```yaml
commands:
  setup: "conan install . --output-folder=build --build=missing"
  test: "make test"
```

**Swift (`swift`).** Swift Package Manager with the sources under `src/` and the tests under `tests/`
(`path:` in `Package.swift`). `lint` runs SwiftLint when `.swiftlint.yml` exists, otherwise `swift format lint`
when `.swift-format` exists. On Linux runners the Swift of the runner image is used; a `stack.version` is
installed with swiftly, the installer of swift.org. On macOS runners Swift comes with Xcode.

An app for Apple platforms is built with Xcode on a macOS runner — set the runner and the commands:

```yaml
stack:
  language: swift
  runner: macos-latest
commands:
  setup: "sudo xcode-select -s /Applications/Xcode_26.4.1.app"      # optional: pin an Xcode version of the runner
  lint: "swiftlint lint --strict"
  test: "xcodebuild test -project Shop.xcodeproj -scheme Shop -destination 'platform=iOS Simulator,name=iPhone 17'"
  build: "xcodebuild archive -project Shop.xcodeproj -scheme Shop -archivePath dist/Shop.xcarchive"
```

Good to know for Swift: macOS runners cost more Actions minutes than Linux runners in private repositories;
the Copilot cloud agent works on Linux, so it can edit an Xcode project but not build it — CI does; and CodeQL
supports Swift only up to the version GitHub documents (check before moving to a brand-new Swift release).

## Canonical structure

Defined in `.sdlc/structure.yml`, checked by `sdlc check-structure` (CI job *Structure*, pre-commit hook,
Copilot agent hooks).

```
.
├── .devcontainer/devcontainer.json   Codespaces (generated per stack)
├── .github/
│   ├── CODEOWNERS                    generated from roles
│   ├── copilot-instructions.md       binding rules for every Copilot surface
│   ├── instructions/                 path-specific Copilot instructions (src, tests, docs, workflows)
│   ├── skills/                       agent skills: the reusable tasks per role (/implement-story, /design-spec …)
│   ├── prompts/                      prompt files that point to the skills (for editors without skill support)
│   ├── agents/                       custom Copilot agents per role
│   ├── hooks/                        Copilot agent hooks (guardrails)
│   ├── ISSUE_TEMPLATE/               epic, story, bug, task, ADR, incident, design-request forms
│   ├── PULL_REQUEST_TEMPLATE.md
│   ├── actions/sdlc-setup/           toolchain setup (composite action)
│   ├── workflows/                    ci, cd, release, governance, init, bootstrap, guided tour, copilot setup
│   ├── dependabot.yml                generated per stack
│   └── release.yml                   release-notes categories
├── .githooks/                        pre-commit, commit-msg, pre-push
├── .sdlc/
│   ├── bin/sdlc                      task runner (the contract)
│   ├── config.yml                    project configuration
│   ├── structure.yml                 this structure
│   ├── labels.txt                    label catalogue
│   ├── scripts/                      init, wizard, tour, admin-setup, governance, check-structure, render-stack
│   ├── templates/                    sources of every generated file
│   └── tests/                        self-tests of the framework (`sdlc selftest`)
├── docs/
│   ├── requirements/  design/  architecture/  adr/  testing/  operations/
│   └── sdlc/                         these manuals
├── src/                              production code
├── tests/                            automated tests
├── AGENTS.md  README.md  CHANGELOG.md  CONTRIBUTING.md  SECURITY.md
├── .mcp.json                         tools AI agents may connect to (generated for Figma; optional)
└── <build manifests at the root>     package.json, pom.xml, go.mod, *.sln, pyproject.toml, Cargo.toml,
                                      CMakeLists.txt, Package.swift …
```

Rules:
- Production code **only** in `src/`, tests **only** in `tests/` (Go: unit tests next to the code, as the language requires).
- Build manifests at the root; only the root entries listed under `allowed_root` are permitted.
- Need a new root entry (e.g. a new tool's config file)? Add it to `allowed_root` in a PR — the Architect approves.

## Generated files

| File | Template / generator | Regenerate |
|---|---|---|
| `README.md` | `.sdlc/templates/README.md.tpl` | `sdlc init --force …` |
| `.github/CODEOWNERS` | `.sdlc/templates/CODEOWNERS.tpl` | `sdlc init --force …` |
| `.github/ISSUE_TEMPLATE/config.yml` | `.sdlc/templates/issue-config.yml.tpl` | `sdlc init --force …` |
| `.github/dependabot.yml`, `.devcontainer/devcontainer.json` | `.sdlc/scripts/render-stack.sh` | `.sdlc/scripts/render-stack.sh` (values from `config.yml`; or `<lang> [version] [build_tool]`) |
| `.mcp.json` (only with `design.tool: figma`) | `.sdlc/scripts/render-stack.sh` | the same; an existing file keeps its other servers |

`sdlc init --force` re-runs initialization with the given values (and re-applies GitHub settings when you are admin) —
use `--skip-admin` to regenerate files only.

## Secrets and variables

| Name | Kind | Used by | Required |
|---|---|---|---|
| `SDLC_ADMIN_TOKEN` | repository/org secret | init, governance (team checks, Project sync), release (team checks) | for initialization; optional afterwards |
| `STAGING_URL`, `PRODUCTION_URL` | variables | deployment links | optional |
| deployment credentials | **environment** secrets | `sdlc deploy` (exported as env vars) | per target |

## Self-tests of the framework

`.sdlc/bin/sdlc selftest` runs the tests in `.sdlc/tests/` — configuration, stacks, initializer, wizard,
governance engine, guided tour and hooks — against a fake GitHub, without network access. Run it after changing
anything under `.sdlc/`, `.githooks/` or `.github/hooks/`. CI runs it in the template repository.
