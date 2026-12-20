# rattle-dev

A ready Linux environment for building and trying [Rattle](https://github.com/anthropics/rattle), as a Docker image and a dev container (VS Code, GitHub Codespaces).

> Unofficial and community-made. Not made or endorsed by Anthropic. Rattle is a research preview: not maintained, not security audited, and not for production. Run its tests in a sandbox, since they run unverified programs.

## Just want to use it?

You don't have to build anything to try AnTT, Rattle's proof assistant:

```sh
curl -fsSL https://raw.githubusercontent.com/fakhrul62/rattle-dev/main/install-antt.sh | sh
```

That installs `antt`, `antt-core` (AnTT's slow, separately proved kernel) and AnTT's standard library, from a
[release](https://github.com/fakhrul62/rattle-dev/releases) that GitHub Actions built in public from a pinned
commit of anthropics/rattle. It checks the SHA-256 before it installs anything, and
`gh attestation verify FILE -R fakhrul62/rattle-dev` proves which workflow run built a download. The binaries are
static, for any x86-64 Linux, and work in WSL. With them, [rattle-vscode](https://github.com/fakhrul62/rattle-vscode)
shows AnTT's errors and goals as you type.

When a prebuilt **compiler** is on the releases page, `install-rattle.sh` puts it in a checkout of the matching
commit, the way `rattle/BUILD.bazel` asks ("Download build/rattle first, or run ./bootstrap.sh"):

```sh
curl -fsSL https://raw.githubusercontent.com/fakhrul62/rattle-dev/main/install-rattle.sh | sh
```

## What you need to build it

Rattle's README asks for these, and `check-host` checks them:

| | To build the compiler | To use a built one |
|---|---|---|
| Processor | x86-64 with AVX2 | x86-64 with AVX2 |
| Memory | 32 GiB | 16 GiB |
| Time | 4 to 6 hours on 12 cores | |
| Disk | about 10 GB (100 GB to run its tests) | about 10 GB |

Most laptops have too little memory to build it. Two routes need no machine of your own:

- **For free, on GitHub Actions** ([below](#for-free-on-github-actions)): slow (about a day) but costs nothing on a public repository.
- **In a GitHub Codespace with 16 cores (64 GiB)**: done in an afternoon, but billed by the hour beyond the free allowance, so check GitHub's pricing and stop it when you're done.

On Windows, keep the sources inside Docker or WSL and not on a Windows drive: some of Rattle's paths, such as `con.rs`, are reserved names there and can't be checked out.

## For free, on GitHub Actions

GitHub's free runners have 4 cores and 16 GB and stop after six hours, which is too little for the bootstrap in one
go. The **compiler** workflow runs it as a chain of up to ten legs instead. `rattle-stages` runs `bootstrap.sh`'s own
steps one stage at a time; each leg saves the build folder, and the next one picks up from it. Stage 1, the
longest, continues from where it stopped, as Rattle's `stage0.sh` is built to do. When stages 4 and 5 match byte for byte, the
last job proves and runs `tests/programs/cat` with the new compiler in a fresh checkout. Then it publishes the
compiler with a build provenance attestation.

To run it: fork this repository (public forks get free minutes), open **Actions → compiler → Run workflow**, and
come back in a day. The saved state stays inside that run, and nothing but the compiler is published.

## In a GitHub Codespace

1. Fork or open this repository on GitHub, then **Code → Codespaces → ⋯ → New with options**, and pick the **16-core** machine.
2. In its terminal:

```sh
rattle-bootstrap      # fetches anthropics/rattle into ~/src/rattle and builds the compiler (hours)
rattle-try            # proves and runs the README's first examples
```

The sources and Bazel's cache sit in volumes, so they survive a rebuild of the container.

### Share the compiler you built

One bootstrap can save everyone else the hours. In the same Codespace:

```sh
rattle-release --dry-run   # packs build/rattle with the notices it must carry, and shows the release notes
rattle-release             # publishes it as a release of your fork
```

It refuses unless the bootstrap's log says that stages 4 and 5 matched and shows the same SHA-256. Since those
two builds must be equal byte for byte, anyone who bootstraps the same commit can check the published sum.
It publishes no proof cache, as Rattle's README asks: *a check does not defend against forged caches*.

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
- These scripts:
  - `check-host [--use]` checks the machine against the table above.
  - `rattle-bootstrap [--force] [REF]` clones Rattle at `REF` (default `main`), runs `bootstrap.sh`, and logs with timestamps to `~/src/bootstrap-DATE.log`.
  - `rattle-try` runs the getting-started commands from Rattle's README: it proves and runs `tests/programs/cat`, runs a crate's tests, and builds `bank` without proofs.
  - `rattle-release [--dry-run]` publishes a compiler that `rattle-bootstrap` built, as above.
  - `rattle-stages CHECKOUT` runs the bootstrap a stage at a time and can be stopped and restarted, as the compiler workflow does.
  - `build-antt CHECKOUT` and `package-antt CHECKOUT OUTDIR` build and pack antt as the release workflow does.

## What has been tested

On a 4-core laptop with 16 GiB, where Docker had 7.6 GiB:

- The image builds, and `check-host` reports the memory and cores correctly, and exits 1.
- Rattle's **stage 0** builds in the image: `bootstrap/steps.sh`'s own `build_antt` compiles AnTT for musl with the pinned toolchain, passes its check of the lock file, and installs `build/cargo/release/antt`. It took 29 minutes on 4 cores, with memory peaking near 3.5 GiB in the final link.
- That `antt` checks AnTT's worked primer project (`antt check docs/primer`): 2,333 declarations admitted in 1.8 s, across 90 modules. The one file with errors is `Holes.antt`, the primer's lesson on holes, which leaves them open on purpose.
- `bazel --version` in Rattle's folder resolves its pinned Bazel.
- `install-antt.sh` installs the package on clean Debian 13, Ubuntu 22.04 and Alpine, each of which then checks
  proofs with it, and it refuses a tarball whose checksum doesn't match.
- `rattle-release --dry-run`, with a stand-in for the compiler, packs the release and collects its notices.
  Rattle's own `notices.sh` fails today because `serde_core` 1.0.229 has been yanked from crates.io since the
  release; `rattle-release` then reruns it from antt's lock file, which Cargo accepts for a yanked version.

- `rattle-stages` runs stage 0, then starts stage 1, which checks the backend's proof (7 declarations admitted, 0
  rejected) and begins parsing. Stopped by a timeout and started again, it reuses the proof from antt's cache and
  goes on with the next batch instead of starting over.

The full bootstrap (stages 1 to 5) has **not** been run here, since it needs 32 GiB. If you run it, please open an issue with your machine, the time it took and the end of the log, and I'll add it to this list.

## License

Apache 2.0.
