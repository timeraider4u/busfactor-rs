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
`serve` in the container, published on a free host port. It also checks that
the image holds the licences and docs ([container](./container.md#licences)). It needs podman (or
docker, with `BUSFACTOR_CONTAINER=docker`) and Firefox, and is not part of
`check.sh`: run it when the `Containerfile`, `serve` or the git crate changes.

### What crates.io shows
Each crate's package holds only its own folder, so:

- `LICENSE` and `NOTICE` are symbolic links in each `crates/*` folder, which
  Cargo packs as files. The original tool's MIT licence asks for its notice
  to travel with copies (D16); keep the links when adding a crate.
- crates.io shows the root `README.md` for every crate and resolves `./docs/…`
  inside the crate's folder, where it doesn't exist. Start links to the
  repository's files with `/`, such as `/docs/options.md`, which works on
  GitHub and crates.io alike.

`cargo package --list -p busfactor-rs` shows what a package holds.

## Dependency updates
[Renovate](https://docs.renovatebot.com/) opens pull requests for the Rust
dependencies, the GitHub Actions and the container base images, on Monday
mornings (Vienna time), for releases at least 3 days old. `renovate.json`
holds its rules:

- Minor and patch updates are merged by GitHub's auto-merge once the
  required "Linux checks" job passes, so `check.sh` (build with the Rust of
  `rust-version` included) decides. Non-major Rust updates come as one pull
  request, and `Cargo.lock` is refreshed in another.
- Major updates wait for a review. An update that breaks the build fails the
  required check and stays open until someone fixes or closes it.
- Container base image updates, and those of the tools the `Containerfile`
  installs (an `ARG` below a `# renovate:` comment, such as cargo-3pl's), are
  never merged automatically: CI doesn't build the image, so run
  `./scripts/container-check.sh` first.

The Dependency Dashboard issue lists what is pending, and lets you start an
update before its schedule.

## Releases
A release publishes the three crates to crates.io and the container image to
`ghcr.io/timeraider4u/busfactor-rs`. `.github/workflows/release.yml` does both
when a tag `vX.Y.Z` is pushed; crates.io trusts that workflow (Trusted
Publishing), so no token is stored anywhere.

1. In a pull request, raise `version` in the root `Cargo.toml` and the
   versions of `busfactor-rs-core` and `busfactor-rs-git` in the crates that
   depend on them, then run `cargo check --workspace` to update `Cargo.lock`.
   `check.sh` builds with the Rust of `rust-version` and rehearses the
   publish.
2. Merge it, then tag the merge commit on `main` and push the tag:
   ```bash
   git switch main && git pull
   git tag -a vX.Y.Z -m "busfactor-rs X.Y.Z"
   git push origin vX.Y.Z
   ```
3. The workflow checks that the tag names the workspace version and a commit
   on `main`, then waits for approval: Actions → the Release run → Review
   deployments → `release`. It publishes the crates, then runs
   `container-check.sh` with docker and pushes the image as `X.Y.Z` and, for
   the newest tag, `latest`.
4. Create the GitHub release:
   `gh release create vX.Y.Z --title "busfactor-rs X.Y.Z" --generate-notes`,
   and add what the tool does and the install command to the notes.

A version on crates.io can't be overwritten: a mistake needs a new version,
and `cargo yank` keeps new projects off a broken one. If the release fails,
re-run its failed jobs: the publish step skips the crates whose version is
already on crates.io, so a re-run after a partial publish uploads only the
rest. If only the image push fails, Actions → Release → Run workflow with the
tag also pushes the image again without touching crates.io.
