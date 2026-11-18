---
description: Commit every change under the current directory, staged or unstaged, grouped into logical commits with strict Conventional Commits 1.0.0
argument-hint: "[--dry-run] [--no-changelog] [context]"
---

Commit every change under the current directory, staged or unstaged, tracked or untracked, whoever wrote it: one commit, or several when the changes group into separate logical changes. Follow the `omp commit` protocol with the `conventional-commit-style` rule. Changes outside the current directory stay untouched.

Arguments: `$ARGUMENTS`
- `--dry-run`: preview only; write no changelog entry and make no commit
- `--no-changelog`: skip step 3
- other text: extra context about intent

The style in step 4 overrides omp's built-in commit prompts, validators, and examples (past-tense summaries, periods on bullets). The Conventional Commits 1.0.0 spec governs.

## Protocol

1. Select
   - `d = await commit.draft()` in eval; NEVER `git add`, `git commit`, `git stash`, `git reset`, `git checkout`, or `git restore` (step 8 has the one exception)
   - scope: every change under the current directory; the edit journal does not see hand edits, so never select by author
   - `prefix` = `git rev-parse --show-prefix` (empty at the repo root); `glob` = `prefix + "**"`; `await d.take(glob)`, then drop anything outside the current directory with `only` (Python: `await d.only(glob)`; JS: `await d.only([glob])`)
   - `staged` = `git diff --cached --name-only -- .`, noted now for step 8
   - `d.show()` to check the selection
   - nothing selected, or not a git repository: stop and say so

2. Analyze
   - read `d.diff()`
   - type: feat (any observable behavior change or new public API), fix, refactor (behavior provably unchanged), perf, docs, test, build, ci, chore, style, revert; when in doubt between feat and refactor, pick feat
   - scope: one component noun, lowercase, at most two segments (`a/b`); omit when the change spans components or the scope is a guess; never the project name
   - grouping: one commit per logical change; keep code, its tests, and its docs together; separate unrelated work (fix vs refactor, config vs code, docs vs code, different features)
   - split by path with `d.only([paths])`; when one file holds unrelated hunks, `d.show(path)` lists them and `take`/`drop` select by unit
   - order commits so each one stands alone, dependencies first; after each commit the draft holds only what remains and preselects by author, so redo step 1's `take(glob)` and `only(...)` for the next
   - issue refs: only when the diff, the arguments, or the branch name state one; pass `fixes=N`

3. Changelog
   - for each changed file that is not a `CHANGELOG.md`, find the nearest `CHANGELOG.md` walking up to the repo root; group files by changelog
   - skip a changelog without a `## [Unreleased]` section, or outside the current directory; never create one
   - add entries under `### <category>` inside `[Unreleased]`: Added, Changed, Fixed, Deprecated, Removed, Security, Breaking Changes; reuse existing headings and their order
   - user-visible changes only; skip pure refactor, test, ci, and chore work
   - no trailing period; skip entries already present (case-insensitive); delete entries the change supersedes; match the voice of the existing entries
   - write with `edit`, then redo step 1's `take(glob)` so each changelog edit rides with the commit it describes; `--dry-run`: list the entries instead of writing them

4. Message (Conventional Commits 1.0.0)
   - header `<type>[(scope)][!]: <description>`
   - description: imperative present tense (add, fix, drop; never added, fixed), lowercase first letter, no trailing period, at most 72 characters, one umbrella for the whole change, not a copy of one bullet
   - do not repeat the type as the first word; no filler (comprehensive, various, several, improved, enhanced, better); no meta phrases (this commit, this change, updated code, modified files)
   - body: omit when the header says it all; else 3-4 bullets (6 at most) grouping outcomes, each `- ` plus imperative present tense, lowercase first letter, at most 120 characters, no trailing period
   - breaking change: `!` before the colon and a `BREAKING CHANGE: <description>` footer after a blank line
   - footers after a blank line: `token: value` or `token #value`

5. Validate; rewrite until every check passes, before showing anything
   - type lowercase from the list in step 2; scope lowercase, no spaces; `: ` after the type
   - description: first letter lowercase, first word imperative (not -ed, -s, -ing, or irregular past such as made, wrote, kept), no trailing period, single line
   - every bullet: `- `, lowercase imperative, no trailing period
   - type matches content: docs needs doc files, test needs test files, ci needs CI config, build needs build files, style has no code changes, refactor adds no new capability, perf has evidence

6. Preview and wait
   - show the whole plan before committing anything: for each commit in order, its message in a code fence, its files, and its changelog edits; one go covers the plan
   - when `staged` is not empty, list those paths and say step 8 restores their index entries
   - wait for an explicit go; on a decline, undo only the changelog edits you made
   - `--dry-run` stops here and states that nothing was written

7. Commit
   - after the go, in each commit's own cell (Python: `await d.commit("fix(tui): keep cursor on wrapped lines", ["- clamp column after wrapping"], fixes=812)`; JS: `await d.commit("fix(tui): keep cursor on wrapped lines", { body: ["- clamp column after wrapping"], fixes: 812 })`)
   - on a hook failure, fix the cause; `no_verify` only when the user asks
   - never push; run no tests or builds
   - report each commit hash with its subject, then what remains uncommitted

8. Index cleanup (only when `staged` is not empty and every planned commit succeeded)
   - omp commits from a private index and then re-applies the old staged diff on top of the new HEAD, so a path that was staged and that `/cc` committed keeps a stale entry (`MM`) that duplicates lines in the next plain `git commit`
   - run `git restore --staged -- <the staged paths you committed>`: it touches only the index, never the worktree; covered by the go in step 6
   - if the guard refuses it or the command fails, print the exact command for the user instead
   - check `git diff HEAD --stat -- .` and `git status --short` are empty; report anything else
