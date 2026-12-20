# A Linux environment for building and using Rattle (https://github.com/anthropics/rattle).
# Community-made and unofficial. Rattle is a research preview: not maintained, not security audited.
#
# Rattle needs x86-64 Linux with AVX2. Building its compiler takes 4 to 6 hours on 12 cores and
# 32 GiB of memory, and about 10 GB of disk; see scripts/check-host.sh.

FROM debian:trixie-slim

ARG BAZELISK_VERSION=v1.31.0
ARG BAZELISK_SHA256=37c6c243a5a0d2cb6a16a74012c108c47ae9eb5c0455251881e66e7f393a4ce1
# The toolchain that antt/rust-toolchain.toml names at Rattle's initial release. rustup installs
# another on its own if that file changes.
ARG RUST_TOOLCHAIN=nightly-2026-08-15

# gcc and the GNU tools for Bazel and the bootstrap scripts; git and curl to fetch sources;
# python3 for Bazel's rules; sudo so that the user can add packages in a dev container.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bash build-essential ca-certificates coreutils curl git less procps python3 sudo unzip xz-utils zip \
 && rm -rf /var/lib/apt/lists/*

# Bazelisk, installed as `bazel`. It reads .bazelversion (9.3.1 at the initial release).
RUN curl -fsSLo /usr/local/bin/bazel \
      "https://github.com/bazelbuild/bazelisk/releases/download/${BAZELISK_VERSION}/bazelisk-linux-amd64" \
 && echo "${BAZELISK_SHA256}  /usr/local/bin/bazel" | sha256sum --check \
 && chmod 755 /usr/local/bin/bazel

RUN useradd --create-home --shell /bin/bash rattle \
 && echo 'rattle ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/rattle
USER rattle
WORKDIR /home/rattle
ENV PATH=/home/rattle/.cargo/bin:$PATH

# rustup, with the toolchain and the musl target that the bootstrap builds antt for.
RUN curl -fsSL https://sh.rustup.rs | sh -s -- -y --profile minimal --default-toolchain none \
 && rustup toolchain install "${RUST_TOOLCHAIN}" --profile minimal \
      --component clippy,rustfmt --target x86_64-unknown-linux-musl \
 && rustup default "${RUST_TOOLCHAIN}"

COPY --chown=rattle:rattle scripts/ /home/rattle/bin/
RUN chmod 755 /home/rattle/bin/*
ENV PATH=/home/rattle/bin:$PATH

CMD ["bash"]
