# module: shared/libgen-mcp
# declare les serveurs mcp libgen et library (pi5, tailnet seulement) dans chaque client
# d'agent : claude code, codex, cursor, opencode, grok et hermes, sur nixos et
# nix-darwin. meme principe que canvi : un service sur pi5 derriere
# `tailscale serve`, et chaque machine pointe vers son url.
# ces fichiers sont de l'etat que les clients reecrivent : pas de lien hjem, on
# ajoute l'entree seulement si elle manque. cursor, opencode, grok et hermes ne
# sont touches que si leur dossier existe deja.
# zed n'est pas gere : son settings.json est du jsonc, et ses agents acp
# (claude, codex, cursor) lisent deja leur propre config.
# mkHost importe ce module.
{
  lib,
  options,
  pkgs,
  ...
}:

let
  # libgen : recherche, citations, lecture. library : add_to_library, qui depose un
  # livre trouve avec libgen dans le library dock de bookorbit (homelab, libgen-mcp/).
  libgenUrl = "https://pi5.tail4762bc.ts.net:8444/";
  libraryUrl = "https://pi5.tail4762bc.ts.net:8445/";

  libgen-mcp-register = pkgs.writeShellApplication {
    name = "libgen-mcp-register";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.gnused
      pkgs.jq
    ];
    text = ''
      # ajoute .<chemin jq> = <json> a un fichier json, s'il n'y est pas.
      # json illisible : on le laisse tel quel et on passe au client suivant.
      add_json() {
        local file="$1" path="$2" value="$3"
        if [ ! -s "$file" ]; then
          echo '{}' > "$file"
        fi
        if ! jq empty "$file" 2> /dev/null; then
          echo "$file : json illisible, $name non ajoute" >&2
          return 0
        fi
        if ! jq -e "$path" "$file" > /dev/null; then
          local tmp
          tmp="$(mktemp "$file.XXXXXX")"
          jq --argjson v "$value" "$path = \$v" "$file" > "$tmp"
          chmod --reference="$file" "$tmp"
          mv "$tmp" "$file"
          echo "$name ajoute a $file"
        fi
      }

      # ajoute la table [mcp_servers.<nom>] en fin de fichier toml.
      add_toml() {
        local file="$1"
        touch "$file"
        if ! grep -qF "[mcp_servers.$name]" "$file"; then
          if [ -s "$file" ] && [ -n "$(tail -c 1 "$file")" ]; then
            printf '\n' >> "$file"
          fi
          printf '\n[mcp_servers.%s]\nurl = "%s"\n' "$name" "$url" >> "$file"
          echo "$name ajoute a $file"
        fi
      }

      # declare un serveur ($name, $url) dans chaque client present.
      register() {
        name="$1"
        url="$2"

        # claude code : entree http dans mcpServers (portee utilisateur).
        claude="$HOME/.claude.json"
        if [ ! -e "$claude" ]; then
          install -m 600 /dev/null "$claude"
        fi
        add_json "$claude" ".mcpServers[\"$name\"]" "$(jq -n --arg url "$url" '{ type: "http", url: $url }')"

        # codex
        mkdir -p "$HOME/.codex"
        add_toml "$HOME/.codex/config.toml"

        # cursor (app et agent acp de zed)
        if [ -d "$HOME/.cursor" ]; then
          add_json "$HOME/.cursor/mcp.json" ".mcpServers[\"$name\"]" "$(jq -n --arg url "$url" '{ url: $url }')"
        fi

        # opencode 2.x : serveurs sous mcp.servers.
        if [ -d "$HOME/.config/opencode" ]; then
          add_json "$HOME/.config/opencode/opencode.json" ".mcp.servers[\"$name\"]" \
            "$(jq -n --arg url "$url" '{ type: "remote", url: $url }')"
        fi

        # grok build
        if [ -d "$HOME/.grok" ]; then
          add_toml "$HOME/.grok/config.toml"
        fi

        # hermes : config.yaml commente, edite a la ligne pour garder les
        # commentaires. bloc mcp_servers absent : on l'ajoute en fin de fichier.
        hermes="$HOME/.hermes/config.yaml"
        if [ -f "$hermes" ] && ! grep -qE "^  $name:" "$hermes"; then
          if grep -qE '^mcp_servers:[[:space:]]*$' "$hermes"; then
            sed -i "/^mcp_servers:[[:space:]]*\$/a\\  $name:\\n    url: $url" "$hermes"
            echo "$name ajoute a $hermes"
          elif ! grep -qE '^mcp_servers:' "$hermes"; then
            printf '\nmcp_servers:\n  %s:\n    url: %s\n' "$name" "$url" >> "$hermes"
            echo "$name ajoute a $hermes"
          else
            echo "hermes : mcp_servers sous une forme inattendue, $name a ajouter a la main" >&2
          fi
        fi
      }

      register libgen "${libgenUrl}"
      register library "${libraryUrl}"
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
        description = "Register the libgen and library MCP servers in every agent client";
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
