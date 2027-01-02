# module: shared/agents
# unifie les regles globales des agents (optmem + canvi), les skills partages
# et les hooks git globaux (refus attribution ia + gitleaks 4 threads + chainage
# .githooks/) sur games et sommei.
{
  lib,
  options,
  pkgs,
  username,
  ...
}:

let
  agentsFile = {
    source = ../../config/agents/AGENTS.md;
    clobber = true;
  };

  skillsSrc = ../../config/agents/skills;

  # antigravity ignore les liens symboliques dans ~/.agents/skills : on copie
  # les skills geres par ce depot sans toucher aux skills locaux (ex. ardia).
  syncAgentSkills = pkgs.writeShellApplication {
    name = "sync-agent-skills";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      set -euo pipefail
      target="$HOME/.agents/skills"
      mkdir -p "$target"
      for src in "${skillsSrc}"/*; do
        [ -d "$src" ] || continue
        name="$(basename "$src")"
        dst="$target/$name"
        rm -rf "$dst"
        cp -R "$src" "$dst"
        chmod -R u+w "$dst"
      done
    '';
  };
in
{
  config = lib.mkMerge [
    {
      environment.systemPackages = [
        pkgs.gitleaks
        syncAgentSkills
      ];

      hjem.users.${username}.files = {
        ".config/git/hooks/commit-msg".source = ../../config/git/hooks/commit-msg;
        ".config/git/hooks/pre-commit".source = ../../config/git/hooks/pre-commit;
        ".config/git/hooks/pre-push".source = ../../config/git/hooks/pre-push;

        # regles communes a tous les harnesses (antigravity/gemini, codex, opencode, grok)
        ".gemini/GEMINI.md" = agentsFile;
        ".codex/AGENTS.md" = agentsFile;
        ".config/opencode/AGENTS.md" = agentsFile;
        ".grok/AGENTS.md" = agentsFile;

        # decouvre ~/.agents/skills dans antigravity/gemini
        ".gemini/config/skills.json" = {
          source = ../../config/agents/gemini-skills.json;
          clobber = true;
        };
      };
    }
    # nixos : oneshot utilisateur a l'ouverture de session
    (lib.optionalAttrs (options ? systemd) {
      systemd.user.services.sync-agent-skills = {
        description = "copie les skills partages dans ~/.agents/skills";
        wantedBy = [ "default.target" ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe syncAgentSkills;
        };
      };
    })
    # darwin : agent launchd utilisateur au chargement
    (lib.optionalAttrs (options ? launchd) {
      launchd.user.agents.sync-agent-skills = {
        serviceConfig = {
          ProgramArguments = [ (lib.getExe syncAgentSkills) ];
          RunAtLoad = true;
        };
      };
    })
  ];
}
