#!/bin/sh
# Installs antt and antt-core, AnTT's checker and its slow kernel, with AnTT's standard library.
# Unofficial builds from https://github.com/fakhrul62/rattle-dev/releases, made in GitHub Actions.
#
#   curl -fsSL https://raw.githubusercontent.com/fakhrul62/rattle-dev/main/install-antt.sh | sh
#
# Options, as environment variables:
#   ANTT_VERSION   a release tag, such as antt-3237c1496 (default: the newest)
#   ANTT_PREFIX    where to install (default: ~/.local/share/antt, with links in ~/.local/bin)
#   ANTT_TARBALL   a tarball on disk to install in place of a download; its .sha256 must lie beside it
set -eu

repo=fakhrul62/rattle-dev
prefix=${ANTT_PREFIX:-$HOME/.local/share/antt}
bindir=$HOME/.local/bin

say() { printf '%s\n' "$*"; }
die() { printf 'install-antt: %s\n' "$*" >&2; exit 1; }

[ "$(uname -s)" = Linux ] && [ "$(uname -m)" = x86_64 ] ||
  die "antt runs on x86-64 Linux, and this is $(uname -s) $(uname -m). On macOS or Windows, use WSL, a container or a Codespace."
command -v sha256sum > /dev/null || die "sha256sum is needed to check the download"
command -v tar > /dev/null || die "tar is needed"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if [ -n "${ANTT_TARBALL:-}" ]; then
  cp "$ANTT_TARBALL" "$ANTT_TARBALL.sha256" "$work/"
  file=$(basename "$ANTT_TARBALL")
else
  command -v curl > /dev/null || die "curl is needed to download"
  if [ -n "${ANTT_VERSION:-}" ]; then
    api=https://api.github.com/repos/$repo/releases/tags/$ANTT_VERSION
  else
    api="https://api.github.com/repos/$repo/releases?per_page=30"
  fi
  url=$(curl -fsSL "$api" | grep -o '"browser_download_url": *"[^"]*/antt-[^"]*-x86_64-linux-musl\.tar\.gz"' | head -1 | sed 's/.*"\(https[^"]*\)"$/\1/')
  [ -n "$url" ] || die "found no antt release at $api"
  file=$(basename "$url")
  say "Downloading $file"
  curl -fsSL -o "$work/$file" "$url"
  curl -fsSL -o "$work/$file.sha256" "$url.sha256"
fi

(cd "$work" && sha256sum -c "$file.sha256" > /dev/null 2>&1) || die "the checksum of $file does not match; nothing was installed"
say "Checksum ok: $(cut -d ' ' -f 1 "$work/$file.sha256")"

tar -xzf "$work/$file" -C "$work"
dir=$work/${file%.tar.gz}
[ -x "$dir/bin/antt" ] || die "$file holds no bin/antt"

rm -rf "$prefix"
mkdir -p "$(dirname "$prefix")" "$bindir"
mv "$dir" "$prefix"
ln -sf "$prefix/bin/antt" "$bindir/antt"
ln -sf "$prefix/bin/antt-core" "$bindir/antt-core"

say "Installed $("$prefix/bin/antt" --version | head -1)"
say "  antt, antt-core: $bindir"
say "  standard library: $prefix/lib"
say
say "In a project's antt-project.json:  {\"name\": \"mine\", \"mounts\": {\"std\": \"$prefix/lib\"}}"
case ":$PATH:" in
  *":$bindir:"*) ;;
  *) say "Add $bindir to your PATH, for example in ~/.profile:  export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
esac
