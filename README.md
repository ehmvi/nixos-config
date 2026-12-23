# nixos-config

> [!NOTE]
> This GitHub repository is a mirror of a self-hosted [Forgejo](https://forgejo.org) instance and may lag behind. It is a personal configuration tailored to specific hardware and is not intended to work out of the box.

A single Nix flake managing one NixOS desktop and one macOS (`nix-darwin`) laptop, with native dotfiles symlinked from `config/` via [hjem](https://github.com/feel-co/hjem).

## Hosts

| Host | Hardware | Platform | GPU | Role |
|---|---|---|---|---|
| `games` | i7-13700KF, ASUS TUF H770-Pro | NixOS (`x86_64-linux`) | NVIDIA RTX 4070 | Desktop, gaming (dual-boot Windows) |
| `sommei` | MacBook Pro M1 Pro | `nix-darwin` (`aarch64-darwin`) | Apple Silicon | Multimedia daily driver |

## Architecture

```
.
├── flake.nix         # Flake inputs, dev shell, and host definitions
├── theme.nix         # Single-source color palettes (ramiel, ramiel-orange, st-catherine, blood, copland, herbanium, lesende)
├── justfile          # Build, switch, lint, health check, and update tasks
├── hosts/            # Per-machine entry points (games, sommei)
├── modules/
│   ├── shared/       # Nix settings and sops-nix wiring shared across OSes
│   ├── core/         # Base NixOS system: boot, networking, zram, users, locale
│   ├── desktop/      # Hyprland, SDDM, Wayle, audio, fonts, theming, hjem links
│   ├── hardware/     # NVIDIA, Bluetooth, CoolerControl, SMART alerts
│   └── programs/     # CLI, GUI apps, gaming, Spicetify, Sunshine, Ollama, Godot
├── pkgs/             # Custom packages and scripts outside nixpkgs
├── config/           # Native dotfiles linked into $HOME by hjem
└── docs/             # Operational guides and notes
```

**Design choices:**

- **Opt-in modules** — Each host imports only what it needs. Shared modules set defaults with `lib.mkDefault` so hosts override cleanly without `lib.mkForce`.
- **Symlink-only dotfiles** — `hjem` links plain config files from `config/` directly into place instead of wrapping them in Home Manager modules.
- **Unified theming** — `theme.nix` defines per-host palettes (`st-catherine` on `games`, light `lesende` on `sommei`) and renders templated dotfiles at build time. When a variant is dynamic (`ramiel`), `matugen` handles runtime wallpaper colors for Hyprland, Rofi, Wayle, and Vesktop.

## Stack

- **NixOS (`games`)**: SDDM → Hyprland (Lua config), Wayle bar, Rofi, WezTerm, Nushell + Starship, PipeWire, Tailscale + Mullvad, zram swap. It adds Steam/Proton-GE, Sunshine (streaming to `sommei`), Spicetify, CoolerControl, and Ollama.
- **macOS (`sommei`)**: `nix-darwin` for system preferences, `nix-homebrew` for GUI casks, Fish + Starship, Kitty, and a Nix-managed Godot 4.5 + Android SDK toolchain.
- **Secrets**: `sops-nix` with per-host `age` keys (wired across all hosts; no secrets committed yet).

## Usage

All common tasks run through `just` and auto-detect the OS and hostname:

```sh
just switch      # Rebuild and activate the current host (uses sudo)
just build       # Build without activating
just fmt         # Format all .nix files (nixfmt)
just check       # CI gate: format check, statix, deadnix, darwin shellcheck, flake eval, hyprland.lua
just status      # Build, then say whether this host runs the repo and what differs
just doctor      # Read-only health check on the running host
just hex         # Apply the shared Hex dictation rules (config/hex) on this host
just update      # Update flake inputs and tracked GitHub release packages
```

Enter the dev shell (`nixd`, `nixfmt`, `statix`, `deadnix`, `just`, `sops`, `age`):

```sh
nix develop
```

### Bubbleton

`games` and `sommei` share one pinned revision, built locally from the upstream flake. Run `just bubbleton` to install the current GitHub `main` or `just bubbleton v0.1.0` to install a specific release. You can also pass a full commit ID. The recipe pins the exact commit archive, updates the lock and runs `just switch`. Quit Bubbleton and reopen it (from Rofi on `games`, from `/Applications/Nix Apps` on `sommei`) when it is safe to interrupt the audio. Use `just bubbleton-status` to compare the configured and installed versions, and the running one on `games`.

Use `just bump-bubbleton` with the same arguments to prepare the pin without activating it. Keep `flake.nix` and `flake.lock` together in Git. A regular `just update` keeps this revision. Publishing a release is a separate step in the Bubbleton repository.

## Documentation

- [docs/darwin-bootstrap.md](docs/darwin-bootstrap.md) — Setting up a fresh Mac from factory reset to `just switch`
- [docs/godot.md](docs/godot.md) — Godot 4.5 and Android/Quest 3 export toolchain on `sommei`
- [docs/resources.md](docs/resources.md) — Per-host resource, power, and storage optimizations
- [docs/gotchas.md](docs/gotchas.md) — Nix, `hjem`, desktop, and macOS pitfalls
- [docs/secrets.md](docs/secrets.md) — `sops-nix` and `age` workflow (French)
