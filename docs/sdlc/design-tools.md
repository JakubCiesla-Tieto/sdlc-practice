# Design tools — connecting Figma (or another tool)

**For:** the UX/UI Designer, and the Architect who decides which tools AI agents may use.

The framework is built on GitHub only, but screens are not designed in GitHub. The designs stay in the
designer's tool — **Figma**, or Penpot, Sketch or anything else that gives you a link. The framework connects
the two worlds at four points; each one works without the next, so start with the first two.

| # | Connection | What it gives you | Effort |
|---|---|---|---|
| 1 | The project knows its design tool | the design link appears in the README and in the *New issue* dialog | at set-up, or two commands |
| 2 | Work items link the exact design | everybody builds and tests against the approved frame; gate **G2 · UX** records it | a link per story |
| 3 | Copilot reads the design (MCP server) | Copilot in the editor implements and reviews against the real frame | sign in once per person |
| 4 | The design becomes a written specification | the Copilot cloud agent — which cannot open design tools — implements from text | one command per story |

## 1. Tell the project which tool you use

At set-up: the fields *Design tool* and *Design link* of **SDLC · Initialize project** (or the questions of
`sdlc wizard`). Later, in a terminal on a `framework/…` branch:

```bash
.sdlc/bin/sdlc config set design tool figma        # figma | penpot | sketch | other — "" for none
.sdlc/bin/sdlc config set design url "https://www.figma.com/files/project/123/Shop"
.sdlc/scripts/render-stack.sh                      # regenerates the files that depend on it
```

Open a pull request with the result. `sdlc doctor` shows the current setting.

## 2. Link the design in the work item

A story that needs design carries the label **`needs:ux`** (tick *Needs UX / UI design* in the story form, or
add the label). The designer links the finished design in one of two ways:

- the **Design link** field of the issue (when the design exists while the story is written), or
- a **comment that starts with `Design:`** followed by the link — the usual way once the story is approved.

```
Design: https://www.figma.com/design/AbC123/Shop?node-id=32-9
```

Then the designer adds the label **`gate:ux-approved`**. The automation checks that a design link is there,
records it in its "✅ G2 · UX design approved" comment, and from then on the story's pull requests can be merged.
Without a link the label is removed again, with an explanation.

What counts as a link: any `https://…` address (Figma, Penpot, Sketch, Zeplin, a prototype, a PDF in a shared
drive …) or a file in the repository under `docs/design/` — for teams that keep wireframes as Markdown and
Mermaid diagrams.

**Link the exact frame, not the whole file.** In Figma: right-click the frame → *Copy link to selection*; the
link then ends in `?node-id=…`. Mark the frame *Ready for dev* so that developers see it is final. In Dev Mode
you can also attach the GitHub issue to the frame (*Add a dev resource link*) — then the link works in both
directions.

## 3. Let Copilot read the design — MCP server

An *MCP server* is a connector through which an AI assistant can use another product. With the **Figma MCP
server**, Copilot in VS Code or a Codespace can open the frame a story links to and read its layout, components,
variables and texts — instead of guessing from a screenshot.

**Figma.** When the project's design tool is `figma`, the initializer creates the file `.mcp.json` in the
repository:

```json
{
  "mcpServers": {
    "figma": {
      "type": "http",
      "url": "https://mcp.figma.com/mcp",
      "tools": ["*"]
    }
  }
}
```

Each person signs in once: open Copilot Chat in agent mode, start the `figma` server when VS Code offers it
(or run *MCP: List Servers* from the Command Palette) and complete the Figma sign-in in the browser. The file
contains no password — everybody uses their own Figma account and sees only what that account may see.
The dev container also installs the *Figma for VS Code* extension.

| Good to know | |
|---|---|
| Figma plan | The remote server works on all plans, but reading designs is limited — a handful of calls per month on a View seat, a few hundred per day on a Dev or Full seat. |
| Sign-in | Browser sign-in only. Figma does not accept access tokens for this server. |
| Desktop alternative | With the Figma desktop app (Dev or Full seat) a local server runs at `http://127.0.0.1:3845/mcp`; add it to your personal VS Code settings, not to the repository. |
| Who may change `.mcp.json` | It decides what AI agents can reach, so it is owned by the Architect and the Security Champion (CODEOWNERS), and agents cannot edit it. |

**Other tools.** Add their server to `.mcp.json` in a pull request — but only if the entry needs **no secret**:

| Tool | MCP server | Put it in the repository? |
|---|---|---|
| Penpot | official; the address contains a personal key | **No** — add it to your personal VS Code MCP settings |
| Sketch | official; runs inside the Sketch app on your Mac (`http://localhost:31126/mcp`) | possible, works only for people who have Sketch open |
| Framer, UXPin, Zeplin, Storybook | official servers exist — see each vendor's documentation | only when the entry holds no token |
| anything else | — | connections 1, 2 and 4 work with every tool |

## 4. The Copilot cloud agent — give it the design as text

The Copilot cloud agent (the one you assign an issue to) runs on GitHub's servers and **cannot sign in to
Figma or any other design tool**. It implements from what is written in the issue. So for stories that the
cloud agent should build:

1. In VS Code or a Codespace, with the design tool connected, run **`/design-spec #42`**. Copilot reads the
   linked frame and writes a specification: screens, states, components, exact texts, tokens, accessibility.
2. Check it, correct it, and paste it into the issue as a comment (it starts with `Design: <link>`).
3. Add `gate:ux-approved`, and — when the story is precise enough — `ai:ready`.

The same specification helps human developers and QA. After implementation, **`/design-review <PR>`** compares
the result with the design and lists the deviations.

## Design work without a story

Design that is not tied to one story — a new flow to explore, a design-system change — gets its own work item:
*New issue → 🎨 UX / UI design request*. It is finished when the designer links the result and adds
`gate:ux-approved`.

## Without a designer

Projects without a UX/UI Designer leave the role empty. The Product Owner then approves designs
(`gate:ux-approved`) and owns `docs/design/`. Projects without any user interface simply never use `needs:ux`.

See also: [UX/UI Designer manual](roles/ux-designer.md) · [gate G2 · UX](gates.md#g2--ux--ux-design-approved) ·
[AI agents](ai-agents.md).
