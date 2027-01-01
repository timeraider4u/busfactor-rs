#!/usr/bin/env bash
# Raises the version of the three crates, for a release
# (docs/contributing.md#releases): the workspace version in Cargo.toml, the
# versions with which the crates depend on each other, the image tag in
# docs/container.md and Cargo.lock. Prints the new version.
#
#   scripts/bump-version.sh          # the next patch version, such as 0.1.2
#   scripts/bump-version.sh 0.2.0    # the version given
set -euo pipefail

cd "$(dirname "$0")/.."
export PATH="$HOME/.cargo/bin:$PATH"

old=$(sed -n 's/^version = "\(.*\)"$/\1/p' Cargo.toml | head -n 1)
new=${1:-${old%.*}.$((${old##*.} + 1))}
if [[ ! "$new" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "bump-version: $new is not a version X.Y.Z" >&2
  exit 1
fi
re=${old//./\\.}

sed -i "s/^version = \"$re\"$/version = \"$new\"/" Cargo.toml
sed -i "s/^\(busfactor-rs-[a-z]* = { version = \)\"$re\"/\1\"$new\"/" crates/*/Cargo.toml
sed -i "s|busfactor-rs:$re\b|busfactor-rs:$new|g" docs/container.md
cargo update --workspace --quiet

if grep -rq --include=Cargo.toml "\"$re\"" Cargo.toml crates; then
  echo "bump-version: $old is still named in a Cargo.toml:" >&2
  grep -rn --include=Cargo.toml "\"$re\"" Cargo.toml crates >&2
  exit 1
fi
echo "$new"
