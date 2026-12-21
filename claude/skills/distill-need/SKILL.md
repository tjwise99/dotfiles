---
name: distill-need
description: >-
  Turn a proposed check, requirement or ticket bullet into the one need it serves, or strike it.
  Two tests in order: whose need is it (the unit under verification, the application it hosts,
  or the verification tier itself); and is the text a want or a list of mechanisms in different
  clothes. Invoke before writing a requirement, before briefing an implementer, when a tree item
  "feels like a listicle", or when a ticket names a mechanism ("run tool X") instead of a need.
---

# Distill the need

A check, requirement or ticket bullet earns its place only by the need it serves. Apply two tests in
order, in writing, before anything is built.

## 1. Whose need is it?

Name the subject of every item and check. Exactly three answers:

- **The unit under verification.** Needs about the unit itself: it boots, shows its display, is
  provisioned, updates, recovers, ships the right image. State them as what a person at the device
  needs, never as what a module, selector, flag or file does.
- **The application it hosts.** Page states, selectors, error classes, layout rules, source
  constants, bundle attributes. These belong to the application's tier; never write them into the
  unit's tree, even reworded as a need ("the display says it is degraded" is the application's).
- **The verification tier itself.** Proving a check can fail, tying a tested artefact to a shipped
  one, refusing the wrong board, making the suite run what it should. These live as a gate or guard,
  never as a requirement item and never as a test of test code (§"Test plumbing" in
  `~/.claude/agents/engineering/testing-architect.md`).

Strike anything that is not the unit's. Where the unit or the application is a consumer of shared code
that implements a behaviour, the consumer's need stays in the consumer's tree, and the test of the
behaviour lives beside the shared code (§"Where requirements and tests live" in
`~/.claude/agents/engineering/testing-architect.md`). A wrong-subject check can stay as
instrumentation (recorded, never asserted) or as a gate.

## 2. Is it a want, or a list in different clothes?

Ask what the person at the device would say they need. A sentence naming three things joined by "and"
(flags, files, services, attributes) is a list of mechanisms. Rewrite it as the one outcome they
serve:

- *list:* "the display service shall start with blanking off and no cursor, and every shipped
  service shall be loadable with its dependencies met"
- *need:* "after an update, the kiosk shall come back showing its display without anyone attending it"

Sort each specific the list named: a want of its own becomes a requirement under that need; a
mechanism goes to the design record; neither goes into a test item, which claims nothing its parent
does not oblige. Test items then verify the need as a **decomposition**: each verifies one way the
need can fail, and the need's justification names which failure each settles and what stays unproven.
A test that does not decompose the need (it verifies the tier's own integrity) is a gate: back to
test 1.

A mechanism a ticket names ("run `tool-x verify`") is a proposal. Find the need it serves, then check
whether the unit's own facilities already answer it before adding a dependency.

## Output

A table: item or check, subject, disposition (built as a need / built as a gate / recorded only /
struck), and the one-sentence need with its decomposition. Brief nothing to an implementer until it
exists.
