# Running busfactor-rs in a container

## The published image
Every release is also an image on GitHub's registry, for x86_64 Linux:
`ghcr.io/timeraider4u/busfactor-rs:0.1.0`, and `:latest` for the newest
release. Use it in the commands below instead of building `busfactor-rs`:
```bash
podman run --rm -p 127.0.0.1:8080:8080 ghcr.io/timeraider4u/busfactor-rs:0.1.0
```

## podman or docker
The `Containerfile` builds an image with only the binary and its
[licences](#licences): no shell, no git,
no credentials. It runs `serve` as user `nonroot` on port 8080 inside the
container (`BUSFACTOR_LISTEN=0.0.0.0`, `BUSFACTOR_PORT=8080`,
`BUSFACTOR_NO_OPEN=true`) and stops on Ctrl+C or `podman stop`. It sees
repositories and output only as folders you mount, and clones URLs over
`https://` itself; a mounted repository is given as a path, since `file://`
and `ssh://` URLs would need git and ssh.
```bash
podman build -t busfactor-rs .
# Start empty and enter https URLs in the page at http://127.0.0.1:8080/
podman run --rm -p 127.0.0.1:8080:8080 busfactor-rs
# Any host port works: then open http://127.0.0.1:9000/
podman run --rm -p 127.0.0.1:9000:8080 busfactor-rs
# Mounted folders: run as yourself, so that the container can read them and
# what it writes is yours (rootless podman also needs --userns=keep-id)
podman run --rm --userns=keep-id --user "$(id -u):$(id -g)" \
    -p 127.0.0.1:8080:8080 -v path/to/repo:/repo:ro busfactor-rs serve /repo
podman run --rm --userns=keep-id --user "$(id -u):$(id -g)" \
    -v path/to/repo:/repo:ro -v ./out:/out busfactor-rs analyze -o /out /repo
```
With docker, build with `docker build -f Containerfile -t busfactor-rs .` and
run the same commands with `docker run`, without `--userns=keep-id`.
Arguments after the image replace its `serve`, so name the command
(`busfactor-rs --mode fixed serve`); `-e BUSFACTOR_MODE=fixed` works as well
(see [options](./options.md)).

Keep the `127.0.0.1:` in `-p`: without it, every machine that can reach yours
can use the server. The container prints `http://127.0.0.1:8080/` because it
cannot see which host port you published; open that one instead.

## compose
Instead of the `podman` commands above, `compose.yaml` builds the image and
runs `serve` with your settings from `.env`, like the old tool's compose setup.
It needs `podman-compose`; docker does not know its `userns_mode`.
```bash
cp .env.example .env        # once; .env is git-ignored, edit it
podman-compose up --build   # add -d to run it in the background
# Open http://127.0.0.1:8080/ and enter https:// URLs in the page
podman-compose down         # stop and remove the container
```
Or use the two scripts: `./start.sh` creates `.env` from `.env.example` if it
is missing, builds the image, prints the page's address and runs the
container in the foreground until Ctrl+C, which also removes it (`./start.sh
-d` starts it in the background); `./stop.sh` runs `podman-compose down`, for
`-d` or in case a container was left behind.

### Clones
Each URL entered in the page is cloned into a sub-folder of `./clones` (its
contents are git-ignored), which compose mounts as the server's `--clones`
folder: after a restart the server reads the clone kept there instead of
cloning again, until "Read again" in the page. The container runs as you, so
the clones are yours; delete a sub-folder to forget that clone. For that,
`compose.yaml` sets `userns_mode: "keep-id:uid=65532,gid=65532"`: 65532 is
not an id of your machine but the image's user `nonroot`, which its
distroless base image defines, and `keep-id` maps your own user, whatever its
id, onto it.

### Settings
[`.env.example`](../.env.example) lists every setting, with only the ones
compose needs enabled: `BUSFACTOR_HOST_ADDRESS` and `BUSFACTOR_HOST_PORT`
(where the page is reachable, default `127.0.0.1:8080`) and
`BUSFACTOR_HOST_CLONES` (the clones folder, default `./clones`). Enable
`BUSFACTOR_MODE`, `BUSFACTOR_METRIC`, `BUSFACTOR_X` or `BUSFACTOR_Y` to change
the page's initial settings, or `BUSFACTOR_REPO`, `BUSFACTOR_REF` and
`BUSFACTOR_DEPTH` to read a repository before the page opens, as the old
setup's `REPO_URL`, `BRANCH_NAME` and `CLONE_DEPTH` did. Listen address, port
and clones folder inside the container are fixed by `compose.yaml`. Since
`busfactor-rs` also reads `./.env`, the same file sets native runs in this
folder.

## Licences
The image holds busfactor-rs's own `LICENSE`, `NOTICE`, `README.md` and the
docs on running it (this page, [options](./options.md) and
[fixed mode](./fixed-mode.md)) in `/usr/share/doc/busfactor-rs/`, next to
the base image's `/usr/share/doc/<package>/copyright` of glibc and libgcc.
The licences of what the binary links are there too:

- `THIRD-PARTY-LICENSES.txt`: every dependency's licence and notice files as
  its crate on crates.io ships them, one after the other, written by
  [cargo-3pl](https://github.com/ankane/cargo-3pl) when the image is built.
  It starts with a summary of each crate's declared licence. It also lists
  some crates that only the tests use; crates that ship no licence file
  appear in the summary only.
- `rust/`: the Rust standard library's `COPYRIGHT-library.html` and the
  licence texts it names, from the toolchain that built the binary.

The image has no shell, so copy them out to read them:
```bash
id=$(podman create busfactor-rs)
podman cp "$id:/usr/share/doc/busfactor-rs" ./busfactor-rs-doc
podman rm "$id"
```

`./scripts/container-check.sh` checks the image ([contributing](./contributing.md#the-container-image)).
