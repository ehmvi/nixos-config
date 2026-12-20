# Hyprland in UTM

Start from an installed ARM64 NixOS guest with the administrator account `vm` and either Plasma 6 or no desktop. The VM profile disables Plasma and keeps SDDM for Hyprland. Keep the installer’s configuration and hardware files in `/etc/nixos`. The flake imports them with `--impure` on ARM Linux to retain the boot loader, disk identifiers, keyboard settings and `system.stateVersion`.

For UTM’s QEMU backend, select an accelerated display such as `virtio-gpu-gl-pci` with the VM powered off. See [UTM’s Linux graphics notes](https://docs.getutm.app/guest-support/linux/). The guest uses a virtual GPU. Testing the Apple GPU, battery, sleep and Touch ID requires a native installation.

## First session

Save your work and log out of Plasma. Switch to a text console with Ctrl+Alt+F3 and log in as `vm`. A successful test activates the desktop for the current boot. It can write user configuration files, so use a fresh account.

```sh
nix-shell -p git --run 'git clone --depth 1 --branch feat/sommei-vm https://github.com/ehmvi/nixos-config.git'
cd nixos-config
sudo nixos-rebuild test --impure --flake .#sommei-vm
```

If the console or the old Plasma greeter remains after a successful rebuild, run `sudo systemctl restart display-manager` from the text console. This closes any active graphical session. Log into SDDM as `vm`. The session uses Hyprland with UWSM, Wayle and the St Catherine palette. Caps Lock acts as Super when the guest receives it. Try Super+Q for WezTerm, Super+Space for Rofi and Super+E for Dolphin.

Capture input with the cursor button in the UTM toolbar. When Command acts as Super, Command+S toggles the drop-down terminal. If Command+E or Command+Space has no effect, the VM also binds Option+E to Dolphin and Option+Space to Rofi.

Check the session in WezTerm.

```sh
hyprctl configerrors
hyprctl monitors
glxinfo -B
wpctl status
systemctl --failed
```

An empty configuration error list is expected. Check the output name if the wallpaper is missing. Wayle expects `Virtual-1`. A renderer containing `llvmpipe` uses software rendering.

Reboot to return to the previous boot configuration. If login fails, switch to a console with Ctrl+Alt+F3 and inspect `journalctl -b -u display-manager --no-pager` before rebooting.

Once the session works, use `just switch` from the checkout in the running test session to persist it. The VM keeps reading the original local files on subsequent rebuilds.

## Development

`just eval` evaluates the ARM system with a sample installation. On x86 Linux, `just hypr` checks the Lua configuration for both desktops with the local architecture’s Hyprland. The sample disk labels are confined to the test. The real VM target is available on ARM Linux with `--impure`.

The reusable desktop lives in `modules/profiles/macbook.nix`. A future Aurora host should supply its own generated machine configuration and Apple hardware modules. Keep the VM’s VirtIO services and local disk configuration in the VM.
