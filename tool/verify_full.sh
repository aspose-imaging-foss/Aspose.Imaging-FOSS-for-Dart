#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Keep generated data separate from the small, checked-in fixtures.
mkdir -p build/full/fixtures
dotnet run --project tool/reference -- build/reference.dart
cmp test/fixtures/reference.dart build/reference.dart
dotnet run --project tool/reference --no-build -- build/full/fixtures/reference.dart --full
count=$(grep -c "^  ('" build/full/fixtures/reference.dart)
if (( count < 28156 )); then
  echo "Unexpectedly small differential corpus ($count inputs)" >&2
  exit 1
fi
cp test/*.dart build/full/
for suite in reference stream file; do
  dart run "build/full/${suite}_test.dart"
done

dart compile js -O2 build/full/browser.dart -o build/full/browser.js
if [[ ${1:-} != --prepare-only ]]; then
  dart run tool/run_browser.dart firefox
  dart run tool/run_browser.dart chrome
fi
