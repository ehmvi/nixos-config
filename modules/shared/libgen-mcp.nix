# module: shared/libgen-mcp
# declare le serveur mcp libgen (pi5, tailnet seulement) dans claude code et
# codex, sur nixos et nix-darwin. meme principe que canvi : un service sur pi5
# derriere `tailscale serve`, et chaque machine pointe vers son url.
# ~/.claude.json et ~/.codex/config.toml sont de l'etat que les clis
# reecrivent : pas de lien hjem, on ajoute l'entree seulement si elle manque.
# mkHost importe ce module.
{
  lib,
  options,
  pkgs,
  ...
}:

let
  url = "https://pi5.tail4762bc.ts.net:8444/";

  libgen-mcp-register = pkgs.writeShellApplication {
    name = "libgen-mcp-register";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.jq
    ];
    text = ''
      # claude code : entree http dans mcpServers (portee utilisateur).
      claude="$HOME/.claude.json"
      if [ ! -s "$claude" ]; then
        echo '{}' > "$claude"
      fi
      # json illisible : on ne touche a rien.
      jq empty "$claude"
      if ! jq -e '.mcpServers.libgen' "$claude" > /dev/null; then
        tmp="$(mktemp "$claude.XXXXXX")"
        jq --arg url "${url}" \
          '.mcpServers.libgen = { type: "http", url: $url }' \
          "$claude" > "$tmp"
        chmod 600 "$tmp"
        mv "$tmp" "$claude"
        echo "libgen ajoute a $claude"
      fi

      # codex : table [mcp_servers.libgen] en fin de config.toml.
      codex="$HOME/.codex/config.toml"
      mkdir -p "$(dirname "$codex")"
      touch "$codex"
      if ! grep -qF '[mcp_servers.libgen]' "$codex"; then
        if [ -s "$codex" ] && [ -n "$(tail -c 1 "$codex")" ]; then
          printf '\n' >> "$codex"
        fi
        printf '\n[mcp_servers.libgen]\nurl = "%s"\n' "${url}" >> "$codex"
        echo "libgen ajoute a $codex"
      fi
    '';
  };
in
{
  # optionalAttrs, pas mkIf : meme raison que shared/sops.
  config = lib.mkMerge [
    {
      environment.systemPackages = [ libgen-mcp-register ];
    }
    # nixos : oneshot utilisateur a l'ouverture de session.
    (lib.optionalAttrs (options ? systemd) {
      systemd.user.services.libgen-mcp-register = {
        description = "Register the libgen MCP server in Claude Code and Codex";
        wantedBy = [ "default.target" ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = lib.getExe libgen-mcp-register;
        };
      };
    })
    # darwin : agent launchd utilisateur, une fois au chargement.
    (lib.optionalAttrs (options ? launchd) {
      launchd.user.agents.libgen-mcp-register = {
        serviceConfig = {
          ProgramArguments = [ (lib.getExe libgen-mcp-register) ];
          RunAtLoad = true;
        };
      };
    })
  ];
}
