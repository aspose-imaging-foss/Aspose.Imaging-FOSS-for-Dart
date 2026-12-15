#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

dart pub publish --dry-run
version=$(awk '/^version:/ {print $2}' pubspec.yaml)
archive="build/aspose_imaging_foss-$version.tar.gz"
mkdir -p build
tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner \
  -czf "$archive" pubspec.yaml README.md CHANGELOG.md LICENSE lib example

# Exercise the extracted package as an external dependency, outside this checkout.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/package"
tar -xzf "$archive" -C "$work/package"
cp "$work/package/example/example.dart" "$work/main.dart"
cat > "$work/pubspec.yaml" <<'YAML'
name: consumer
environment:
  sdk: '>=3.3.0 <4.0.0'
dependencies:
  aspose_imaging_foss:
    path: package
YAML
(
  cd "$work"
  dart pub get --offline
  dart run main.dart > actual.txt
  printf 'png 1x1\npng\n' | diff -u - actual.txt
)
echo "Verified $archive"
