---
name: nixos-homelab-workflow
description: Conventions, safety guardrails, and daily verification loop for the user's nixos-config (sommei macOS nix-darwin + games NixOS RTX 4070) and pi5 homelab repos. Use whenever editing Nix modules, hjem dotfiles, ramiel/st-catherine themes, or committing/preparing PRs in nixos-config or homelab.
---

# NixOS & Homelab Workflow

Applies to `~/code/nixos-config` and `~/code/homelab` (on both `sommei` and `games`). Read `README_agent.md` and `docs/conventions.md` in the repo when you need host-specific details; follow these non-negotiable guardrails on every task.

## Core Guardrails

1. **Order of operations matters:**
   ```sh
   just fmt -> just check -> just build -> commit -> just switch
   ```
   - `just fmt` modifies files; `just check` only verifies in a Nix sandbox and fails on any diff.
   - `just check` evaluates hosts and only runs `shellcheck` on `postActivation`. For other `nix-darwin` activation snippets on `sommei`, run `just build` to catch shellcheck/compile errors.
2. **Module & dotfile boundaries:**
   - Modules are opt-in; a module imports its own dependencies.
   - Shared modules propose defaults with `lib.mkDefault`; hosts override plainly. Reserve `lib.mkForce` for genuine emergencies.
   - Dotfiles use `hjem` in symlink-only mode (`config/` is the source of truth). Do not symlink files that apps rewrite in place (e.g., `~/.config/kdeglobals`, `~/.config/wayle/runtime.toml`).
3. **Theming (`ramiel` / `st-catherine`):**
   - `theme.nix` is the single source for build-time colors; keep `red` (errors/destructive/DND) and `yellow` (warnings/idle) rare.
   - Note generated/out-of-band theme files (`config/t3code/st-catherine.json`, Obsidian vault) when changing palette colors.
4. **Secrets & flake locks:**
   - Never commit secrets; use `sops-nix` (see `docs/secrets.md`).
   - Do not bump `flake.lock` gratuitously outside an explicit update task or bugfix (`build(flake): bump <input>`).
5. **Refactor proof:**
   - After a pure refactor, verify `nix store diff-closures /run/current-system ./result` is empty (same closure, cleaner code).

## Comments & Git Conventions (`nixos-config`)

- **Comments:** lowercase French, **no accents**, **no emoji**; natural apostrophes allowed (`n'est`, `d'usage`). Do not rewrite accents in untouched legacy files unless in a dedicated `style:` commit.
- **Commits:** Conventional Commits with module/host scope (`core`, `games`, `sommei`, `desktop`, `hypr`, `theme`):
  - Host config changes (packages, services, binds) are `feat` or `fix`, **not** `ops`.
  - `build`: Nix plumbing / flake inputs; `ops`: CI & `justfile` checks; `refactor`: no visible behavior change.
- **PRs & pushes:** One topic per PR, one commit per logical change, rebase-and-merge only (no squash), `--force-with-lease` only on your own PR branch (never raw `--force`).
- Run `just check && just commits` before pushing.
