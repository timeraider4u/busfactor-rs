# The busfactor-rs image: `serve` on port 8080, for podman or docker.
#
#   podman build -t busfactor-rs .
#   docker build -f Containerfile -t busfactor-rs .
#
# The runtime stage has the binary and nothing else that it would not need:
# no shell, no git, no credentials, only its licences and docs in
# /usr/share/doc/busfactor-rs. Repositories and output come in only as
# mounted folders; URLs are cloned over https by the binary itself. See
# docs/container.md for how to run it, and scripts/container-check.sh for
# its check.

# The toolchain is pinned here; rust-toolchain.toml stays out of the build
# context (.dockerignore), so rustup does not fetch another one.
FROM docker.io/library/rust:1.100.1-slim-trixie AS tools
# cargo-3pl collects the licence and notice files of the dependencies as they
# are in their crates. Renovate raises the version (renovate.json).
# renovate: datasource=crate depName=cargo-3pl
ARG CARGO_3PL_VERSION=0.2.0
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    cargo install --locked --root /tools cargo-3pl --version "$CARGO_3PL_VERSION"

FROM docker.io/library/rust:1.100.1-slim-trixie AS build
COPY --from=tools /tools/bin/cargo-3pl /usr/local/cargo/bin/
WORKDIR /src
COPY Cargo.toml Cargo.lock ./
COPY crates crates
# The binary links the dependencies and Rust's standard library: their
# licences go to /doc for the runtime stage (the toolchain's COPYRIGHT.html
# is the compiler's, which the image does not hold). The registry is a cache
# mount, so cargo 3pl runs in the same step as the build that fetched the
# crates.
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/src/target \
    cargo build --release --locked -p busfactor-rs \
    && cp target/release/busfactor-rs /busfactor-rs \
    && mkdir -p /doc/rust \
    && cargo 3pl --target "$(rustc -vV | sed -n 's/^host: //p')" \
       > /doc/THIRD-PARTY-LICENSES.txt \
    && cp -r "$(rustc --print sysroot)"/share/doc/rust/COPYRIGHT-library.html \
             "$(rustc --print sysroot)"/share/doc/rust/licenses /doc/rust/

# glibc and libgcc only, as the binary needs; runs as user nonroot (65532).
FROM gcr.io/distroless/cc-debian13:nonroot
# ghcr.io links the image to its repository through the source label.
LABEL org.opencontainers.image.source="https://github.com/timeraider4u/busfactor-rs" \
      org.opencontainers.image.description="busfactor-rs: bus factor analysis of git repositories" \
      org.opencontainers.image.licenses="MIT"
COPY --from=build /busfactor-rs /usr/local/bin/busfactor-rs
# Its own licence, notice and docs, and the licences of what it links, where
# the base image keeps those of glibc and libgcc: docs/container.md#licences.
COPY README.md LICENSE NOTICE docs/container.md docs/options.md \
     docs/fixed-mode.md /usr/share/doc/busfactor-rs/
COPY --from=build /doc/ /usr/share/doc/busfactor-rs/
# The container's own network: 0.0.0.0 there is reachable only through the
# port the host publishes, such as -p 127.0.0.1:8080:8080.
ENV BUSFACTOR_LISTEN=0.0.0.0 \
    BUSFACTOR_PORT=8080 \
    BUSFACTOR_NO_OPEN=true
# Readable by every user: docs/container.md runs the image with --user as
# the caller, who could not enter /home/nonroot, and gix reads git's
# attribute and config files below HOME.
ENV HOME=/tmp
WORKDIR /tmp
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/busfactor-rs"]
CMD ["serve"]
