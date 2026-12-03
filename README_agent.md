# nixos-config

> [!NOTE]
> this github repo is only a mirror. the real repo lives on my private,
> self-hosted [forgejo](https://forgejo.org) instance, so this mirror can
> sometimes lag behind and not be up to date.

> [!WARNING]
> this is my **personal** nix configuration, built from scratch as a learning
> project. it is tailored to my own machines and habits, so most of it will not
> work out of the box for you.

three machines share this repo: two nixos hosts and one macbook under
nix-darwin. dotfiles are managed by [hjem](https://github.com/feel-co/hjem) in
symlink-only mode: native config files in `config/` are the single source of
truth, and hjem just links them into place.

commit and pull request rules: [docs/conventions.md](docs/conventions.md).

## foreword

i'm learning linux and nix in the open. this repo is the practice ground. the
goal is to understand rather than to assemble the flashiest setup, so things are
kept deliberately small and explicit. if a choice looks naive, it probably
reflects where i was in the learning curve when i made it.

## hosts

| name | machine | platform | gpu | role |
|---|---|---|---|---|
| `navi` | thinkpad x1 carbon gen 12 (meteor lake) | nixos | intel arc (integrated) | laptop, learning machine |
| `games` | asus tuf gaming h770-pro, i7-13700kf | nixos | nvidia rtx 4070 | desktop, gaming, dual boot with windows |
| `sommei` | macbook pro (m1 pro) | nix-darwin (`aarch64-darwin`) | apple (integrated) | multimedia daily driver |

per-host values in `hyprland.lua` are picked by reading `/etc/hostname`. the
other per-host knobs are the `fyrr.*` options in `modules/desktop/options.nix`.

### streaming from games to the mac

sunshine on `games` streams the desktop to moonlight on the mac. when a stream
starts, the panel switches to the resolution the client asks for (`1920x1080`
for the mac's external display), at scale `1` and its highest refresh rate.
this only happens if the panel's edid lists that mode.

sunshine leaks vram on every session. to clean up, the undo step of its prep
command reloads hyprland, which restores `2560x1440@360`, and then restarts
sunshine. sunshine only runs that undo step when the moonlight app session
ends, not on a plain disconnect. so keep moonlight's "Quit app on host PC
after ending stream" option on. if it's off, or moonlight crashes, run this on
`games`:

```sh
hyprctl reload
systemctl --user restart sunshine
```

### sommei

`sommei` runs macos. nix-darwin handles the declarative system config, and
homebrew — itself installed and pinned by `nix-homebrew` — covers the gui casks
that nix handles poorly on mac. godot 4.5, jdk 17 and the android toolchain for
meta quest 3 exports are nix packages; see [docs/godot.md](docs/godot.md).

to set up a new mac from this repo, from factory reset to the first
`just switch`, follow [docs/darwin-bootstrap.md](docs/darwin-bootstrap.md).

## structure

modules are opt-in: each host imports only what it needs, and a module imports
its own dependencies (e.g. `spicetify.nix` pulls the `spicetify-nix` module
itself). shared modules propose values with `lib.mkDefault`; a host overrides
them plainly, and `lib.mkForce` stays for real emergencies.

the darwin host declares its own hjem block inline, since its paths and its
subset of tools differ.

## flake inputs

inputs that ship a `nixpkgs` or `nix-darwin` input follow ours, so the lock
keeps a single copy of each. `hermes-agent` is the exception: upstream only tests
its package against its own `nixpkgs`.

## theming

the whole desktop keeps the **ramiel** structure: dark surfaces, one accent,
muted text that brightens on hover, square corners, 2px borders and
JetBrainsMono Nerd Font in a light weight, in a tui style. the reference
implementations are the vesktop theme (`src/ramiel.css` in the `ramiel` input)
and the obsidian vault theme.

on `games`, the colours are **St Catherine** (variant `st-catherine`), taken from
the wallpaper (`hosts/games/wallpaper.jpg`, saint catherine by onorio marinari):
wine-black shadows, the gold of the drapery as accent (`#d9b64a`), the sky blue
of the window, the paper of the book for text.

two colours stay rare in every variant. `red` marks errors, destructive actions,
mentions and do not disturb. `yellow` marks warnings and idle states.

### `theme.nix` and matugen

`theme.nix` is the single source for build-time colours. its comments list the
palettes, the origin of each colour and the `@key@` markers. matugen is a second
layer, at runtime, driven by wayle on the wallpaper.

matugen only runs when the variant is dynamic (`theme.dynamic`, true for
`ramiel`). wayle then uses `theme-provider = "matugen"`, `hyprland.lua` prefers
`matugen-colors.lua` and rofi imports `matugen-colors.rasi`. `ramiel` is
matugen's own output for `Ramiel-wall.png`, so both layers agree on that
wallpaper only. with every other variant, `st-catherine` included, wayle keeps
its static palette and the matugen files, even stale ones, are ignored (except
`ramiel-colors.theme.css`, to be disabled in vesktop). no host uses matugen now.

- equibop uses the rose accent on `games`, to tell the two discord clients apart.
- `config/t3code/st-catherine.json` holds hex values from `t3code/build.py` in the
  `ramiel` repo.
- obsidian uses its own `St Catherine` theme in the vault, outside this repo.

`kdeglobals` goes in `/etc/xdg` and gtk settings in the system dconf database
on purpose: kde apps rewrite `~/.config/kdeglobals` (file dialog state, for
example), and a hjem symlink there would break. user-level values still
override the system ones, key by key.

### one-time steps in app uis

these apps store their theme in files they rewrite themselves, so hjem cannot
manage them. set them by hand after a fresh install:

- zed: `theme selector: toggle` → `St Catherine` on `games`, `theme.nix` elsewhere
- vesktop, equibop: enable the theme in settings → themes
- t3 code: `t3 theme set st-catherine` on `games`
- brave: appearance → theme `GTK` or `Classic`, mode `Device`
- signal, bitwarden, obsidian: theme `System` (follows `prefer-dark`)
- onlyoffice: interface theme `Dark`
- mumble: theme `Dark`

## daily workflow

`just` is the entry point. run it with no argument to list the recipes.

order matters: **`fmt` corrects, `check` only verifies.** `check` builds a
derivation that formats a copy of the sources in the nix sandbox and fails on
any diff — it never writes to the repo. the usual loop is:

```
git pull --rebase → edit → just fmt → just check → just build → commit → just switch
```

two habits worth keeping:

- **after a refactor**, `nix store diff-closures /run/current-system ./result`
  must print nothing: same system, cleaner code.
- **before an update lands**, the same command lists every package whose version
  changes.

### rebuilding by hand

```sh
# nixos (navi, games)
sudo nixos-rebuild switch --flake .#<hostname>

# darwin (sommei) — activation has to run as root
sudo darwin-rebuild switch --flake .#sommei
```

on a mac without nix-darwin yet, see
[docs/darwin-bootstrap.md](docs/darwin-bootstrap.md).

`just switch` also sets `NIX_REMOTE=daemon` on nixos. this makes builds go
through the daemon at idle cpu priority. a plain `sudo nixos-rebuild` builds as
root at normal priority.

on macos, the flake attribute must match `scutil --get LocalHostName`, not the
output of `hostname` — dhcp or mdns can overwrite `hostname`.

after editing `inputs`, `nix flake lock` updates the lock for the new inputs
and leaves the others alone. `nix flake update` bumps everything.

### checking that a host matches the repo

```sh
just build
readlink -f /run/current-system              # the running system
readlink -f result                           # what the repo builds
readlink -f /nix/var/nix/profiles/system     # what the next boot starts
```

all three paths identical = the machine matches the repo now and will still
match after a reboot. if a rebuild breaks booting, pick the previous generation
in the systemd-boot menu.

secrets use `sops-nix`, and [docs/secrets.md](docs/secrets.md) (in French)
explains how to edit them.

## state that nix does not manage

a fresh install restores the config, not the following. redo these by hand:

| what | where | how |
|---|---|---|
| tailscale identity | `/var/lib/tailscale` | `sudo tailscale up` |
| mullvad lan sharing | mullvad settings | `mullvad lan set allow` (otherwise tailscale goes through a derp relay when mullvad is on) |
| mullvad quantum resistance | mullvad settings | `mullvad tunnel set quantum-resistant on` (check with `mullvad tunnel get`) |
| windows clock (`games` dual boot) | windows registry | set `RealTimeIsUniversal = 1` so both systems read the hardware clock as utc |
| wayle gui tweaks | `~/.config/wayle/runtime.toml` | copy anything worth keeping into `config/wayle/config-<host>.toml` |
| ssh keys | `~/.ssh` | generate new ones and add them to github |
| sops age host key | `/var/lib/sops-nix/key.txt` | `age-keygen -pq` as root; see `docs/secrets.md` |
| sops age user key | `~/.config/sops/age/keys.txt` | `age-keygen -pq`; back it up off the machine — losing it makes secrets unrecoverable unless a host key remains |
| mumble audio backend (nixos) | `~/.config/Mumble/Mumble/mumble_settings.json` | set input and output to `PulseAudio`, otherwise mumble 1.5 gets SIGKILLed with pipewire >= 1.4 |
| game prefixes | `~/Games`, steam library | reinstall from steam or lutris |

## gotchas

nix, hjem, desktop and darwin pitfalls met in this repo:
[docs/gotchas.md](docs/gotchas.md).

## network

`navi` keeps tailscale's shields-up on. `games` turns it off, so tailnet ACLs are
the gate there, since `tailscaled` accepts traffic on `tailscale0` before the
nixos firewall sees it. this repo doesn't configure the tailscale app on the mac.

## resources

what keeps each host light, and why: [docs/resources.md](docs/resources.md).

## known gaps

- **no secrets yet.** `sops-nix` is wired on all three hosts, but no secret is
  defined yet and the age recipients in `.sops.yaml` are still placeholders.
  workflow: `docs/secrets.md`.
- **`just check` evaluates the hosts but does not build them**: a wrong option
  or a typo fails, a package that fails to compile still passes.
- **a few theme pieces stay outside `theme.nix`.** the obsidian theme lives in
  the vault, and `config/t3code/st-catherine.json` holds precomputed colours:
  both must be regenerated by hand if the palette changes.
  breeze (qt) keeps its small rounded corners.
- **git history carries several author names.** the current identity is
  declared in `config/git/config`, linked by hjem.
- **no disk encryption.** `navi` uses plain ext4 and `games` uses btrfs,
  neither with luks. encrypting means reformatting: back up, reinstall on luks,
  then `systemd-cryptenroll --tpm2-device=auto` to unlock at boot without a
  password.
- **no declarative backups.** `restic` is only installed as a package on
  `sommei`. a `services.restic.backups` job first needs a repository and its
  password stored as a sops secret.
