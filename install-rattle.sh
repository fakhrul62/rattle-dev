#!/bin/sh
# Installs a prebuilt Rattle compiler from https://github.com/fakhrul62/rattle-dev/releases (unofficial).
# It clones anthropics/rattle at the commit that the compiler was built from, and puts the compiler at
# rattle/build/rattle there, as rattle/BUILD.bazel asks.
#
#   curl -fsSL https://raw.githubusercontent.com/fakhrul62/rattle-dev/main/install-rattle.sh | sh
#
#   RATTLE_VERSION  a release tag, such as rattle-3237c1496 (default: the newest)
#   RATTLE_HOME     where to clone (default: ~/src/rattle)
set -eu
repo=fakhrul62/rattle-dev
home=${RATTLE_HOME:-$HOME/src/rattle}
die() { printf 'install-rattle: %s\n' "$*" >&2; exit 1; }

[ "$(uname -s)" = Linux ] && [ "$(uname -m)" = x86_64 ] || die "Rattle runs on x86-64 Linux only. Use WSL, a container or a Codespace."
grep -qw avx2 /proc/cpuinfo || die "Rattle needs a processor with AVX2"
for tool in curl git sha256sum tar; do command -v $tool > /dev/null || die "$tool is needed"; done
command -v bazel > /dev/null || printf 'Note: Rattle builds with Bazelisk installed as `bazel`; see https://bazel.build/install/bazelisk\n'

if [ -n "${RATTLE_VERSION:-}" ]; then api=https://api.github.com/repos/$repo/releases/tags/$RATTLE_VERSION
else api="https://api.github.com/repos/$repo/releases?per_page=30"; fi
url=$(curl -fsSL "$api" | grep -o '"browser_download_url": *"[^"]*/rattle-[0-9a-f]*-x86_64-linux\.tar\.gz"' | head -1 | sed 's/.*"\(https[^"]*\)"$/\1/')
[ -n "$url" ] || die "found no Rattle compiler release at $api"
file=$(basename "$url")
short=$(printf '%s' "$file" | sed 's/^rattle-\([0-9a-f]*\)-.*/\1/')

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
printf 'Downloading %s\n' "$file"
curl -fsSL -o "$work/$file" "$url"
curl -fsSL -o "$work/$file.sha256" "$url.sha256"
(cd "$work" && sha256sum -c "$file.sha256" > /dev/null 2>&1) || die "the checksum of $file does not match; nothing was installed"
tar -xzf "$work/$file" -C "$work"

if [ ! -d "$home/.git" ]; then
  mkdir -p "$(dirname "$home")"
  git clone --filter=blob:none https://github.com/anthropics/rattle "$home"
fi
git -C "$home" fetch --quiet origin
git -C "$home" checkout --quiet --detach "$short" || die "can't check out $short in $home"
install -D -m 755 "$work/${file%.tar.gz}/rattle" "$home/rattle/build/rattle"
rm -rf "$home/rattle/build/notices" && cp -r "$work/${file%.tar.gz}/notices" "$home/rattle/build/notices"

printf 'Installed the compiler for anthropics/rattle@%s at %s/rattle/build/rattle\n' "$short" "$home"
printf 'Try it:  cd %s/rattle && echo hello | bazel run //tests/programs/cat\n' "$home"
