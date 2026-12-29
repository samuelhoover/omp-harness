# harness

My omp agent configuration: settings, context files, tool-scoped rules, a slash command, one skill, a theme, an extension. Everything is symlinked from `~/.omp/agent` so edits made through omp (e.g. `omp config set`) land in this repo — `git diff` shows config drift.

## Contents

    WISHLIST.md             living wishlist: omp usability asks, ranked by my workflow needs
    CHANGELOG.md            what changed in this repo (Keep a Changelog; dated, no versions)

    omp/agent/config.yml    settings (modelRoles, statusLine, task, advisor off, …)
    omp/agent/AGENTS.md     behavioral guidelines
    omp/agent/RULES.md      generic one-line rules (union-merged on pull)
    omp/agent/models.yml    deepseek v4 model overrides (key from omp login)
    omp/agent/lsp.json      LSP overrides (basedpyright, ruff, rust-analyzer)
    omp/agent/rules/        tool-scoped rules (no-browser, no-secrets, py-basedpyright)
    omp/agent/commands/     slash commands (/cc: omp commit protocol, strict Conventional Commits)
    omp/agent/skills/       skills (research)
    omp/agent/themes/       custom themes (cendre-medium, the default dark theme)
    omp/agent/extensions/   extensions (antigravity-usage: Google AI Pro quota on status line)
    omp/agy-wrapper.sh      macOS agy wrapper (file token storage, strip --app-data-dir, ACP 429 workaround)
    omp/launch.sh           nvim→tmux launcher: agent pane with buffer context + constraints preloaded
    omp/install.sh          idempotent installer / re-linker
    omp/check.sh            consistency checks (pre-commit hook): knobs, settings, symlinks
System prompt: omp built-in default — no SYSTEM.md file (kept absent on purpose).

Not included (machine-local by design): credentials (~/.omp/agent/agent.db), sessions, caches, git identity.

## Caveats

- `omp config set` rewrites `config.yml` wholesale: comments are dropped, key
  order normalized, no trailing newline. Keep the reasoning for a setting here
  or in WISHLIST.md, not inline in the file.
- Managed skills (`~/.omp/agent/managed-skills`, written by autolearn) are not
  linked by `install.sh` — they stay machine-local.
- Ponytail is the upstream marketplace plugin (`ponytail@ponytail`): its state lives in
  `~/.omp/plugins` (machine-local), `install.sh` re-adds it when missing, and
  `marketplace.autoUpdate: notify` reports new versions at startup; upgrade with `omp plugin upgrade`.
- ASD-STE100 is the upstream marketplace plugin (`asd-ste100@asd-ste100-skill`).
  Its `SKILL.md` sits at the repo root, which omp does not scan for plugins, so
  `skills.customDirectories` points at the marketplace clone instead.
- `lsp.json` is resolved from the native config dir and profiles through
  `PI_CONFIG_DIR`; `PI_CODING_AGENT_DIR` does not relocate it.
- The bash tool refuses `git push*` (`bash.patterns`) and `bash.gitGuard` is on;
  pushes happen from your own shell.
- `antigravity-usage.ts` registers a `UsageProvider` for `antigravity-cli` by
  polling `agy usage --json` with `antigravity-oauth-token` copied into a temporary `HOME/.gemini` (because
  `omp` lacks a native `antigravity-cli` usage fetcher and `agy usage` has no
  `--gemini-dir` flag); remove it once `omp` adds native support.
- On macOS (`agy >= 1.5.24`), `omp` needs `export PI_AGY_PATH="$HOME/harness/omp/agy-wrapper.sh"`
  in your shell profile so `agy` writes OAuth tokens to disk instead of Keychain
  and ACP sessions avoid the Google 429 prompt-opener block.

## Install on a new machine

Prerequisites: omp installed, git identity set, each provider you use logged in with `omp login`, pre-commit installed.

    git clone https://github.com/samuelhoover/omp-harness.git ~/harness
    ~/harness/omp/install.sh

Safe to re-run anytime — it re-points symlinks and never touches files it didn't create.

## Update

Edits made through omp (config set, rules, skills) write through the symlinks into the repo. Commit them:

    cd ~/harness && git add -A && git commit -m "…" && git push

Pull on other machines: `git pull && ~/harness/omp/install.sh`.

## Committing from a session

`/cc [instructions]` commits every change under the current directory (staged,
unstaged, untracked), grouped into one commit per logical change. It follows the
`omp commit` protocol (select, plan, preview, commit) with strict Conventional
Commits 1.0.0: imperative present-tense lowercase description, no trailing
periods. It previews the whole plan and writes nothing, changelog entries
included, until you say go. omp discovers commands at session start, so open a
new session after `install.sh`. This repo has a `CHANGELOG.md`, so `/cc` adds
entries under its `[Unreleased]` section.

- `/commit` is a built-in dispatched before file commands, so a file named
  `commit.md` never runs — hence `/cc`.
- `omp commit` (the CLI) is out of scope: its validator requires past-tense
  summaries and periods on detail bullets, which contradicts the rules here.
- Commit style lives in the RULES.md commit line, for every commit, and in
  `cc.md` in full; no rule fires at commit time (see WISHLIST item 12)
- `/cc` selects by path under the current directory, not by author: omp's edit
  journal does not see hand edits or `--no-session` runs
- omp's commit namespace leaves a stale index entry for a path that was staged
  and then committed
  - the entry shows as `MM` and holds the changed lines twice
  - `/cc` restores those entries after the last commit, as part of the plan you approve
  - reproduced on omp 18.22.2 with the namespace alone, no model involved

## Agent launch glue (nvim → tmux)

`omp/launch.sh` opens an omp session in a tmux pane beside nvim, pointed at the
current directory, with buffer context and code-quality constraints preloaded.
Run inside tmux. Neovim (e.g. `~/.config/nvim/lua/config/keymaps.lua` on LazyVim):

```lua
local launcher = vim.fn.expand('~/harness/omp/launch.sh')

-- run the launcher; surface failures instead of failing silently
local function launch_omp(extra, input)
  local cmd = ('%s --file %s %s 2>&1'):format(
    vim.fn.shellescape(launcher),
    vim.fn.shellescape(vim.fn.expand('%:p')),
    extra or ''
  )
  local out = input and vim.fn.system(cmd, input) or vim.fn.system(cmd)
  if vim.v.shell_error ~= 0 then
    vim.notify(out, vim.log.levels.ERROR)
  end
end

-- normal: pane opens, constraint draft typed in — append a task, press Enter
vim.keymap.set('n', '<leader>a', function()
  launch_omp()
end, { silent = true, desc = 'omp: launch agent pane' })

-- visual: selection becomes the task; the agent starts immediately
vim.keymap.set('x', '<leader>a', function()
  local a, b = vim.fn.line('v'), vim.fn.line('.')
  if a > b then
    a, b = b, a
  end
  launch_omp(('--lines %d-%d'):format(a, b), vim.fn.getline(a, b))
end, { silent = true, desc = 'omp: launch agent with selection' })
```

Vim (`~/.vimrc`):

```vim
nnoremap <silent> <leader>a :call system('~/harness/omp/launch.sh --file ' . shellescape(expand('%:p')))<CR>
vnoremap <silent> <leader>a :<C-u>call system('~/harness/omp/launch.sh --file ' . shellescape(expand('%:p')) . ' --lines ' . line("'<") . '-' . line("'>"), join(getline("'<", "'>"), "\n"))<CR>
```

The draft carries the stdlib-first constraint line and the `File:` pointer, so
the agent reads and matches your code before writing. Useful knobs (env):

| Variable | Default | Meaning |
| --- | --- | --- |
| `OMP_LAUNCH_PRELUDE` | stdlib-first, one file, no new deps, smallest useful slice first… | constraint sentence |
| `OMP_LAUNCH_SPLIT` | `h` | pane placement: `h` beside, `v` below |
| `OMP_LAUNCH_DELAY` | `3` | seconds to wait before typing the draft (raise if omp boots slowly) |
| `OMP_LAUNCH_CWD` | current directory | pane working directory |
| `OMP_LAUNCH_TMUX` | `tmux` | tmux command prefix (testing hook) |
| `OMP_LAUNCH_TARGET` | the invoking pane | override the split target |
| `OMP_LAUNCH_CMD` | `omp @%s` | pane command in task mode; `%s` = draft file path |
| `OMP_LAUNCH_OMP` | `omp` | omp binary for draft mode (testing hook) |
