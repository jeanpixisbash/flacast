#!/usr/bin/env bash
# flacast installer — user-level, no sudo.
set -euo pipefail

REPO="https://github.com/jeanpixisbash/flacast"
DEST="${HOME}/.local/bin"
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/flacast"

need() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "  ✗ missing dependency: $1"
    MISS=1
  else
    echo "  ✓ $1"
  fi
}

echo "flacast installer"
echo

echo "Checking dependencies:"
MISS=0
need mpv
need fzf
need kdeconnect-cli
need gdbus
need shuf
if [ "$MISS" -ne 0 ]; then
  echo
  echo "Install the missing packages with your distro's package manager, e.g.:"
  echo "  Debian/Ubuntu/Mint : sudo apt install mpv fzf kdeconnect glib2-bin coreutils"
  echo "  Fedora             : sudo dnf install mpv fzf kde-connect-tools glib2 coreutils"
  echo "  Arch               : sudo pacman -S mpv fzf kdeconnect glib2 coreutils"
  exit 1
fi

mkdir -p "$DEST"
install -m 0755 "$SRC" "$DEST/flacast"
echo
echo "Installed: $DEST/flacast"

case ":$PATH:" in
  *":$DEST:"*) ;;
  *) echo
     echo "NOTE: $DEST is not in your PATH. Add it:"
     echo "  echo 'export PATH=\"\$HOME/.local/bin:\$PATH\"' >> ~/.bashrc && source ~/.bashrc"
     ;;
esac

echo
echo "Next steps:"
echo "  1. Pair your phone with KDE Connect (app on the phone + this computer)."
echo "  2. Run:  flacast --fzf"
echo
echo "Enjoy!"
