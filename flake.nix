{
  description = "NixOS config flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # llm-agents (numtide) : agents de code reconstruits chaque jour, servis par
    # cache.numtide.com (cle dans modules/shared/nix.nix). ici codex et hermes
    # desktop. pas de follows : son propre nixpkgs est celui de son cache.
    # mise a jour : nix flake update llm-agents.
    llm-agents.url = "github:numtide/llm-agents.nix";
    hjem = {
      url = "github:feel-co/hjem";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # msga : client slack natif. pas de cache amont, donc rien a perdre a suivre
    # notre nixpkgs. son flake ne couvre que linux : games seulement.
    msga = {
      url = "github:punarinta/make-slack-great-again";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # hex (anomaly) : dictee vocale locale. le flake amont ne couvre que linux,
    # donc games seulement ; sommei prend le cask. follows : l'amont le demande,
    # sinon sa glibc est plus vieille que celle des pilotes vulkan.
    hex = {
      url = "github:anomalyco/hex";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # ardia : navigateur chromium (sidebar facon arc). le flake amont emballe
    # l'archive linux officielle ; sommei prend le cask. mise a jour :
    # nix flake update ardia.
    ardia = {
      url = "github:ardia-browser/ardia?dir=packaging/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # bubbleton : mixeur audio live et hote VST2/VST3 (pipewire/jack). le depot
    # est en git sha256 : le schema github: rejette les revs de 64 caracteres,
    # d'ou l'archive immuable du commit choisi par `just bump-bubbleton`.
    bubbleton = {
      url = "https://github.com/ehmvi/Bubbleton/archive/c6807e7a464ae326cce1087dc05fb375017782367f6bb96a5293896f4090276e.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-homebrew = {
      url = "github:zhaofengli/nix-homebrew";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      hjem,
      nix-darwin,
      nix-homebrew,
      treefmt-nix,
      sops-nix,
      ...
    }:
    let
      mkTheme = import ./theme.nix;
      forAllSystems = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-darwin"
      ];
      treefmtEval = forAllSystems (
        system: treefmt-nix.lib.evalModule nixpkgs.legacyPackages.${system} ./treefmt.nix
      );
      # specialArgs, sops-nix et hjem sont communs aux 2 hosts. le module nixos ou
      # darwin est choisi ici ; la config age est dans modules/shared/sops.nix.
      # les autres modules restent passes par l appelant.
      mkHost =
        {
          builder,
          modules,
          username, # compte principal du host, passe aux modules via specialArgs
          themeVariant,
          darwin ? false,
        }:
        let
          theme = mkTheme { variant = themeVariant; };
        in
        builder {
          specialArgs = {
            inherit inputs theme username;
          };
          modules = [
            (if darwin then sops-nix.darwinModules.sops else sops-nix.nixosModules.sops)
            ./modules/shared/sops.nix
            ./modules/shared/t3code.nix
            ./modules/shared/ssh.nix
            ./modules/shared/optmem.nix
            ./modules/shared/restic-backup.nix
            ./modules/shared/agents.nix
            ./modules/shared/libgen-mcp.nix
            (if darwin then hjem.darwinModules.default else hjem.nixosModules.default)
          ]
          ++ modules;
        };
      # l'eval ne lit pas hyprland.lua : un champ inconnu ou une faute de frappe
      # ne se voit qu'au login, quand la session casse. hyprland --verify-config
      # le lit comme au demarrage, sans rien lancer, avec le hyprland de games
      # et ses fichiers hjem (hyprland.lua et hypr-theme.lua).
      hyprlandCheck =
        let
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
          inherit (self.nixosConfigurations.games) config;
          inherit (builtins.head (builtins.attrValues config.hjem.users)) files;
        in
        pkgs.runCommand "hyprland-config-check" { } ''
          export HOME=$TMPDIR XDG_RUNTIME_DIR=$TMPDIR
          cd $TMPDIR
          cp ${files.".config/hypr/hyprland.lua".source} hyprland.lua
          cp ${files.".config/hypr/hypr-theme.lua".source} hypr-theme.lua
          ${config.programs.hyprland.package}/bin/Hyprland --verify-config -c $PWD/hyprland.lua | tee log
          grep -q '^config ok$' log
          touch $out
        '';
    in
    {
      packages.x86_64-linux.games-storage-test = import ./hosts/games/storage-test.nix {
        inherit inputs;
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };
      formatter = forAllSystems (system: treefmtEval.${system}.config.build.wrapper);
      checks = forAllSystems (
        system:
        {
          formatting = treefmtEval.${system}.config.build.check self;
        }
        // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") { hyprland = hyprlandCheck; }
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            name = "nixos-config";
            packages = with pkgs; [
              nixd
              nixfmt
              statix
              deadnix
              just
              sops
              age
            ];
          };
        }
      );

      nixosConfigurations = {
        games = mkHost {
          builder = nixpkgs.lib.nixosSystem;
          username = "paul";
          themeVariant = "st-catherine";
          modules = [ ./hosts/games/default.nix ];
        };
      };

      darwinConfigurations.sommei = mkHost {
        builder = nix-darwin.lib.darwinSystem;
        darwin = true;
        username = "user";
        themeVariant = "lesende";
        modules = [
          ./hosts/sommei/default.nix
          nix-homebrew.darwinModules.nix-homebrew
        ];
      };

    };
}
