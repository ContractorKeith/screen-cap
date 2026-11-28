---
name: delete-comment
description: "Burn down code comments in screen-cap: sort each comment into Tautology, Excuse, Stale or Decision Record, delete it, file an issue for every Excuse, move every Decision Record into docs/adr/, then lower the comment ratchet. Use for '/delete-comment', '/delete-comment <path>', 'burn down the comment baseline', or when the no_comments lint rule fails."
---

# delete-comment — screen-cap

Code in this repo carries no comments. The `no_comments` SwiftLint rule
(`.swiftlint.yml`) bans them in Swift; `scripts/check-comments.sh` bans them in
shell, Makefile, workflow and cask files. Comments that existed before the ban sit
in `.swiftlint-baseline.json`, the ratchet: old ones are tolerated, new ones
fail, and the baseline may only shrink.

Argument: a path or glob to work on. With no argument, work on every file listed in
`.swiftlint-baseline.json`, plus anything `scripts/check-comments.sh` reports.

## 1. Find the comments

- Swift: every `//`, `///` and `/* */` in the scope. Treat a run of adjacent comment
  lines as one comment. A comment at the end of a code line counts too.
- Leave alone: `// swift-tools-version:` (SwiftPM needs it), `// swiftlint:` directives
  and `#!` shebangs. These are not comments, and the rule ignores them.
- Shell, Makefile, YAML, Ruby: every `#` comment (full line or end of line).
  Ignore `#` inside strings, `${#var}`, `$#` and `#!`.

## 2. Sort each one

Decide by reading the code around it, not the comment alone.

| Category | Test | Action |
|---|---|---|
| **Tautology** | Says what the code already says: names, types, `// MARK:` headers, "returns the X", doc comments that restate the signature. | Delete. |
| **Stale** | Describes code, behaviour, files, flags or issues that no longer match the code (check with `grep` and `git log -S`). | Delete. |
| **Excuse** | Explains away a workaround, hack, magic number, duplication, sleep/retry, force unwrap, "for now", "temporary", "until", "can't because": the code is wrong and the comment makes it acceptable. | Delete and file an issue (§4). |
| **Decision Record** | Records a non-obvious, still-true decision whose reason the code cannot show: a platform constraint, a security or privacy choice, a reverted approach, a bug number explaining why not the obvious way. | Delete, and move the decision into an ADR (§3). |

If you can't tell an Excuse from a Decision Record, it's an Excuse if fixing the
code would let the comment go, and a Decision Record if the reason holds whatever
the code looks like. If the comment is both, file the issue and write the ADR.

## 3. Decision Records into ADRs

ADRs live in `docs/adr/NNNN-<slug>.md`, numbered in order, and are listed in
`docs/adr/README.md`. Write one ADR per decision, not one per comment: comments
that state the same decision go in the same ADR. Before writing a new ADR, check
whether one already covers the decision and add to it.

```markdown
# NNNN. <Decision as a short statement>

- Status: Accepted
- Date: <YYYY-MM-DD the comment was removed>
- Code: `<path>` (`<type or function>`), …

## Context
<The forces: platform behaviour, bug numbers (#NNN), what went wrong before.>

## Decision
<What the code does and must keep doing.>

## Consequences
<What breaks or regresses if someone "simplifies" it; tests that guard it.>
```

Keep the original facts (issue numbers, limits, API names); rewrite the sentences
so they make sense away from the code. Point at a type or function in the code
line, never at a line number.

## 4. Excuses into issues

One issue per hack (group comments for the same hack), label `comment-debt`:

```bash
gh issue create --repo ContractorKeith/screen-cap --label comment-debt \
  --title "<imperative fix>" --body-file <file>
```

Body: **Where** (path and symbol), **The hack** (what the code does now),
**The removed comment** (quoted), **Fix** (what correct looks like), **Done when**
(a test or check). Write the body to a file first; never pass it as a quoted argument.

## 5. Delete cleanly

- Remove only comment text. Do not change code, names or behaviour in the same
  change; a rename that makes a comment unnecessary is its own commit.
- Remove the whole comment line, not just the text. Leave at most one blank line
  in a row, and none just after `{` or just before `}` (`vertical_whitespace`,
  `vertical_whitespace_closing_braces`). Drop trailing whitespace left at line ends.
- An end-of-line comment: delete from the comment marker to the end of the line,
  plus the spaces before it.
- Watch multi-line string literals (`"""`) and regex literals: `//` inside them is
  not a comment.

## 6. Lower the ratchet and verify (macOS)

```bash
make lint-baseline   # rewrites .swiftlint-baseline.json from what is left
make lint            # swiftlint with the baseline, plus scripts/check-comments.sh
make build && make test
```

`make lint-baseline` refuses if any rule other than `no_comments` is broken, so the
baseline never hides other lint. `scripts/check-comments.sh` fails if the baseline
has more entries than on the base branch, so the count only goes down.

Commit as `chore: delete comments in <scope>` (ADRs and baseline in the same
commit). The PR body gives the totals per category, the ADRs added, and the issues
filed.

## Worker mode

When an orchestrator splits the run, a worker does §1–§3 and §5 for its own paths
only. It writes ADR drafts to `docs/adr/drafts/<worker>-<slug>.md` (no number) and,
instead of filing issues, records each Excuse in its report. The orchestrator
merges drafts into numbered ADRs, files the issues and lowers the ratchet.
