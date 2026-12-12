#!/usr/bin/env bash
# Interactive bootstrap for Bazzite / Fedora Atomic / CachyOS.
#
# Usage:
#   installer=$(mktemp)
#   curl -fsSL https://raw.githubusercontent.com/newkirkjosh/dotfiles/main/install.sh -o "$installer" && bash "$installer"

set -euo pipefail

DOTFILES_REPO="newkirkjosh/dotfiles"

# ─── Colors ──────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[0;33m'; BLUE='\033[0;34m'; RESET='\033[0m'
step()    { printf "${BLUE}→${RESET} %s\n" "$1"; }
success() { printf "${GREEN}✓${RESET} %s\n" "$1"; }
warn()    { printf "${YELLOW}⚠${RESET} %s\n" "$1"; }
fail()    { printf "${RED}✗${RESET} %s\n" "$1" >&2; exit 1; }

# Prompts need terminal stdin. A piped script must stop before any package work;
# redirecting bash's own script input midway could discard unread commands.
[ -t 0 ] || fail "Interactive terminal required. Download install.sh, then run bash install.sh; do not pipe it into bash."

# ─── Distro check ────────────────────────────────────────────────────
# OS_RELEASE is a test seam; normal runs read the host file.
DISTRO_ID=$(. "${OS_RELEASE:-/etc/os-release}" && echo "$ID")
case "$DISTRO_ID" in
    bazzite|fedora|cachyos) ;;
    *) fail "Unsupported distro: $DISTRO_ID. This dotfiles repo targets Bazzite / Fedora Atomic / CachyOS." ;;
esac
step "Distro: $DISTRO_ID"

if [ "$DISTRO_ID" = cachyos ]; then
    [ "$(id -u)" -ne 0 ] || fail "Run as your regular user, not root."
    step "Installing native bootstrap tools"
    sudo pacman -Syu --needed git chezmoi flatpak
else
# ─── Flathub (user scope) ────────────────────────────────────────────
if ! flatpak remotes --user 2>/dev/null | grep -q flathub; then
    step "Adding Flathub (user scope)"
    flatpak remote-add --user --if-not-exists flathub \
        https://flathub.org/repo/flathub.flatpakrepo
fi

# ─── Homebrew (host CLI escape valve) ────────────────────────────────
if ! command -v brew >/dev/null 2>&1; then
    step "Installing Homebrew"
    NONINTERACTIVE=1 /bin/bash -c \
        "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    # shellcheck disable=SC1091
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

if ! command -v chezmoi >/dev/null 2>&1; then
    step "Installing chezmoi via brew"
    brew install chezmoi
fi

# distrobox ships with Bazzite — sanity check.
command -v distrobox >/dev/null 2>&1 || \
    warn "distrobox not found — it should ship with Bazzite. Verify your image."

fi

flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo

# ─── chezmoi init + apply ────────────────────────────────────────────
step "Initializing chezmoi from $DOTFILES_REPO"
# The source directory defaults to ~/.local/share/chezmoi. (--source-path is a
# boolean that selects targets by source path; it does not take a directory.)
chezmoi init --apply "$DOTFILES_REPO"

success "Bootstrap complete."
echo
if [ "$DISTRO_ID" = cachyos ]; then
    echo "Next: sign in to 1Password, enable its SSH agent, then re-run chezmoi apply."
    echo "See docs/CACHYOS.md in the dotfiles source for migration and verification."
else
    echo "Next: reboot for 1Password, enable its SSH agent, and open Ghostty in arch-dev."
fi
