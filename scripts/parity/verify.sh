#!/usr/bin/env bash
# Build this config the way nixos-config does, then probe the built nvim for LazyVim parity.
# usage: scripts/parity/verify.sh [results.tsv]
set -euo pipefail

repo=$(cd "$(dirname "$0")/../.." && pwd)
nixos=${NIXOS_CONFIG:-$HOME/nixos-config}
host=${NIXNAME:-vm-aarch64-prl}
results=${1:-${TMPDIR:-/tmp}/cipher-parity.tsv}

nvim_pkg=$(cd "$nixos" && nix build ".#nixosConfigurations.$host.pkgs.nixvim" \
  --override-input nixvim "git+file://$repo" --no-write-lock-file --no-link --print-out-paths)

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/proj" "$work/state" "$work/data" "$work/cache"
git -C "$work/proj" init -q
printf 'module probe\n\ngo 1.22\n' >"$work/proj/go.mod"
printf 'package main\n\nfunc main() {}\n' >"$work/proj/main.go"
printf 'plain notes\n' >"$work/proj/notes.txt"
mkdir -p "$work/proj/svc"
printf 'module probe/svc\n\ngo 1.22\n' >"$work/proj/svc/go.mod"
printf 'package main\n\nfunc main() {}\n' >"$work/proj/svc/main.go"

status=0
# claudecode.nvim writes its IDE lock file under CLAUDE_CONFIG_DIR when it loads.
(cd "$work" && XDG_STATE_HOME="$work/state" XDG_DATA_HOME="$work/data" XDG_CACHE_HOME="$work/cache" \
  CLAUDE_CONFIG_DIR="$work/claude" \
  PARITY_DIR="$repo/scripts/parity" PARITY_WORK="$work" PARITY_OUT="$results" \
  timeout 180 "$nvim_pkg/bin/nvim" --headless -c "luafile $repo/scripts/parity/probe.lua") || status=$?

echo "nvim: $nvim_pkg"
echo "results: $results"
if [ -f "$results" ]; then
  awk -F'\t' 'NR > 1 && ($3 == "FAIL" || $3 == "INCONCLUSIVE") { printf "%-13s %-15s %s  [%s]\n", $3, $1, $2, substr($4, 1, 110) }' "$results"
fi
exit "$status"
