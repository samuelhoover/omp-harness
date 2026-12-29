# Changelog

Notable changes to this harness. Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/); the repo has no versions, so history is grouped by date.

## [Unreleased]

### Added
- `/cc [instructions]` slash command: the `omp commit` protocol (select, plan, preview, commit) with strict Conventional Commits 1.0.0
- CHANGELOG.md, started from git history
- WISHLIST items 10-13: built-in command shadowing, hardcoded commit style, reminder-only rules, unexplained "Not yours"
- Oxford comma rule in RULES.md
- `antigravity-usage` extension: Google AI Pro (Gemini) quota on the status line from `agy usage --json`
- `omp/agy-wrapper.sh`: macOS `agy` wrapper that keeps OAuth tokens on disk and avoids Google's 429 on omp's prompt opener
- `session-tips` extension: a random omp usage tip when a session opens or resumes

### Changed
- sharpshooter memory backend enabled for per-project decision files
- thinking block shown again
- stdlib-first rule: an already-imported package's implementation wins over a new stdlib import (e.g., `np.ceil` over `math.ceil` when NumPy is imported)
- commit rule in RULES.md: Conventional Commits 1.0.0, imperative present tense, lowercase description, no trailing periods; it overrides omp's built-in past-tense prompts and validators
- `install.sh` and `check.sh` link and verify `omp/agent/commands/`
- composer shape set to `claude` in config.yml; tok/s readout and provider icon turned off
- README documents `/cc`, the bash push guard, and the commit caveats
- DeepSeek key taken from `omp login` instead of `DEEPSEEK_API_KEY`; install prerequisites updated to match
- `RULES.md` conflicts stop the pull as normal merge conflicts; the union merge attribute is gone
- `install.sh` stops instead of overwriting an old `.pre-dotfiles` backup
- `install.sh` prunes dangling theme links and wires `pre-commit` when installed
- launcher drops the `w` split; `--file`, `--lines` and `--task` require a value
- `check.sh` verifies links by repo-relative path, follows `PI_CODING_AGENT_DIR`, and launches the pane in both modes
- Python rule no longer asks the agent to add a basedpyright config to the user's project
- `install.sh` and `check.sh` link and verify `omp/agent/extensions/`
- Gemini 4 Hydrogen (Antigravity CLI) runs the `task`, `smol`, `tiny`, `commit`, `memory`, and `widget` roles, with Anthropic then DeepSeek fallbacks
- `default` role on Sonnet 5.5 high; `advisor`, `plan`, and `slow` on Opus 5.5; default thinking level high
- Gemini compacts at 200K tokens; Claude and DeepSeek compact only near a full window; idle compaction off
- composer shape set to `pi` in config.yml; thinking blocks shown
- Claude and DeepSeek compact at 85% of the window instead of near-full, leaving room for long outputs
- `advisor` role on Sonnet 5.5 high
- sharpshooter captures decisions from prompts of 8+ characters (was 16)
- LSP diagnostics reported after every edit, not only on write
- marketplace plugins report new versions at startup instead of upgrading silently; upgrade with `omp plugin upgrade`
- README update steps commit with `/cc` and leave pushes to your own shell

### Removed
- `models.yml` DeepSeek V4 overrides: no role used them, and the built-in entries support `low` thinking and image input
- RULES.md lines repeated in AGENTS.md: stdlib-first, rationale, smallest slice and diff, reordering sign-off, and terse output

### Fixed
- `/cc` committed only edits the edit tool wrote; it now takes every change under the current directory and groups them into logical commits
- `/cc` restores the stale index entry omp leaves for a path that was staged and then committed, after the plan's go
- `install.sh` recognizes ponytail by either the npm runtime package or the marketplace id, so re-runs stop retrying the install and hitting omp's duplicate-package conflict

### Security
- bash deny rule covers git global options before push, so `git -C <dir> push` is blocked
- secrets rule interrupts any `.env` read, not only `cat .env`

## 2026-11-13

### Added
- ASD-STE100 skill and an American English spelling rule
- ponytail plugin with silent auto-update
- cendre-medium theme, set as the default

### Changed
- default model to sonnet-5-5; drop deepseek-v4-pro as fallbacks

## 2026-11-06

### Changed
- model roles to anthropic with deepseek fallbacks
- status line shows usage
- rules avoid periods inside bullet items

## 2026-10-23

### Added
- plotting conventions in the rules

## 2026-10-16

### Added
- consistency checker `omp/check.sh`, wired as a pre-commit hook
- `bash.gitGuard` enabled
- bash tool refuses `git push*`

### Changed
- README caveats for config rewrites, managed skills, and lsp lookup
- launcher env knobs documented
- wishlist statuses reconciled with real session usage

### Fixed
- launcher prunes spent drafts and descends into /tmp
- rust-analyzer root marker kept in the lsp override
- stale references dropped from the research skill
- `--help` prints the whole launcher header

## 2026-10-15

### Added
- basedpyright standard-mode rule for Python edits

### Changed
- thinking block hidden

## 2026-09-22

### Changed
- diff-minimality and response-style rules tightened

## 2026-09-17

### Changed
- keymap snippet notifies on launcher errors

### Fixed
- launcher splits the invoking pane instead of guessing tmux's current window

## 2026-09-16

### Changed
- model roles updated

### Fixed
- nvim keymap snippets in the README

## 2026-09-04

### Changed
- rules require commit approval and forbid pushes

## 2026-09-03

### Added
- tmux agent launcher with context preload
- living wishlist
- Conventional Commits rule

### Changed
- agent config hardened against code bloat

## 2026-09-01

### Added
- trimmed omp harness for single-model use
