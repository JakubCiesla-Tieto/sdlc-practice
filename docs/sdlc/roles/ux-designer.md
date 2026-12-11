# Manual — UX/UI Designer

**Mission:** make the product usable and consistent — decide how it looks and behaves for its users, and hand
that over so precisely that developers and AI agents can build it without guessing.
**Gate you own:** **G2 · UX — UX design approved** (`gate:ux-approved`), for work items labelled `needs:ux`.
**Code owner of:** `docs/design/`. **Copilot:** `/design-spec`, `/design-review`, agent `ux-designer`.
**New to GitHub?** Read [GitHub basics](../github-basics.md) (10 minutes) and take the [guided tour](../tutorial.md) first.

## In plain words

You keep designing in your own tool — Figma, Penpot, Sketch or another one. GitHub is where the team keeps
track of *which* design belongs to *which* piece of work, and whether it is approved. You do three things there:

1. look at the stories that wait for a design,
2. paste the link to the finished frame into the story,
3. add the label `gate:ux-approved` — your "this is the design, build it".

Until you have done that, the story stays in the phase *Design* and its code cannot be merged.

## Your workspace in GitHub

| What | Where |
|---|---|
| Stories that wait for your design | *Issues* tab, filter `is:open label:needs:ux -label:gate:ux-approved` — or the column **Design** of the project board |
| Design work without a story | issues created with the form 🎨 *UX / UI design request* |
| Your documents | `docs/design/` — start with [`ux-guidelines.md`](../../design/ux-guidelines.md) |
| The team's design file | the *Designs* row of the repository's README (`.sdlc/config.yml → design`) |

Connecting your tool to the project and to Copilot: [design-tools.md](../design-tools.md).

## Workflow

### 1. Join early — while the story is written
Watch the items in *Requirements*. Comment when a story changes what users see or do; ask the Product Owner to
tick **Needs UX / UI design** in the story form — or add the label `needs:ux` yourself
([how to add a label](../github-basics.md#add-or-remove-a-label); anybody may add a `needs:` label).
Good acceptance criteria name what the user sees, so help to write them before the Product Owner approves (G1).

### 2. Design
Design in your tool. Before you call a design finished, go through the hand-off checklist in
[`ux-guidelines.md`](../../design/ux-guidelines.md): all states (empty, loading, error …), final texts,
responsive behaviour, accessibility.

Copilot can prepare the groundwork: choose the agent `ux-designer` in Copilot Chat and ask, for example,
"Draw the user flow of #42 as a diagram and list every state each screen needs."

### 3. Hand over — gate G2 · UX

1. Copy the link to the **exact frame**. In Figma: right-click the frame → *Copy link to selection*, and mark
   the frame *Ready for dev*.
2. Open the story and write a comment that starts with `Design:` followed by the link:
   ```
   Design: https://www.figma.com/design/AbC123/Shop?node-id=32-9
   ```
   (While the story is still being written you can use its *Design link* field instead.)
3. Recommended: let Copilot write the hand-off specification — `/design-spec #42` in VS Code or a Codespace —
   check it and paste it into the comment. Stories for the Copilot cloud agent **need** it: the cloud agent
   cannot open design tools.
4. Add the label **`gate:ux-approved`**.

Within a minute the automation comments "✅ G2 · UX design approved by @you — Design: …" and moves the story
to *Ready* (once the Product Owner and, where needed, the Architect have approved too).

> **The label disappeared?** A comment says why: either the story has no design link yet, or you are not
> listed as UX/UI Designer in `.sdlc/config.yml → roles.ux_designer`.
>
> **The design changes after approval?** Post a new `Design:` comment and tell the developer in the same
> comment. The approval comment keeps the record of what was approved when.
>
> **Do not rewrite the story text** to add the link once the Product Owner has approved it — that revokes
> their approval (G1). A comment, or the *Design link* field alone, is safe.

### 4. Review what was built
- **In the pull request:** when a change touches the user interface, look at it before it is merged. Run
  `/design-review <PR number>` for a list of deviations and accessibility problems, and comment in the pull request.
- **On the test environment:** after the merge, the automation asks you in the story to compare the result with
  the approved design. Report deviations there **before** QA approves (G5). A deviation is fixed by the
  developer with a small follow-up change; a new idea becomes a new story.

### 5. Design requests and the design system
Work that is not tied to one story — exploring a new flow, changing a component — gets its own issue:
*New issue → 🎨 UX / UI design request*. It is finished when you link the result and add `gate:ux-approved`;
the issue then closes by itself.

You own `docs/design/ux-guidelines.md` (principles, accessibility target, tokens, hand-off checklist). Change it
like any file: edit it in the browser and propose the change
([how](../github-basics.md#change-a-file-in-the-browser-and-propose-the-change)). Keep designs in the design
tool and link them — do not export images into the repository.

## Checklist for G2 · UX
- [ ] The comment links the exact frame(s), marked *Ready for dev*
- [ ] Every state is designed: empty, loading, success, error, disabled
- [ ] All texts are final
- [ ] Behaviour on the supported screen sizes is defined
- [ ] Accessibility: keyboard order, names for assistive technology, contrast (WCAG 2.2 level AA)
- [ ] Existing components and tokens are reused; new ones are named
- [ ] Every acceptance criterion of the story can be found in the design

## Don'ts
- Don't approve (`gate:ux-approved`) without a design link — the automation refuses it anyway.
- Don't link a whole file or page when one frame is meant.
- Don't change an approved design silently — comment in the story.
