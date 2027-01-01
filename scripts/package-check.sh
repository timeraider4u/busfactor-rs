#!/usr/bin/env bash
# The checks of what crates.io gets: the workspace builds with the Rust of
# rust-version (installed with rustup when missing), and packages as
# `cargo publish --dry-run` would upload it. scripts/check.sh runs it last;
# GitHub CI (.github/workflows/ci.yml) runs it as a job of its own.
#
#   scripts/package-check.sh
set -euo pipefail

cd "$(dirname "$0")/.."
export PATH="$HOME/.cargo/bin:$PATH"
export RUSTFLAGS="-D warnings"

step() { printf '\n==> %s\n' "$*"; }

# rust-version in Cargo.toml is what crates.io tells users; stable is what
# everything else here builds with. Its own target folder keeps the two
# toolchains from rebuilding each other's artifacts.
msrv=$(sed -n 's/^rust-version = "\(.*\)"$/\1/p' Cargo.toml)
step "build with Rust $msrv (rust-version)"
rustup toolchain install "$msrv" --profile minimal --no-self-update >/dev/null
RUSTFLAGS="" CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-target}/msrv" \
  cargo "+$msrv" check --workspace --all-targets --locked
step "publish rehearsal (nothing is uploaded)"
cargo publish --workspace --dry-run --locked
