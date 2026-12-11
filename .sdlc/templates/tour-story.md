> 🎓 **Practice item of the guided tour.** It is harmless: the only change is one small text file.
> Follow the steps in the issue **"🎓 Guided tour — one change from idea to production"**.

### Epic

_No response_

### User story

As a new team member
I want a short welcome note in the repository
So that I know where to start and whom to ask

### Acceptance criteria

```gherkin
Scenario: A new team member finds the welcome note
  Given I open the repository on GitHub
  When I open the file {{WELCOME_FILE}}
  Then I see the heading "Welcome to the team"
  And I see whom to ask about what we build

Scenario: The note leads to the way of working
  Given I read {{WELCOME_FILE}}
  When I follow the link to the framework overview
  Then the page docs/sdlc/framework.md opens
```

### Non-functional requirements

_No response_

### Design link

_No response_

### Notes for design & implementation

Create the file `{{WELCOME_FILE}}` with this text. No program code is needed.

```markdown
# Welcome to the team

This page was added during the guided tour of the AI-Native SDLC.

- Questions about **what** we build: ask the Product Owner.
- **How** we work: [the framework overview](sdlc/framework.md).
```

### Classification

- [ ] Requires an architecture decision (ADR)
- [ ] Needs UX / UI design (screens, flows or visuals)
- [x] Touches security, authentication or personal data

*(The last box is ticked only for practice, so that you can watch the security gate G4 at work.)*
