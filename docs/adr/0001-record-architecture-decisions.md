# 0001. Record architecture decisions

- **Status:** Accepted
- **Date:** project start
- **Deciders:** Architect
- **Work items:** —

## Context
Decisions about structure, technology and quality attributes must be traceable, reviewable and
understandable for humans and AI agents alike.

## Decision
We record every significant decision as an ADR in `docs/adr/`, numbered sequentially, from
`0000-template.md`. An ADR is proposed in a pull request (`docs(adr): …`), approved by the Architect
(CODEOWNERS), and the related work item receives `gate:design-approved` (G2). Copilot drafts ADRs with
`/create-adr`; humans decide.

## Consequences
- Every `needs:design` work item has an accepted ADR before implementation starts.
- AI agents read ADRs as binding context for implementation.
