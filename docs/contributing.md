# Contributing

[Build](./building.md) first. `main` takes changes only by pull request, once
CI's jobs "Linux checks", "Rust-version and packaging" and "Container image"
passed.

## Checks
```bash
./scripts/check.sh             # fmt, clippy, tests, wasm32 build of the core, package-check.sh, serve in Firefox
./scripts/package-check.sh     # build with the Rust of rust-version, publish rehearsal
```

Run `./scripts/check.sh` before every commit; it also needs
[cargo-deny](https://github.com/EmbarkStudios/cargo-deny)
(`cargo install --locked cargo-deny`, rules in `deny.toml`). GitHub CI runs
the same scripts on every pull request and push to `main`, as parallel jobs:
`check.sh` without `package-check.sh`, `package-check.sh`, and
[`container-check.sh`](#the-container-image), plus a coverage job that
reports to Codecov. New checks go into these scripts, not into the workflow.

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
CI runs it with docker as the job "Container image".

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
  required checks pass, so `check.sh` (build with the Rust of
  `rust-version` included) and `container-check.sh` decide. Non-major Rust updates come as one pull
  request, and `Cargo.lock` is refreshed in another.
- Major updates wait for a review. An update that breaks the build fails the
  required check and stays open until someone fixes or closes it.
- The container base images and the tools the `Containerfile` installs (an
  `ARG` below a `# renovate:` comment, such as cargo-3pl's) are updated the
  same way.

The Dependency Dashboard issue lists what is pending, and lets you start an
update before its schedule.

## Releases
A release publishes the three crates to crates.io, the container image to
`ghcr.io/timeraider4u/busfactor-rs` and a GitHub release. It needs nobody:

1. On the 1st of each month, `.github/workflows/monthly-release.yml` checks
   whether `main` has commits since the newest `v*` tag. If so, it raises the
   patch version with `scripts/bump-version.sh` (the workspace version, the
   versions with which the crates depend on each other, the image tag in
   [container](./container.md) and `Cargo.lock`) and opens a pull request
   "Release X.Y.Z" listing those commits, with auto-merge on. GitHub merges it
   once the required checks pass; a failing one stays open until someone fixes
   or closes it. To release sooner: Actions → Monthly release → Run workflow.
2. `.github/workflows/tag-release.yml` tags a commit on `main` that raises the
   version to one without a tag, and pushes the tag `vX.Y.Z`.
3. The tag starts `.github/workflows/release.yml`. It checks that the tag
   names the workspace version and a commit on `main`, publishes the crates
   (crates.io trusts this workflow in the environment `release`: Trusted
   Publishing, no stored token), runs `container-check.sh` with docker,
   pushes the image as `X.Y.Z` and, for the newest tag, `latest`, and creates
   the GitHub release with generated notes.

For another version, such as a minor one, run `scripts/bump-version.sh 0.2.0`
in a pull request and merge it: steps 2 and 3 follow.

Pull requests and tags made with a workflow's own `GITHUB_TOKEN` start no
other workflow, so steps 1 and 2 act as the GitHub App *busfactor-rs
release*, installed on this repository only with the permissions Contents
and Pull requests (read and write). Its client ID is the Actions variable
`RELEASE_APP_CLIENT_ID`, its private key the Actions secret
`RELEASE_APP_PRIVATE_KEY`; neither expires. Should the key leak, generate a
new one in the App's settings, replace the secret and delete the old key.

A version on crates.io can't be overwritten: a mistake needs a new version,
and `cargo yank` keeps new projects off a broken one. If the release fails,
re-run its failed jobs: the publish step skips the crates whose version is
already on crates.io, so a re-run after a partial publish uploads only the
rest. If only the image push fails, Actions → Release → Run workflow with the
tag also pushes the image again without touching crates.io.
