#!/usr/bin/env bash
# Run it after archinstall, from the text login, as your normal user:
#   curl -fsSL https://adaspt.github.io/setup.sh | bash
# Restores the SSH keys from Bitwarden, clones the private dotfiles repo with them, and runs its
# setup.sh, which does the rest. Safe to run again any time.
#
# Each private key is the text of a secure note in Bitwarden, named like the key's file.
set -euo pipefail

REPO=git@github.com:adaspt/dotfiles.git
REPO_DIR="$HOME/Projects/personal/dotfiles"
KEYS=(id_ed25519 id_rsa_azdo)

# From https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints
GITHUB_HOST_KEY="github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl"

die() { echo "$*" >&2; exit 1; }

# Inside main, so bash reads the whole script from the pipe before running any of it
main() {
    [[ $EUID -ne 0 ]] || die "Run this as your normal user, not root."

    restore_keys
    trust_github

    if [[ ! -d "$REPO_DIR/.git" ]]; then
        echo "==> Cloning the dotfiles: enter the passphrase of id_ed25519"
        git clone "$REPO" "$REPO_DIR"
    fi
    exec "$REPO_DIR/setup.sh"
}

# Leaves keys that are already there alone
restore_keys() {
    local key missing=()
    for key in "${KEYS[@]}"; do
        [[ -f "$HOME/.ssh/$key" && -f "$HOME/.ssh/$key.pub" ]] || missing+=("$key")
    done
    [[ ${#missing[@]} -gt 0 ]] || return 0

    echo "==> Installing the Bitwarden CLI"
    sudo pacman -S --needed --noconfirm bitwarden-cli

    if bw login --check &>/dev/null; then
        echo "==> Restoring SSH keys: unlock Bitwarden"
        BW_SESSION=$(bw unlock --raw)
    else
        echo "==> Restoring SSH keys: log in to Bitwarden"
        BW_SESSION=$(bw login --raw)
    fi
    [[ -n $BW_SESSION ]] || die "Couldn't open the Bitwarden vault."
    export BW_SESSION
    # Unlocking doesn't fetch what changed since the last sync
    bw sync >/dev/null

    install -d -m 700 "$HOME/.ssh"
    for key in "${missing[@]}"; do
        restore_key "$key"
    done

    # Still logged in, so bw unlock is enough to use it later
    bw lock >/dev/null
    unset BW_SESSION
}

# restore_key NAME: saves the private key from Bitwarden, and the public key, which is inside the
# private one, readable without the passphrase
restore_key() {
    local file="$HOME/.ssh/$1" private public
    private=$(bw get notes "$1") || die "Can't get the note $1 from Bitwarden."
    install -m 600 /dev/stdin "$file" <<<"$private"
    public=$(ssh-keygen -e -f "$file" | ssh-keygen -i -f /dev/stdin) ||
        die "The note $1 isn't a valid private key."
    echo "$public" > "$file.pub"
}

# So the clone doesn't ask whether to trust it
trust_github() {
    local file="$HOME/.ssh/known_hosts"
    ssh-keygen -F github.com -f "$file" >/dev/null 2>&1 || echo "$GITHUB_HOST_KEY" >> "$file"
}

# Piped from curl, stdin is this script, so main gets the terminal instead
main "$@" < /dev/tty
