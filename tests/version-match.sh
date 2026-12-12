#!/usr/bin/env bash
# The README's version badge should show the version in plugin.json.
# Run from the repo root.
set -euo pipefail

want=$(jq -r .version .claude-plugin/plugin.json)
badge=$(grep -m1 'img.shields.io/badge/version-' README.md || true)
if [ -z "$badge" ]; then echo "FAIL: no version badge in README.md"; exit 1; fi

alt=$(sed -n 's/.*alt="Version \([^"]*\)".*/\1/p' <<<"$badge")
url=$(sed -n 's/.*badge\/version-\([^-]*\)-.*/\1/p' <<<"$badge")

fail=0
for pair in "alt text:$alt" "URL:$url"; do
  where=${pair%%:*} got=${pair#*:}
  if [ "$got" != "$want" ]; then
    echo "FAIL: README badge $where says '${got:-nothing}', plugin.json says '$want'"
    fail=1
  fi
done
[ "$fail" = 0 ] && echo "ok: README badge matches plugin.json version $want"
exit "$fail"
