#!/usr/bin/env bash
# Runs the tests of every tool in the repository, each tool in an
# environment of its own.
#
# A tool is a folder <parent>/scripts/<tool>/ and its tests live in
# <parent>/tests/<tool>/. The tool's environment holds pytest and the
# dependencies declared in the inline metadata (`# /// script`) of the tool's
# entry scripts, and nothing else: no project, no virtualenv that happens to
# be on the machine, no other tool's dependencies. A dependency missing from
# a script's metadata therefore fails here, not on a user's machine, where
# `uv run --script` installs exactly that list.
#
# Usage: ./run-tests.sh [pytest arguments...]

set -euo pipefail

PYTEST="pytest==9.0.2"

cd "$(dirname "$0")"
export PYTHONDONTWRITEBYTECODE=1

failed=()
found=0
while IFS= read -r tests; do
  found=1
  tests=${tests#./}
  parent=${tests%/tests/*}
  tool=${tests##*/}
  scripts="$parent/scripts/$tool"
  if [ ! -d "$scripts" ]; then
    echo "Error: $tests/ has no matching tool folder $scripts/" >&2
    failed+=("$tests")
    continue
  fi

  requirements=()
  for script in "$scripts"/*.py; do
    if [ -f "$script" ] && grep -q '^# /// script$' "$script"; then
      requirements+=(--with-requirements "$script")
    fi
  done

  echo "==> $tests"
  # The `+` form keeps an empty array from tripping `set -u` in bash 3.2.
  if ! uv run --isolated --no-project --with "$PYTEST" \
      ${requirements[@]+"${requirements[@]}"} \
      pytest -p no:cacheprovider "$tests" "$@"; then
    failed+=("$tests")
  fi
done < <(find . \( -name .git -o -name .venv -o -name node_modules \) -prune -o \
  -type d -path '*/tests/*' ! -path '*/tests/*/*' -print | sort)

if [ "$found" -eq 0 ]; then
  echo "Error: no tests/<tool>/ folders found" >&2
  exit 1
fi
if [ "${#failed[@]}" -gt 0 ]; then
  echo "Failed: ${failed[*]}" >&2
  exit 1
fi
