# Building busfactor-rs

Needs [rustup](https://rustup.rs); `rust-toolchain.toml` selects the stable
toolchain with `rustfmt`, `clippy` and the `wasm32-unknown-unknown` target
(only for the check that the core stays free of native dependencies).
```bash
cargo build --release          # binary: target/release/busfactor-rs
```

To build the container image instead, see [container](./container.md).

## Crates
Crates live in `crates/`:

| Crate | Contents |
| --- | --- |
| `busfactor-rs-core` | the metric core: no I/O, WebAssembly-safe |
| `busfactor-rs-git` | git history extraction with gitoxide |
| `busfactor-rs-cli` | the `busfactor-rs` binary, its report and `serve` page |

Before committing a change, see [contributing](./contributing.md).
