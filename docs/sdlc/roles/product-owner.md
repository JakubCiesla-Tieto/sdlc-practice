# Manual — Product Owner

**Mission:** maximise value — decide *what* is built and in which order, and make it unambiguous.
**Gate you own:** **G1 — Requirements approved** (`gate:requirements-approved`).
**Repository role:** Triage or Write. **Copilot:** `/refine-requirements`, `/split-epic`, agent `product-owner`.
**New to GitHub?** Read [GitHub basics](../github-basics.md) (10 minutes) and take the [guided tour](../tutorial.md) first.

## In plain words

You write down what users need as *stories* and say when each one is good enough to be built. Your decision
is a label: adding `gate:requirements-approved` to a story is your "yes, build exactly this". Nothing is
implemented before that, and if somebody changes the story afterwards, your approval is withdrawn until you
have looked at it again. After that you mostly watch the board and answer questions.

## Your workspace in GitHub
- **Issues** — epics, stories, bugs (always via the forms: *Issues → New issue*).
- **Project board** — *Projects → <project>*: columns = *SDLC Phase*. Prioritise with the *Priority* field and order within *Ready*.
- **Milestones** — one per release (*Issues → Milestones*).
- **docs/requirements/** — epic documents (you are code owner).

## Workflow

### 1. Capture
*New issue → 🗺️ Epic* for a capability, *📗 User story* for an increment, *🐞 Bug* for defects.
New items get `phase:requirements` automatically ([how to create an issue](../github-basics.md#create-an-issue-a-work-item)).
The boxes at the end of the form call in the specialists:

| Box | Adds the label | Who then has to approve |
|---|---|---|
| *Requires an architecture decision (ADR)* | `needs:design` | Architect — G2 |
| *Needs UX / UI design (screens, flows or visuals)* | `needs:ux` | UX/UI Designer — G2 · UX |
| *Touches security, authentication or personal data* | `needs:security-review` | Security Champion — G4 |

### 2. Refine with Copilot
In Copilot Chat in a Codespace or VS Code ([how to open a Codespace](../github-basics.md#open-a-codespace)):
```
/refine-requirements #42
/split-epic #7
```
On github.com the Copilot icon (top right) opens a chat without these commands — ask there in plain words,
for example "Turn issue #42 into a user story with Gherkin acceptance criteria".

Copilot proposes the story text, Gherkin scenarios and NFRs. **You** edit the issue with what you accept.
Ask the Architect/QA in issue comments when unsure (mention them with `@`).

### 3. Approve — gate G1
When the story meets the Definition of Ready:
- [ ] *As a / I want / So that* is specific
- [ ] 3–7 Gherkin scenarios, incl. at least one negative/edge case, each observable
- [ ] NFRs measurable where relevant
- [ ] Size estimated (Project field *Size*), priority set, milestone set
- [ ] Classification boxes correct (`needs:design`, `needs:ux`, `needs:security-review`)

→ add the label **`gate:requirements-approved`**: open the issue → right sidebar → *Labels* → click it
([step by step](../github-basics.md#add-or-remove-a-label)). The bot comments
`✅ G1 · Requirements approved by @you`, says what happens next, and moves the item to `phase:ready`
(or `phase:design` if it still needs an architecture or UX design).

Optional: add **`ai:ready`** when the story is precise enough for the Copilot cloud agent.

> If someone else later edits the story text, G1 is **revoked automatically** — re-read and re-approve.
> (Ticking a box or filling in the *Design link* field does not revoke it.)
> If you are not listed in `roles.product_owner`, your label is removed.
>
> **No UX/UI Designer on the project?** Then you also approve designs: for a story with `needs:ux`, make sure
> it links the design (*Design link* field or a comment starting with `Design:`) and add `gate:ux-approved`.

### 4. Follow delivery
The board moves by itself: *Ready → In progress → In review → Verification → Done*.
Answer questions in issues/PRs quickly — ambiguity is the main cause of rework, for humans and AI alike.

### 5. Accept & release
QA applies G5 after verifying on staging (you can join the verification). Before a release, check the
milestone with the Release Manager; production approval (G6) is theirs — you may be added as an additional reviewer.

## Tips for AI-ready stories
- One behaviour per scenario; concrete data in examples ("Given a cart with 3 items totalling 120 EUR").
- Name what must **not** change (out of scope).
- Link the design (*Design link* field) and the ADR if any. A story with a user interface is `ai:ready` only
  when its design is also written down in the issue — the Copilot cloud agent cannot open design tools
  (the designer creates that text with `/design-spec`).

## Don'ts
- Don't approve stories without acceptance criteria — they cannot be tested (G5) or implemented by Copilot reliably.
- Don't create blank issues — the forms carry the labels and structure automation relies on.
