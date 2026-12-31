# module: shared/agents
# unifie les regles globales des agents (optmem + canvi) et les hooks git globaux
# (refus attribution ia + gitleaks 4 threads + chainage .githooks/) sur games et sommei.
{
  pkgs,
  username,
  ...
}:

let
  agentsFile = {
    source = ../../config/agents/AGENTS.md;
    clobber = true;
  };
in
{
  environment.systemPackages = [ pkgs.gitleaks ];

  hjem.users.${username}.files = {
    ".config/git/hooks/commit-msg".source = ../../config/git/hooks/commit-msg;
    ".config/git/hooks/pre-commit".source = ../../config/git/hooks/pre-commit;
    ".config/git/hooks/pre-push".source = ../../config/git/hooks/pre-push;

    # regles communes a tous les harnesses (antigravity/gemini, codex, opencode, grok)
    ".gemini/GEMINI.md" = agentsFile;
    ".codex/AGENTS.md" = agentsFile;
    ".config/opencode/AGENTS.md" = agentsFile;
    ".grok/AGENTS.md" = agentsFile;
  };
}
