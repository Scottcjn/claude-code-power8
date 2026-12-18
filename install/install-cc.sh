#!/usr/bin/env bash
# Claude Code v2.1.112 (the last pure-JavaScript release) on IBM POWER ppc64le.
#
# Self-contained: downloads the official Node.js ppc64le build and the pinned
# npm tarball (both sha256-verified), installs under $HOME — no root, no npm.
# Works on POWER8 (S824, Ubuntu 20.04) and POWER9 (Talos II, Debian 13).
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/Scottcjn/claude-code-power8/main/install/install-cc.sh | bash
# or clone the repo and run:  bash install/install-cc.sh
set -euo pipefail

NODE_VERSION=22.24.0
CC_VERSION=2.1.112
NODE_SHA256=3203ee4dab9ec56bdc61b322156af7b97e0c786eff2585485fdf6fb80d6f3d6c
CC_SHA256=84379969ea53a0e5fd231a8f77debe4c7cb17dd971f4809d10d33f9aeca5de09
NODE_TARBALL="node-v${NODE_VERSION}-linux-ppc64le.tar.xz"
CC_TARBALL="claude-code-${CC_VERSION}.tgz"

ARCH=$(uname -m)
if [ "$ARCH" != "ppc64le" ]; then
  echo "Host arch is '$ARCH' — this installer is for ppc64le (POWER8/POWER9)." >&2
  echo "Big-endian ppc64 (G5-era Macs) needs a Node source build; see the README." >&2
  exit 1
fi

cd "$(dirname "$0")"

# --- fetch or verify the two artifacts ---------------------------------------
fetch() {  # fetch <url> <file> <sha256>
  local url=$1 file=$2 want=$3
  if [ ! -f "$file" ]; then
    echo "Downloading $file ..."
    curl -fL --retry 3 -o "$file" "$url"
  fi
  local got
  got=$(sha256sum "$file" | cut -d' ' -f1)
  if [ "$got" != "$want" ]; then
    echo "sha256 mismatch for $file" >&2
    echo "  want $want" >&2
    echo "  got  $got" >&2
    rm -f "$file"
    exit 1
  fi
}

fetch "https://nodejs.org/dist/v${NODE_VERSION}/${NODE_TARBALL}" \
      "$NODE_TARBALL" "$NODE_SHA256"
fetch "https://registry.npmjs.org/@anthropic-ai/claude-code/-/claude-code-${CC_VERSION}.tgz" \
      "$CC_TARBALL" "$CC_SHA256"

# --- install ------------------------------------------------------------------
mkdir -p "$HOME/opt" "$HOME/.local/opt" "$HOME/bin"

tar xJf "$NODE_TARBALL" -C "$HOME/opt"
NODE="$HOME/opt/node-v${NODE_VERSION}-linux-ppc64le/bin/node"
"$NODE" --version

DEST="$HOME/.local/opt/claude-code-${CC_VERSION}"
mkdir -p "$DEST"
tar xzf "$CC_TARBALL" -C "$DEST" --strip-components=1

cat > "$HOME/bin/claude" <<EOF
#!/usr/bin/env bash
# DISABLE_AUTOUPDATER: every release after ${CC_VERSION} is a native x64/arm64
#   binary (Bun AOT single-file executable) — there is no ppc64le build and
#   nothing updateable here.
# USE_BUILTIN_RIPGREP: the vendored rg is x64/arm64 only — use system rg.
export DISABLE_AUTOUPDATER=1 USE_BUILTIN_RIPGREP=0
exec "$NODE" "$DEST/cli.js" "\$@"
EOF
chmod +x "$HOME/bin/claude"

# --- verify --------------------------------------------------------------------
"$HOME/bin/claude" --version

# ripgrep: Grep/Glob silently degrade without it. Vendored copy is x64/arm64,
# so either use your distro's rg or the ppc64le build from this repo:
if ! command -v rg >/dev/null 2>&1; then
  echo
  echo "NOTE: ripgrep (rg) not found on PATH — Claude Code's Grep tool will degrade."
  echo "  sudo apt install ripgrep     # or your distro's equivalent"
  echo "  # or: use binaries/ripgrep-ppc64le-linux.tar.gz from this repo"
fi

echo
echo "Installed: $HOME/bin/claude  (make sure ~/bin is on PATH)"
echo "Then run 'claude' and /login to authenticate."
