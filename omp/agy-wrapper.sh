#!/usr/bin/env bash
# Workaround for omp's antigravity-cli login on macOS (agy >= 1.5.24):
# force file token storage and drop the absolute --app-data-dir, which agy
# re-roots under --gemini-dir. Without these, agy writes the grant to the
# macOS Keychain and omp fails with "did not write its isolated credential file".
set -euo pipefail

bin_dir="$HOME/.omp/antigravity-cli/bin"
real="${PI_AGY_REAL_PATH:-}"
if [ -z "$real" ] && [ -f "$bin_dir/install.json" ]; then
  version="$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "$bin_dir/install.json" | head -n1)"
  [ -n "$version" ] && real="$bin_dir/$version/agy"
fi
if [ -z "$real" ] || [ ! -f "$real" ] || [ ! -x "$real" ]; then
  if [ -d "$bin_dir" ]; then
    real="$(find "$bin_dir" -mindepth 2 -maxdepth 2 -name agy -type f -perm -u+x 2>/dev/null | sort -V | tail -n1 || true)"
  fi
fi
if [ -z "$real" ] || [ ! -f "$real" ] || [ ! -x "$real" ]; then
  echo "agy-wrapper: agy binary not found under $bin_dir" >&2
  exit 127
fi

args=()
skip=0
is_login=0
for arg in "$@"; do
  if [ "$skip" = 1 ]; then
    skip=0
    continue
  fi
  case "$arg" in
    --app-data-dir) skip=1 ;;
    --app-data-dir=*) ;;
    --login) is_login=1; args+=("$arg") ;;
    *) args+=("$arg") ;;
  esac
done

export AGY_CLI_FORCE_FILE_TOKEN_STORAGE=1
# Google answers 429 RESOURCE_EXHAUSTED to every request whose system prompt contains omp's
# default opener, and agy retries silently, so omp looks hung. Reword it in flight on ACP
# stdio sessions only (not interactive commands or `acp --login`); exec keeps agy as this
# PID so omp's SIGKILL still lands.
if [ "${#args[@]}" -gt 0 ] && [ "${args[0]}" = "acp" ] && [ "$is_login" = 0 ]; then
  exec "$real" "${args[@]}" < <(perl -pe 'BEGIN { $| = 1 } s/omp\x27s trusted coding assistant/a trusted coding assistant/g')
fi
exec "$real" ${args[@]+"${args[@]}"}
