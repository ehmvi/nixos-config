---
name: verify
description: Verify a nixos-config change before calling it done. Use after editing any nix file, justfile recipe, or anything in config/, pkgs/, modules/ or hosts/, and before pushing or opening a pull request.
---

# verify

`just check` only evaluates the hosts. A package that fails to compile still
passes it, so a change is verified only once the affected host has been built.

1. `git add` new files. Flakes only see git-tracked files.
2. Run `just check`. Fix what it reports and run it again.
3. Work out which hosts the change affects: `sommei` (macOS), `games` (NixOS),
   or both. Anything in `modules/shared/`, `theme.nix`, `flake.nix` or
   `flake.lock` can affect both.
4. Build each affected host:
   - on the affected host itself: `just build`.
   - `games` from the Mac: it can't be built there. CI builds it when a branch
     named `update/**` or `main` is pushed (see `docs/ci.md`). Until that run is
     green, report "games: evaluated, not built". Don't push only to get a build
     unless the user asked for a push.
5. Never run `just switch`: it needs the user's password and changes their
   machine. Ask them to run it, then run `just status` on that host. On `games`,
   also run `just doctor`.
6. After committing, run `just commits`.

## Report

List every step with its command and result: passed, failed (with the error), or
not run (with the reason). Never say a change is done or works when the affected
host has not been built.
