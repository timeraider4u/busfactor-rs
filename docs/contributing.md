# Contributing

[Build](./building.md) first. `main` takes changes only by pull request, once
the "Linux checks" job passed.

## Checks
```bash
./scripts/check.sh             # fmt, clippy, tests, wasm32 build of the core, serve in Firefox
```

Run `./scripts/check.sh` before every commit; it also needs
[cargo-deny](https://github.com/EmbarkStudios/cargo-deny)
(`cargo install --locked cargo-deny`, rules in `deny.toml`). GitHub CI runs
the same script on every pull request and push to `main`, plus a coverage job
that reports to Codecov. New checks go into `check.sh`, not into the workflow.

### Parity baselines
The parity tests also compare against the git-ignored baselines in
`baselines/`: `runs/`, copied from the output of the [old tool's podman
setup](./old-tool.md) so that a new podman run cannot overwrite them, and
`repos/`, made by `scripts/baseline-repos.sh`. Missing ones are skipped and
listed at the end of `check.sh`; `BUSFACTOR_REQUIRE_BASELINES=1
./scripts/check.sh` fails on them instead.

### The page of `serve` in Firefox
The last step of `check.sh` uses headless Firefox: the page of `serve`,
stepping through all modes and metrics with its own controls, must show the
bus factor and file count that `compute` writes, for pytest at depth 500
(this repository without the pytest mirror): once from a history file, and
once entered in the page's form, where the second request must come from the
server's cache. It is skipped, and listed, without Firefox. For other
repositories:
```bash
busfactor-rs export --history django.json.gz path/to/django.git
./scripts/serve-check.sh django.json.gz
```

### The container image
`./scripts/container-check.sh` checks the [container image](./container.md):
it builds it, compares what `analyze` writes in the container with the native
output for this repository in both modes, and runs `serve-check.sh` against
`serve` in the container, published on a free host port. It needs podman (or
docker, with `BUSFACTOR_CONTAINER=docker`) and Firefox, and is not part of
`check.sh`: run it when the `Containerfile`, `serve` or the git crate changes.
