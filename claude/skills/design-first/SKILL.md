---
name: design-first
description: >-
  Design before any ticket or code. Invoke whenever a request changes how something is shaped —
  take stock and condense, consolidate duplicates, clean up, simplify, restructure, reorganise,
  redesign, or add a subsystem or tool — and whenever a ticket asks for a structure nobody has
  designed yet. The main thread is the architect: the stock-take is published first as a tabbed
  page of C4 Before views, and the target is designed against that page in conversation with the
  human, one question at a time, each answer drawn into the page's After views as it lands;
  independent reads check it for holes and overbuild; only then is the ticket written from the
  approved design and handed to /work-ticket. Not for a ticket whose design is already settled —
  that goes to /work-ticket.
---

# Design first

Input: the request, in the human's words, or the issue that carries it.

**Design comes before the ticket, and the ticket comes before code.** A request to change how a system
is shaped — take stock and condense it, consolidate duplicates, restructure, simplify, add a subsystem
— is design work from its first message. Its output is an approved target design. A ticket is written
*from* that design; it never substitutes for one. A ticket that lists cuts and fixes without a target
shape leaves every structural question to be invented mid-build, and each one invented there has to be
reversed later.

**The main thread is the architect.** It designs the target itself and keeps the human's decisions;
recon, review and minor-fork consults are delegated. The design itself is never handed to a spawned
architect: it knows only its brief, so every premise the lead already holds — the request, the
rulings, the conversation — would be relayed and lost in the relay. A minor fork is the exception, and
only because the brief for it is small: the typed engineering agent is spawned with the request, the
human's rulings and the premises that fork needs.

**Design is a conversation with the human, worked on a page they can see.** Every decision that is
the human's — scope, anything irreversible, a bound the tree already sets that would move, and
whatever the engineering agent cannot settle from the tree — is asked in the conversation the moment
it surfaces: one question, its honest pros and cons in prose, a lean,
then stop and wait for the answer. Design continues only on the answer. A decision is never filed in
the page, in a list of open questions, or behind a "shall I draw it?" — a page or list that holds an
unanswered decision is the failure this rule exists to stop. No After view is drawn and nothing is
built while a decision it depends on is unanswered; when unsure whether a fork is minor, it is not.

**The shape is shown, never narrated.** The question and its trade go in the conversation; the
structure they are about goes in the page. The Before views exist from the first message the human
sees, so each question points at the view it changes. When the human asks how something is built
today — what a file is for, how two parts relate — the answer is a view or a note added to the
page and republished, with one line in the conversation saying where; never an ASCII diagram or
paragraphs of structure in the chat. A structural question the human has to ask is a sign the
Before views are missing something: draw it.

## 1. Take stock

Fan out read-only recon (one agent per slice, the agent whose expertise fits) for the **inventory the
design needs**: what exists, who calls what, where things duplicate or conflict, which documents
already decide something, and what each piece costs. This is input to the design, not a deliverable to
the human — no findings dump, no question list. Each recon agent writes its findings to a file.

Then the lead draws the **Before** views from the recon — L1, L2, and an L3 for each container the
request touches — with today's headline counts and inventory, and publishes the page (§5). That
page, with a short line saying what stands out in it, is the human's first sight of the stock-take,
and it is where the design is worked from here on. It is published before the first question is
asked.

## 2. Design it

The main thread designs, adopting inline the persona of the architect whose domain fits
(`software-architect` by default; a more specific architect when one fits) — read its agent file; the
design is never spawned. It works from:

- the request in the human's own words, the recon files, the current tree, and the documents that
  already decide anything;
- every ruling the human has made, as a fixed constraint;
- the question: *what should this become?*

And it holds itself to these, every time:

- **Do not take the current shape as given.** The number of files, the layout of a directory, the set
  of entry points — justify every structural element or remove it.
- **Every structural choice records the alternatives it rejected and why.**
- **Ask, never invent.** Any fork the inputs do not settle — scope, anything irreversible, a
  capability someone uses, a premise that turns out wrong — is asked in the conversation then and
  there, with a lean, and the design waits for the answer. A minor fork (naming, where a helper lives,
  a wording) goes to the typed engineering agent for its topic, and the ruling is recorded in the
  design page's rulings tab and carried onto the ticket when §6 writes it; the lead never rules it
  itself. Whatever that agent cannot settle from the tree comes to the human.
- **Settle facts from the source, never hand up an unknown you can check.** "Don't invent" means read
  the code — this repo's and any system it relies on — not list what you have not looked at. An
  unknown reaches the human only when no file, command or test available here can settle it.

**The deliverable is the design page itself** (§5 says what it must show), the one published in §1.
Each answer the human gives goes into it at once — the ruling into the rulings tab, the change into
the After views — and the page is republished before the next question, so the target grows in
view. It is one HTML file that is the design record for the life of the design: every revision is
made in it directly and republished, never re-derived from another document. It holds:

- C4 views drawn by hand as inline SVG (§5 says how), each in a **Before**
  version (today) and an **After** version (the target): the L1 context, the L2 containers, and one
  L3 component view per container whose design changes;
- the structural choices with their rejected alternatives;
- the full inventory after the change: every entry point and every file, each with its one-line job;
- the human's rulings, as made in the conversation. There is no open-decisions section: a decision is
  asked, never filed.

### The owner's design preferences — the design follows these

- **Simplicity and clarity for a human come first.** A person must be able to hold the whole shape in
  their head. When two designs both work, the one with fewer things in it wins.
- **The first question about any piece is "can it be deleted?"**, before "what is wrong with it?".
- **Deletion beats relocation.** Never turn one thing into two: no wrapper around a single call, no
  new file for a body that has one caller, no second home for a fact.
- **A thing lives beside what it serves.** A helper that is useless without one component sits with
  that component, not in a shared grab-bag directory.
- **No brittle command-parsing scripts.** No check, guard or tool that parses shell, recipes or config
  with regex or awk. A one-line `git grep` is the ceiling. Prefer a structure that makes the defect
  impossible over a guard that looks for it.
- **Entry points are readable at a glance.** A task-runner recipe is its name, a one-line doc, and a
  short plain body that calls one tool. Logic lives in the tool, not in the recipe file. No comment
  blocks in recipe files.
- **CI is the gate; local hooks stay fast.** A pre-commit hook runs only what must stop a commit
  leaving the machine (secrets, identity) and finishes in about a second. Everything else runs in CI,
  one named step per check, every step running after any failure.
- **Tests live in the test tree.** No tests outside it, and no wrapper that exists only to run them.
- **Trade-study a tool before building it.** Survey what existing tools and the platform already cover.
  Build only what none fits, and say why.
- **Generality nobody needs is not built.** Build the smallest thing that does the job end to end.

## 3. The human sees it first

The human has had the page since §1; once the last decision is answered, they read the finished After
**before any review**. The human catches premise errors on sight — a wrong
reading of what was asked, a constraint that should not be one — and no reviewer working from the same
premises can. Reviewing a design whose premise is wrong spends a round on the wrong thing. Each premise
correction is made in the page, which is republished.

## 4. Independent reads

Once the human has read the page and its premises stand, two reviewers read it **cold**, each spawned
with only its mandate file and the inputs. Use the plan mandates, with the design in the `plan:` slot
and the recon files in the `discovery:` slot:

- `~/.claude/reviews/plan-completeness.md` — what does the design leave undecided that the build would
  have to invent?
- `~/.claude/reviews/plan-overbuild.md` — what does the design contain that the request does not need?

They cross-examine each other's findings. A finding the tree settles is fixed in the page; a finding
that needs the human's call is asked in the conversation, one at a time, before the page changes.

## 5. The page

The design is worked on **an artifact page**, opened at §1 with the Before views and filled in as
each decision lands; the decisions themselves are asked in the conversation. The page shows:

- **real C4, drawn by hand**: L1 context, L2 containers, L3 components, each laid out by hand as
  inline SVG in C4's notation (Person, System, Container, Component, boundaries, labelled
  relationships), not flowcharts labelled as C4. **Never Mermaid** or any other auto-layout: its C4
  renderer places boxes and labels by itself and the result is unreadable. Place every box, line
  and label yourself so nothing overlaps and every relationship label sits on its own line; keep a
  view to what one screen holds; colour from the page's theme tokens so it reads in light and dark.
  Load the `artifact-diagramming` skill before drawing;
- **a Before/After toggle that switches every view** between today and the target, with headline
  counts that flip with it (entry points, files, lines);
- **one tab per view or concern**, and a final tab with the rulings;
- the inventory tables are designed, not dumped: each row is a name, its job, and its verdict.

Until the first decision lands, the After toggle shows the Before views with a note that nothing is
decided yet. A `ui-designer` pass sets the page's visual hierarchy once, on the first publish; later
republishes keep it. The page is the design record of what was agreed; the conversation is where it
was agreed.

If drawing the page surfaces a new fork, stop drawing and ask it in the conversation. Each answer goes
into the page, and the page is republished.

## 6. Write the ticket from the approved design

Once the human approves the design:

- write the ticket (or rewrite an existing one) **from the design**: the target shape, the inventory
  after, and the rulings. A choice that took a real trade study becomes an ADR in the repo that owns it;
- link the design page from the ticket;
- hand off to **`/work-ticket <n>`**. Its discovery verifies the premise against the approved design;
  it does not reopen the design.

**Do not branch, commit or build anything before the design is approved.** A design question that
surfaces mid-build means this step was skipped. Stop the build and come back here.
