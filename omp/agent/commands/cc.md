---
description: Commit every change under the current directory (staged, unstaged, untracked) as grouped Conventional Commits, after a preview
argument-hint: "[instructions]"
---

Commit every change under the current directory, whoever made it, as one commit per logical change; leave changes outside it untouched. Extra instructions, if any: $ARGUMENTS

## Protocol

1. Select, in a Python eval cell
   ```python
   prefix = sh("git rev-parse --show-prefix").strip()
   print(sh("git log --format=%s -15 || true"))
   d = await commit.draft(silent=True)
   await d.take(prefix + "**", silent=True)
   await d.only(prefix + "**")
   await d.diff()
   ```
   - nothing to commit, or not a git repository: stop and say so

2. Plan
   - one commit per logical change: code with its tests and docs, unrelated work apart, dependencies first
   - split a file by hunk only when it mixes unrelated changes; `await d.show(path)` lists its units
   - write each message per Message and its changelog entries per Changelog, and check them before the preview

3. Preview and wait
   - each commit in order: its message in a code fence, its files, its changelog entries
   - wait for an explicit go; write nothing before it, changelog entries included

4. Commit, one cell per commit
   - add that commit's changelog entries with `edit` first
   ```python
   d = await commit.draft(silent=True)
   await d.take(prefix + "**", silent=True)
   await d.only(*paths)  # this commit's repo-relative paths
   await d.commit("<header>", ["- <bullet>"])
   ```
   - commit only through the `commit` namespace: no `git add`, `git commit`, `git stash`, `git reset`, or `git checkout`
   - on a hook failure fix the cause; `no_verify` only when asked; run no tests or builds

5. Clean up
   - omp re-applies the old staged diff of each path it commits, which leaves a stale index entry (`MM`)
   - for committed paths that `git diff --cached --name-only` still lists, run `git restore --staged -- <paths>`; it touches only the index, and the go covers it
   - report each hash and subject, then what is left

## Message: Conventional Commits 1.0.0

- header `<type>[(scope)][!]: <description>`, at most 72 characters
- type: feat for new behavior, fix for a bug fix, otherwise a lowercase noun from the recent subjects (docs, refactor, chore, config, ...); take their types and scopes, never their wording
- scope: a lowercase component noun; omit it when unclear
- description: imperative present tense (add, fix; never added or adds), lowercase first letter, no trailing period
- body: optional; one blank line after the header, then `- ` bullets in the description's style, none ending with a period
- breaking change: `!` before the colon and a `BREAKING CHANGE: <description>` footer; footers are `token: value` or `token #value`
- this style wins over omp's built-in commit examples and validators

## Changelog

- skip when the instructions say so
- per commit, the nearest `CHANGELOG.md` with a `## [Unreleased]` section, from the changed file up to the current directory; never create one
- user-visible changes only, under Keep a Changelog headings (Added, Changed, Deprecated, Removed, Fixed, Security), in the file's existing voice
- no trailing period; skip entries already present
