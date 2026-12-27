# Arch Linux install

- `archinstall.json`: archinstall config, without a disk layout, hostname or user
- `setup.sh`: restores SSH keys from Bitwarden, clones the private `dotfiles` repo and runs its
  `setup.sh`

## Steps

1. Boot the Arch ISO and connect to Wi-Fi (`iwctl device list` shows the device):

   ```sh
   iwctl station wlan0 connect '<network>'
   ```

2. Start archinstall:

   ```sh
   archinstall --config-url https://adaspt.github.io/archinstall.json
   ```

   Set in the menu:

   - **Disk configuration**
     - **Partitioning**: best-effort default layout, `btrfs`, default subvolumes, compression.
       **Wipes the selected disk**
     - **Btrfs snapshots**: leave unset, `dotfiles` sets up Snapper
   - **Hostname**: `archlinux` if not set
   - **Authentication**: one user, as superuser

   Don't chroot at the end. `poweroff`, remove the USB and turn the PC on.

3. Log in on the text console, connect to Wi-Fi and run the setup:

   ```sh
   nmcli --ask device wifi connect '<network>'
   curl -fsSL https://adaspt.github.io/setup.sh | bash
   ```

   It asks for the Bitwarden login and the passphrase of `id_ed25519`. Safe to run again.

4. Restart, then continue with the README in `~/Projects/personal/dotfiles`.
