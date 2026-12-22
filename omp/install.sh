#!/usr/bin/env bash
# Install/sync the omp harness dotfiles into this machine.
# Idempotent: safe to re-run. Existing real files are backed up once to *.pre-dotfiles.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AGENT="${PI_CODING_AGENT_DIR:-$HOME/.omp/agent}"

link() { # link <target> <linkpath>
  local target="$1" path="$2"
  mkdir -p "$(dirname "$path")"
  if [ -e "$path" ] && [ ! -L "$path" ]; then
    [ ! -e "$path.pre-dotfiles" ] || { echo "install.sh: $path.pre-dotfiles exists; move it away first" >&2; exit 1; }
    mv "$path" "$path.pre-dotfiles"
    echo "moved $path -> $path.pre-dotfiles"
  fi
  ln -sfn "$target" "$path"
}

# --- config files (symlinked: edits via `omp config set` land in the repo) ---
link "$REPO/omp/agent/config.yml" "$AGENT/config.yml"
link "$REPO/omp/agent/AGENTS.md"  "$AGENT/AGENTS.md"
link "$REPO/omp/agent/RULES.md"   "$AGENT/RULES.md"
link "$REPO/omp/agent/models.yml" "$AGENT/models.yml"
link "$REPO/omp/agent/lsp.json" "$AGENT/lsp.json"
for d in skills rules commands themes extensions; do
  for s in "$REPO/omp/agent/$d"/*; do
    [ -e "$s" ] || continue
    link "$s" "$AGENT/$d/$(basename "$s")"
  done
  # drop links into the repo whose repo entry is gone
  for s in "$AGENT/$d"/*; do
    [ -L "$s" ] || continue
    case "$(readlink "$s")" in
      "$REPO"/*) [ -e "$s" ] || { rm -f "$s"; echo "removed stale $d link $s"; } ;;
    esac
  done
done
# warn about skills/rules not mirrored from the repo (machine-local drift)
drift() { # drift <dir>: warn about entries not mirrored from the repo
  for e in "$1"/*; do
    [ -e "$e" ] || continue
    b="$(basename "$e")"
    if [ -L "$e" ]; then
      case "$(readlink "$e")" in
        "$REPO"/*) ;;
        *) echo "WARN: $e is a symlink outside the dotfiles repo";;
      esac
    elif [ "${b##*.}" != "pre-dotfiles" ]; then
      echo "WARN: $e is machine-local (not a repo symlink)"
    fi
  done
}
for d in skills rules commands extensions; do drift "$AGENT/$d"; done
# marketplace plugins live in ~/.omp/plugins (machine-local): re-add ponytail and asd-ste100 on a fresh machine
if command -v omp >/dev/null 2>&1; then
  plugins="$(omp plugin list)"
  [[ "$(omp plugin marketplace list)" == *DietrichGebert/ponytail* ]] || omp plugin marketplace add DietrichGebert/ponytail
  # ponytail lists as its npm runtime package or as the marketplace entry; either is installed
  [[ "$plugins" == *@dietrichgebert/ponytail* || "$plugins" == *ponytail@ponytail* ]] || omp plugin install ponytail@ponytail
  [[ "$(omp plugin marketplace list)" == *danyuchn/asd-ste100-skill* ]] || omp plugin marketplace add danyuchn/asd-ste100-skill
  [[ "$plugins" == *asd-ste100@asd-ste100-skill* ]] || omp plugin install asd-ste100@asd-ste100-skill
fi
# commit-time checks run through pre-commit; wire the hook once it is installed
if command -v pre-commit >/dev/null 2>&1; then
  (cd "$REPO" && pre-commit install >/dev/null)
else
  echo "WARN: pre-commit not found; the commit check is not installed"
fi
echo "harness installed from $REPO"
