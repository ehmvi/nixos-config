{
  description = "NixOS config flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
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
    # bubbleton : mixeur audio live et hote VST2/VST3 (pipewire/jack). le depot
    # est en git sha256 : le schema github: rejette les revs de 64 caracteres,
    # d'ou l'archive immuable du commit choisi par `just bump-bubbleton`.
    bubbleton = {
      url = "https://github.com/ehmvi/Bubbleton/archive/aa19e0e71e98ac824a8bc7f2ffb595f78098e904f6b17ce8aca6ac2bdc331bc7.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-homebrew = {
      url = "github:zhaofengli/nix-homebrew";
    };
    # theme discord ramiel (vesktop + equibop). depot public : la ci et root le
    # telechargent sans cle ssh
    ramiel = {
      url = "github:ehmvi/ramiel";
      flake = false;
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
        "aarch64-linux"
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
          themeVariant ? "ramiel",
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
            ./modules/shared/libgen-mcp.nix
            (if darwin then hjem.darwinModules.default else hjem.nixosModules.default)
          ]
          ++ modules;
        };
      # Dans UTM, l'installation locale garde les disques, le boot, le compte
      # et stateVersion. Le test du flake utilise une installation fictive.
      mkSommeiVM =
        installation:
        nixpkgs.lib.nixosSystem {
          specialArgs = {
            inherit inputs;
            username = "vm";
            theme = mkTheme { variant = "st-catherine"; };
          };
          modules = [
            installation
            hjem.nixosModules.default
            ./hosts/sommei-vm
          ];
        };
      testVM = mkSommeiVM ./hosts/sommei-vm/test-installation.nix;
      # l'eval ne lit pas hyprland.lua : un champ inconnu ou une faute de frappe
      # ne se voit qu'au login, quand la session casse. hyprland --verify-config
      # le lit comme au demarrage, sans rien lancer, avec le hyprland de games
      # et ses fichiers hjem (hyprland.lua et hypr-theme.lua). On peut aussi
      # verifier les deux configs avec le binaire natif d'un seul hote.
      hyprlandCheck =
        system: host:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          inherit (host) config;
          inherit (builtins.head (builtins.attrValues config.hjem.users)) files;
          themeFile = pkgs.writeText "hypr-theme.lua" files.".config/hypr/hypr-theme.lua".source.text;
        in
        pkgs.runCommand "hyprland-${config.networking.hostName}-check" { } ''
          export HOME=$TMPDIR XDG_RUNTIME_DIR=$TMPDIR
          cd $TMPDIR
          cp ${files.".config/hypr/hyprland.lua".source} hyprland.lua
          cp ${themeFile} hypr-theme.lua
          ${pkgs.hyprland}/bin/Hyprland --verify-config -c $PWD/hyprland.lua | tee log
          grep -q '^config ok$' log
          touch $out
        '';
    in
    {
      formatter = forAllSystems (system: treefmtEval.${system}.config.build.wrapper);
      checks = forAllSystems (
        system:
        {
          formatting = treefmtEval.${system}.config.build.check self;
        }
        // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
          hyprland = hyprlandCheck system self.nixosConfigurations.games;
          hyprland-vm = hyprlandCheck system testVM;
        }
        // nixpkgs.lib.optionalAttrs (system == "aarch64-linux") {
          sommei-vm = testVM.config.system.build.toplevel;
          hyprland = hyprlandCheck system testVM;
        }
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
      }
      # --impure donne acces a la configuration de la VM, jamais a celle de games.
      // nixpkgs.lib.optionalAttrs ((builtins.currentSystem or "") == "aarch64-linux") {
        sommei-vm = mkSommeiVM /etc/nixos/configuration.nix;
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
