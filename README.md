# busfactor-rs

[![CI](https://github.com/timeraider4u/busfactor-rs/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/timeraider4u/busfactor-rs/actions/workflows/ci.yml?query=branch%3Amain)
[![Coverage](https://codecov.io/gh/timeraider4u/busfactor-rs/branch/main/graph/badge.svg)](https://codecov.io/gh/timeraider4u/busfactor-rs)
[![Licence: MIT](https://img.shields.io/badge/licence-MIT-blue)](/LICENSE)
[![Rust 1.88+](https://img.shields.io/badge/rust-1.88%2B-orange)](https://www.rust-lang.org)
[![unsafe forbidden](https://img.shields.io/badge/unsafe-forbidden-success)](https://github.com/rust-secure-code/safety-dance)

Rust rewrite of the [Bus Factor Analyzer](https://github.com/SOM-Research/busfactor):
measures how knowledge is spread over a git repository's developers, per
file, directory and extension, and how few people would have to leave before
a part of the code has no expert left (the bus factor).

It needs no Python 2.7 GUI, no Gitana and no MySQL: it reads the git history
directly with gitoxide, from a local path or a clone of a URL, and writes the
old tool's JSON files plus one self-contained `report.html`. `serve` shows the
same report live in the browser. By default its numbers match the old tool's
exactly; `--mode fixed` corrects the old tool's quirks.

![busfactor-rs serve in the browser](/docs/busfactor-rs.png)

`busfactor-rs serve` analyzing https://github.com/SOM-Research/busfactor:
each developer's share of the knowledge, and one square per branch,
directory, file and extension (red: bus factor 1, orange: 2, green: 3 or
more).

## Quick start
With Docker or podman, no Rust needed:
```bash
docker run --rm -p 127.0.0.1:8080:8080 ghcr.io/timeraider4u/busfactor-rs:latest
# then open http://127.0.0.1:8080/
```

With Rust, from crates.io:
```bash
cargo install busfactor-rs --locked
busfactor-rs serve     # opens the page in the browser
```

Then enter the URL of a git repository in the page. The container sees only
folders you mount, so for local repositories see [container](/docs/container.md);
to write reports to files, see [commands and options](/docs/options.md).

## Documentation
- [Building](/docs/building.md): toolchain, build, crates
- [Commands and options](/docs/options.md): every command, option,
  environment variable and `.env`, and how `serve` behaves
- [Container](/docs/container.md): the image with podman or docker, and
  compose
- [Contributing](/docs/contributing.md): checks, CI, parity baselines
- [Fixed mode](/docs/fixed-mode.md): what `--mode fixed` corrects
- [Performance](/docs/performance.md): busfactor-rs against the old podman
  pipeline
- [The old busfactor tool](/docs/old-tool.md): what busfactor-rs replaces,
  and its sources
- [Migration plan](/docs/migration-plan.md): how the rewrite was planned and
  validated
