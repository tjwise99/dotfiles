---
name: doorstop-tree
description: >-
  Work in any Doorstop requirements tree: add, edit, link, re-parent, restamp, renumber or retire
  items, and write or activate an inactive (pending) item. Carries the create-link-stamp sequence,
  the two stamps and which command writes each, what the review fingerprint covers, why validation
  writes stamps, and the route to stamp an inactive item. Invoke whenever a Doorstop item is written
  or changed, or when a requirements gate fails on unreviewed items or suspect links. For whether an
  item earns its place, load requirements-triage; for whether an input is a need at all, distill-need.
---

# Working in a Doorstop tree

Doorstop mechanics only. Read these for the rest:

- What an item must say: § The organisation's standard in
  `~/.claude/agents/engineering/systems-requirements-engineer.md`.
- What earns a place, the invariants after each ruling, renumber maps and where decisions are
  recorded: `~/.claude/skills/requirements-triage/SKILL.md`.
- Whether an input is a want: `~/.claude/skills/distill-need/SKILL.md`.
- The repo's own conventions (custom attributes, tier prefixes, how it marks pending and retired
  items, its requirements gate, how it runs Doorstop): its requirements README and decision records,
  which govern where stricter. Run Doorstop the way the repo pins it.

## Never bare `doorstop`

**Validation writes stamps.** Bare `doorstop` stamps every active item whose `reviewed` is null and
every link with no stamp, whether or not anyone read it; `--no-reformat` does not stop this. So
`reviewed: null` is not a stable "unreviewed" state: it lasts until the next validation run, and the
run that clears it is the one meant to report it. Never run `doorstop review all` or
`doorstop review <PREFIX>` either: both are blind restamps.

- The deliberate restamp is `doorstop review <UID>` / `doorstop clear <UID>`, run per item after
  reading it against its parent, in the change that moved the stamp, by whoever made that change.
- When the repo's requirements gate fails on an unreviewed item or a suspect link, the fix is that
  read and restamp, never a re-run of the gate or of Doorstop.
- In a git repo, every save of an item `git add`s it: `add`, `link`, `unlink`, `review`, `clear` and
  validation's stamping and reformatting. After any of them, or a gate run, read `git status`,
  `git diff` and `git diff --staged`.
- To undo an unwanted stamp, never discard an author's edits. Doorstop staged the whole file, so
  judge what changed with `git diff HEAD <path>`. Restore a path with
  `git restore --source=HEAD --staged --worktree <path>` only when its sole change is Doorstop's
  stamps. Where it also holds edits of your own or anyone else's, revert just the stamp hunks with
  `git restore -p --source=HEAD --staged --worktree <path>`, or by hand and restage. A plain
  `git restore -p` or `git checkout -- <path>` restores from the index, which already holds the stamp.

## Adding an item

```sh
doorstop add <PREFIX>                # next UID and next level in that document
# author the file
doorstop link <CHILD> <PARENT>       # child first
doorstop review <CHILD>              # stamps the item:  reviewed: <hash>
doorstop clear <CHILD>               # stamps the link:  - <PARENT>: <hash>
```

**A new item needs two stamps and `review` writes only one.** After `link` the entry reads
`- <PARENT>: null`; `review` fills `reviewed:` and leaves the link null; `clear` writes the parent's
fingerprint into `links:`. Order between them is immaterial.

- Take the UID and level `add` picks; the parent link, not outline position, says what an item
  belongs to. Quote a level with a two-digit tail (`level: '1.10'`) or YAML reads `1.1`.
- `add` writes only the document's `attributes: defaults:` from its `.doorstop.yml`. Every custom
  attribute the repo's requirements README requires (a status, a verification method, a
  justification, a rationale) is the author's to set; a status no command changes stays at its
  default.
- A file created by hand is not staged, and a gate that lists the tree with `git ls-files` cannot
  see it.

## What the fingerprint covers

`review` hashes: the UID, `text`, `ref`, `references`, the sorted parent UIDs, and every attribute the
document's `.doorstop.yml` lists under `attributes: reviewed:`. The stamp `clear` stores in a child's
`links:` is the parent's hash without the parent's own links.

| Change | Effect | Restamp |
|---|---|---|
| Edit text, ref, references or a listed attribute | item unreviewed; children's links suspect | `review` it, read and `clear` each child |
| Re-parent (link or unlink) | item itself unreviewed | `review`, then `clear` |
| Rename or renumber the UID | item unreviewed; children suspect; a copied stamp cannot match | `review`; rename the link key in each child, then `clear` it |
| `header`, `level`, `active`, `normative`, `derived`, unlisted custom attributes | nothing | none, and none is prompted |

The last row is a blind spot: a header rewrite or a custom attribute outside the list passes every
stamp check, so read it against text and rationale yourself.

## Inactive items: pending and retired

`active: false` serves two different things, which the repo's README tells apart: a **pending** item
states an obligation whose decomposition or verifying artifact has not arrived; a **retired** item is
the record of one that fell. Retiring is a text edit to `active: false` in the repo's retired form.

- Doorstop skips inactive items for review and suspect-link checks, so only the repo's own gate can
  report a missing stamp or a suspect link on one. An inactive child still counts as the child of an
  active parent.
- **`doorstop review` and `clear` cannot reach an inactive item** (`no item with UID`); only
  `active: true` makes it reachable. The route: author or flip it `active: true`, run
  `link`/`review`/`clear`, then flip the `active:` line back as a plain text edit. `active` is outside
  the fingerprint, so the flip itself moves no stamp. Assume the Python API can drop fields when it
  rewrites an inactive item; if you use it, `git diff` must show only stamp lines.
- A parent edit still owes its pending children a read and restamp in the same change, by the route
  above.
- A pending item carries the recorded reason and the item or change that will close it
  (`systems-requirements-engineer.md` § The organisation's standard). Check that the named change
  actually owns the artifact before writing it: a wrong one passes every gate and is read as fact at
  activation.
- **One pending child per active parent suffices** for the child-link check (a warning, an error
  under the strict or error-all flags); a verification item is an obligation, not a test function.
- Its text is already the obligation its test will be held to.

**Activation** is flipping `active: true` and leaving it, plus whatever the repo adds then,
commonly a `references` entry and dropping a pending prefix. `references` and `text` are inside the
fingerprint, so those edits unreview the item and make its children's links suspect: `review` it after
the last edit, and `clear` each child after reading it. Re-read the item in full first, never by a
script that only drops a prefix. The read answers three questions the stub alone cannot:

1. Does the test prove what the item states (stimulus applied, response observed)? Where not, the
   test is fixed to the item, never the item to the test.
2. Which clause of the parent does it discharge? Point to it in the parent's text. None means a
   different parent, a parent missing a clause (a need for the user), or a check nobody required.
3. Does the parent state a figure, and does the case reach every boundary of it?

An item activated without this reads in the trace exactly like a verified requirement.

## Parsing the tree

Parse with YAML, never grep. `links:` entries are a bare UID or a single-key `{UID: stamp}` mapping.
Each document directory holds a `.doorstop.yml`: `pathlib.Path.glob('*.yml')` matches it and
`glob.glob` does not, so skip stems starting with `.` or every count is high. Find the documents from
their `.doorstop.yml` files rather than assuming a depth.

```python
import yaml, glob, os, collections
docs = {os.path.dirname(c) for c in glob.glob('<tree root>/**/.doorstop.yml', recursive=True)}
items = {}
for d in docs:
    for p in glob.glob(os.path.join(d, '*.yml')):
        with open(p) as f:
            items[os.path.basename(p)[:-4]] = yaml.safe_load(f)
kids = collections.defaultdict(list)
for uid, it in items.items():
    for l in it.get('links') or []:
        kids[l if isinstance(l, str) else next(iter(l))].append(uid)
```

## After every change

Re-run requirements-triage § Phase 4's invariants, plus two Doorstop's own links cannot show:

- No active normative item outside the leaf tier is left childless (an inactive child satisfies the
  check).
- Every stamp the change moved was restamped after a read, and no other stamp moved.

Doorstop has no renumber command: a UID is a filename, and a rename rewrites nothing in prose fields,
so identifiers in text, rationale and justification dangle or re-point. The map is
requirements-triage § The traps.
