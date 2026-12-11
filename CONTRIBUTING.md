# Contributing

This project follows the **AI-Native SDLC** framework. Before contributing read
[docs/sdlc/framework.md](docs/sdlc/framework.md) and the manual for your role in
[docs/sdlc/roles/](docs/sdlc/roles/).

**New to GitHub or to this way of working?** [GitHub basics](docs/sdlc/github-basics.md) explains every
word and click; the [guided tour](docs/sdlc/tutorial.md) lets you practise one complete change.

## In short

1. Work starts from an issue created with an issue form. Implementation starts only after
   **G1** (`gate:requirements-approved`) — and **G2** if the issue needs a design:
   `gate:design-approved` for `needs:design`, `gate:ux-approved` for `needs:ux`.
2. Branch: `<type>/<issue>-<slug>`, e.g. `feat/42-account-lockout`.
3. Commit messages and the PR title follow [Conventional Commits](https://www.conventionalcommits.org).
4. Use only the task contract: `.sdlc/bin/sdlc setup | lint | test | build`.
5. Open a PR with the template, starting with `Refs #<issue>`. Required to merge:
   *SDLC Gate* (CI) ✔, *sdlc/gates* ✔, code-owner approval, all conversations resolved.
6. After merge the change goes to staging; QA verifies it and applies **G5** (`gate:qa-approved`).

## Local setup

```bash
.sdlc/bin/sdlc hooks   # git hooks: branch guard, secrets, structure, Conventional Commits, tests before push
.sdlc/bin/sdlc setup
.sdlc/bin/sdlc test
```

Or simply open a **GitHub Codespace** — everything is preinstalled.

## Changing the framework itself

Files under `.sdlc/`, `.github/` and `.githooks/` are the framework. Change them on a branch
`framework/<topic>`, run `.sdlc/bin/sdlc selftest`, and open a pull request — their code owners approve it.
