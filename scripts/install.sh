#!/bin/sh
# space-cli installer
#
# Downloads the latest release binary for the current OS/architecture from
# GitHub and installs it to ~/.local/bin/space (override with SPACE_INSTALL_DIR).
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/space-org/space-cli/main/scripts/install.sh | sh
#
# Environment variables:
#   SPACE_INSTALL_DIR   Target directory (default: ~/.local/bin)
#   SPACE_VERSION       Specific version tag, e.g. "v0.1.0" (default: latest)

set -eu

REPO="space-org/space-cli"
INSTALL_DIR="${SPACE_INSTALL_DIR:-$HOME/.local/bin}"
VERSION="${SPACE_VERSION:-latest}"

info()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn()  { printf '\033[1;33m==>\033[0m %s\n' "$*" >&2; }
error() { printf '\033[1;31m==>\033[0m %s\n' "$*" >&2; exit 1; }

# --- Platform detection ------------------------------------------------------

uname_s=$(uname -s)
uname_m=$(uname -m)

case "$uname_s" in
  Darwin) os="macos" ;;
  Linux)  os="linux" ;;
  *)      error "Unsupported operating system: $uname_s. Use the Windows zip from https://github.com/$REPO/releases." ;;
esac

case "$uname_m" in
  arm64|aarch64) arch="arm64" ;;
  x86_64|amd64)  arch="x86_64" ;;
  *)             error "Unsupported architecture: $uname_m" ;;
esac

asset="space-cli-${os}-${arch}.tar.gz"

# --- Resolve download URL ----------------------------------------------------

if [ "$VERSION" = "latest" ]; then
  base_url="https://github.com/$REPO/releases/latest/download"
else
  base_url="https://github.com/$REPO/releases/download/$VERSION"
fi

tarball_url="$base_url/$asset"
checksum_url="$base_url/checksums.txt"

# --- Dependency check --------------------------------------------------------

need() {
  command -v "$1" >/dev/null 2>&1 || error "Required command '$1' not found."
}
need curl
need tar
need uname
# shasum (BSD) or sha256sum (GNU) — we'll pick whichever is available below.

# --- Download ----------------------------------------------------------------

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

info "Downloading $asset from $tarball_url"
curl -fSL --progress-bar -o "$tmp/$asset" "$tarball_url" \
  || error "Download failed. Check https://github.com/$REPO/releases for available assets."

info "Downloading checksums"
if ! curl -fsSL -o "$tmp/checksums.txt" "$checksum_url"; then
  warn "Could not fetch checksums.txt — skipping integrity check."
else
  info "Verifying SHA256"
  expected=$(grep " $asset\$" "$tmp/checksums.txt" | awk '{print $1}')
  if [ -z "$expected" ]; then
    warn "No checksum entry for $asset — skipping."
  else
    if command -v sha256sum >/dev/null 2>&1; then
      actual=$(sha256sum "$tmp/$asset" | awk '{print $1}')
    elif command -v shasum >/dev/null 2>&1; then
      actual=$(shasum -a 256 "$tmp/$asset" | awk '{print $1}')
    else
      warn "No sha256 tool found — skipping integrity check."
      actual="$expected"
    fi
    [ "$actual" = "$expected" ] || error "Checksum mismatch. Expected $expected, got $actual."
  fi
fi

# --- Install -----------------------------------------------------------------

info "Extracting archive"
tar -xzf "$tmp/$asset" -C "$tmp"

mkdir -p "$INSTALL_DIR"
mv "$tmp/space" "$INSTALL_DIR/space"
chmod +x "$INSTALL_DIR/space"

info "Installed space to $INSTALL_DIR/space"

# --- PATH hint ---------------------------------------------------------------

case ":$PATH:" in
  *":$INSTALL_DIR:"*) ;;
  *)
    warn "$INSTALL_DIR is not on your PATH."
    warn "Add this line to your shell profile (~/.zshrc, ~/.bashrc, etc.):"
    warn "  export PATH=\"$INSTALL_DIR:\$PATH\""
    ;;
esac

# --- Verify ------------------------------------------------------------------

if "$INSTALL_DIR/space" --version >/dev/null 2>&1; then
  installed_version=$("$INSTALL_DIR/space" --version)
  info "$installed_version installed successfully."
  info "Run 'space --help' to get started."
else
  error "Install finished but 'space --version' failed. Check $INSTALL_DIR/space."
fi
