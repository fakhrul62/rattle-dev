# rattle-dev

A ready Linux environment for building and trying [Rattle](https://github.com/anthropics/rattle), as a Docker image and a dev container (VS Code, GitHub Codespaces).

> Unofficial and community-made. Not made or endorsed by Anthropic. Rattle is a research preview: not maintained, not security audited, and not for production. Run its tests in a sandbox, since they run unverified programs.

## What you need

Rattle's README asks for these, and `check-host` checks them:

| | To build the compiler | To use a built one |
|---|---|---|
| Processor | x86-64 with AVX2 | x86-64 with AVX2 |
| Memory | 32 GiB | 16 GiB |
| Time | 4 to 6 hours on 12 cores | |
| Disk | about 10 GB (100 GB to run its tests) | about 10 GB |

Most laptops have too little memory to build it. **The easy route is a GitHub Codespace with 16 cores (64 GiB)**, below. Codespaces are billed by the hour, so check GitHub's pricing and stop it when you're done.

On Windows, keep the sources inside Docker or WSL and not on a Windows drive: some of Rattle's paths, such as `con.rs`, are reserved names there and can't be checked out.

## In a GitHub Codespace

1. Fork or open this repository on GitHub, then **Code → Codespaces → ⋯ → New with options**, and pick the **16-core** machine.
2. In its terminal:

```sh
rattle-bootstrap      # fetches anthropics/rattle into ~/src/rattle and builds the compiler (hours)
rattle-try            # proves and runs the README's first examples
```

The sources and Bazel's cache sit in volumes, so they survive a rebuild of the container.

## With Docker

```sh
git clone https://github.com/fakhrul62/rattle-dev && cd rattle-dev
docker build -t rattle-dev .

docker run -it --rm --cpus 12 --memory 32g \
  -v rattle-src:/home/rattle/src -v rattle-cache:/home/rattle/.cache \
  rattle-dev bash -c 'sudo chown rattle: ~/src ~/.cache; check-host'
```

Then run `rattle-bootstrap` the same way. On Docker Desktop, raise its memory limit under **Settings → Resources** first, since a container gets no more than that.

## What is in the image

- Debian 13 (trixie), with gcc, git, Python and the GNU tools that the bootstrap scripts need (Bash 4.4+, coreutils 8.31+)
- [Bazelisk](https://github.com/bazelbuild/bazelisk) as `bazel`, pinned by checksum. It fetches the Bazel version in Rattle's `.bazelversion` (9.3.1 at the initial release).
- rustup with `nightly-2026-08-15` and the `x86_64-unknown-linux-musl` target, which `antt/rust-toolchain.toml` and the bootstrap need. If that file changes, rustup fetches the new toolchain on its own.
- Three scripts:
  - `check-host [--use]` checks the machine against the table above.
  - `rattle-bootstrap [--force] [REF]` clones Rattle at `REF` (default `main`), runs `bootstrap.sh`, and logs with timestamps to `~/src/bootstrap-DATE.log`.
  - `rattle-try` runs the getting-started commands from Rattle's README: it proves and runs `tests/programs/cat`, runs a crate's tests, and builds `bank` without proofs.

## What has been tested

On a 4-core laptop with 16 GiB, where Docker had 7.6 GiB:

- The image builds, and `check-host` reports the memory and cores correctly, and exits 1.
- Rattle's **stage 0** builds in the image: `bootstrap/steps.sh`'s own `build_antt` compiles AnTT for musl with the pinned toolchain, passes its check of the lock file, and installs `build/cargo/release/antt`. It took 29 minutes on 4 cores, with memory peaking near 3.5 GiB in the final link.
- That `antt` checks AnTT's worked primer project (`antt check docs/primer`): 2,333 declarations admitted in 1.8 s, across 90 modules. The one file with errors is `Holes.antt`, the primer's lesson on holes, which leaves them open on purpose.
- `bazel --version` in Rattle's folder resolves its pinned Bazel.

The full bootstrap (stages 1 to 5) has **not** been run here, since it needs 32 GiB. If you run it, please open an issue with your machine, the time it took and the end of the log, and I'll add it to this list.

## License

Apache 2.0.
