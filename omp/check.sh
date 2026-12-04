#!/usr/bin/env bash
# check.sh — consistency checks for this harness. Run before committing;
# wired as a pre-commit hook in .pre-commit-config.yaml.
#
# Every check maps to a failure this repo has actually had: a launcher knob
# missing from one of its two documentation sites, a setting omp silently
# ignores, malformed JSON, and rules or skills added without re-running
# install.sh.
#
# Env: PI_CODING_AGENT_DIR — agent directory to inspect (default ~/.omp/agent,
#      as in install.sh)
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AGENT="${PI_CODING_AGENT_DIR:-$HOME/.omp/agent}"
fail=0
bad() { printf 'FAIL: %s\n' "$*"; fail=1; }

# shell syntax
for s in "$REPO"/omp/*.sh; do
  bash -n "$s" >/dev/null || bad "syntax: ${s#"$REPO"/}"
done

# lint with the shellcheck binary when available, without adding a dependency:
# PATH first, then uvx
sc=()
if command -v shellcheck >/dev/null 2>&1; then
  sc=(shellcheck)
elif command -v uvx >/dev/null 2>&1; then
  sc=(uvx --from shellcheck-py shellcheck)
fi
if [ ${#sc[@]} -gt 0 ]; then
  "${sc[@]}" --severity=warning "$REPO"/omp/*.sh || bad "shellcheck findings"
fi

# every launcher knob appears in --help and in the README table
help_text="$("$REPO/omp/launch.sh" --help)"
for k in $(grep -o 'OMP_LAUNCH_[A-Z]*' "$REPO/omp/launch.sh" | sort -u); do
  case "$help_text" in
    *"$k"*) ;;
    *) bad "launch.sh --help omits $k" ;;
  esac
  grep -q "$k" "$REPO/README.md" || bad "README.md omits $k"
done

# launcher: both modes open a pane for each split, on a private tmux server
if command -v tmux >/dev/null 2>&1; then
  srv="check-$$"
  tmux_() { tmux -L "$srv" -f /dev/null "$@"; }
  drafts="$(printf '%s\n' /tmp/omp-draft.*)"
  if tmux_ new-session -d -s check 'sleep 60' 2>/dev/null; then
    pane="$(tmux_ list-panes -t check -F '#{pane_id}')"
    for mode in h v; do
      TMUX=x TMUX_PANE="$pane" OMP_LAUNCH_TMUX="tmux -L $srv -f /dev/null" \
        OMP_LAUNCH_SPLIT="$mode" OMP_LAUNCH_CMD='sleep 60 # %s' OMP_LAUNCH_OMP='sleep 60' \
        OMP_LAUNCH_DELAY=0 "$REPO/omp/launch.sh" --task check </dev/null >/dev/null 2>&1 \
        || bad "launch.sh $mode task failed"
      TMUX=x TMUX_PANE="$pane" OMP_LAUNCH_TMUX="tmux -L $srv -f /dev/null" \
        OMP_LAUNCH_SPLIT="$mode" OMP_LAUNCH_CMD='sleep 60 # %s' OMP_LAUNCH_OMP='sleep 60' \
        OMP_LAUNCH_DELAY=0 "$REPO/omp/launch.sh" --file /dev/null </dev/null >/dev/null 2>&1 \
        || bad "launch.sh $mode draft failed"
    done
    tmux_ kill-server 2>/dev/null
    for f in /tmp/omp-draft.*; do
      case "$drafts" in *"$f"*) ;; *) rm -f "$f" ;; esac
    done
  fi
fi

# config.yml only sets settings this omp version knows
if command -v omp >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
  python3 - "$REPO/omp/agent/config.yml" <<'PY' || bad "config.yml has keys omp does not accept"
import json, re, subprocess, sys

schema = set(json.loads(subprocess.run(
    ["omp", "config", "list", "--json"], capture_output=True, text=True).stdout))

def known(key):
    return any(key == s or s.startswith(key + ".") or key.startswith(s + ".") for s in schema)

path, unknown = [], []
for line in open(sys.argv[1]):
    body = line.strip()
    if not body or body.startswith("#") or body.startswith("- "):
        continue
    m = re.match(r"^([A-Za-z_][\w.-]*):", body)
    if not m:
        continue
    path = path[: (len(line) - len(line.lstrip())) // 2] + [m.group(1)]
    key = ".".join(path)
    if not known(key):
        unknown.append(key)
for key in unknown:
    print("  unknown setting:", key)
sys.exit(1 if unknown else 0)
PY
fi

# lsp.json parses and every server declares root markers
if command -v python3 >/dev/null 2>&1; then
  python3 - "$REPO/omp/agent/lsp.json" <<'PY' || bad "lsp.json is not usable"
import json, sys

for name, cfg in json.load(open(sys.argv[1]))["servers"].items():
    if not cfg.get("rootMarkers"):
        print(f"  {name}: no rootMarkers")
        sys.exit(1)
PY
fi

# top-level files and skill/rule/command/theme dirs are linked from this repo
for f in config.yml AGENTS.md RULES.md models.yml lsp.json; do
  [ -e "$REPO/omp/agent/$f" ] || continue
  [ "$(readlink "$AGENT/$f" 2>/dev/null)" = "$REPO/omp/agent/$f" ] \
    || bad "not linked: $f (run omp/install.sh)"
done
for d in rules commands skills themes; do
  for f in "$REPO/omp/agent/$d"/*; do
    [ -e "$f" ] || continue
    [ "$(readlink "$AGENT/$d/$(basename "$f")" 2>/dev/null)" = "$f" ] \
      || bad "not linked: $d/$(basename "$f") (run omp/install.sh)"
  done
done

[ "$fail" -eq 0 ] || { printf 'harness checks failed\n'; exit 1; }
printf 'harness checks passed\n'
