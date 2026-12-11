# UX guidelines

> Owner: UX/UI Designer. Complete it with the first designs; update it when the design system changes.

## Design tool and files

| | |
|---|---|
| Tool | `.sdlc/config.yml → design.tool` |
| Design file / workspace | `.sdlc/config.yml → design.url` |
| Component library / design system | |
| Where finished designs are marked | e.g. Figma: *Ready for dev* |

## Principles

- _Three to five principles that decide trade-offs, e.g. "clarity before density"._

## Accessibility

- Target: **WCAG 2.2 level AA**. _Note legal requirements that apply, e.g. the European Accessibility Act for
  consumer products and services in the EU._
- Every screen can be used with the keyboard alone; the focus is always visible.
- Text contrast at least 4.5 : 1 (large text 3 : 1); information is never carried by colour alone.
- Interactive targets are at least 24 × 24 CSS pixels.

## Design system and tokens

| Topic | Source of truth | In code |
|---|---|---|
| Colours, typography, spacing (tokens) | | |
| Components | | |

Use tokens and existing components before creating new ones. New components are proposed with a
🎨 *UX / UI design request*.

## States every screen defines

Empty · loading · success · error (with a way out) · disabled · no permission · offline (where relevant) ·
long content and translated text.

## Hand-off checklist — before `gate:ux-approved`

- [ ] The work item links the exact frame(s), not only the file
- [ ] All states above are designed, or marked "not applicable"
- [ ] All texts are final: labels, messages, errors
- [ ] Responsive behaviour is defined for the supported screen sizes
- [ ] Accessibility notes: reading and keyboard order, names for assistive technology
- [ ] New components and tokens carry the names they will have in code
- [ ] Open questions are answered or listed in the issue
