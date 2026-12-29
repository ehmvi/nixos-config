# module: programs/ollama
# llm local, sur localhost seulement
{ lib, pkgs, ... }:

let
  # llama.cpp b13494 (ollama 0.40.25) compile son propre shaderc et telecharge ses
  # sources pendant le build, ce que le bac a sable de nix refuse. nixpkgs ne les
  # fournit pas encore : on les prend ici et on y pointe sources.json. urls et sha256
  # copies de ggml/src/ggml-vulkan/cmake/shaderc/sources.json, dans llama.cpp.
  # si un bump change ces revisions, le build echoue (--replace-fail) : recopier le
  # fichier, ou retirer cet override si nixpkgs fournit shaderc.
  shadercSources = {
    "google/shaderc/tar.gz/b64fd42c4a2a9d501c47aca5d3571f7673a5e9cc" =
      "b0f73c2f50df5f24e78fae6d04f1e95131c65ea3ea13fd8998a317a5d632a51f";
    "KhronosGroup/glslang/tar.gz/e1b562a8bed273a02f30b59b66a5d499793cede5" =
      "907174a24713c6202c146f164bf81783f1fbc79c8cb821a30f18f159eb980312";
    "KhronosGroup/SPIRV-Tools/tar.gz/ef96ed763b43b59b33b31b362f09a02b729fa1c9" =
      "82c62146083fd558735a3171cf97cfc47903ca7d368482e87f94bd44883c0f00";
    "KhronosGroup/SPIRV-Headers/tar.gz/04fd3caa1e8267e4d95c806cad901181728e1006" =
      "392f4801409aad9c4f1b77745f179952fd6264e4c8bd0fc1bc45dfa6807bf6d0";
  };
  ollama = pkgs.ollama-vulkan.overrideAttrs (old: {
    nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.python3 ]; # demande par le build de shaderc
    postPatch = old.postPatch + ''
      substituteInPlace $TMPDIR/llama-cpp-src/ggml/src/ggml-vulkan/cmake/shaderc/sources.json \
        ${lib.concatStringsSep " \\\n  " (
          lib.mapAttrsToList (
            path: sha256:
            let
              url = "https://codeload.github.com/${path}";
              archive = pkgs.fetchurl {
                inherit url sha256;
                name = "${lib.replaceStrings [ "/" ] [ "-" ] path}.tar.gz";
              };
            in
            "--replace-fail '${url}' 'file://${archive}'"
          ) shadercSources
        )}
    '';
  });
in
{
  # glm-4.7-flash en local. ollama 0.40.2 gere glm4moelite
  # (llama.cpp b11351). le paquet cuda manque dans cache.nixos.org et
  # compilerait llama.cpp avec nvcc. vulkan compile en local tant que
  # l'override ci-dessus reste, et passe par le pilote nvidia deja installe.
  # ecoute seulement sur localhost.
  # le quant q4_k_m (~19 go) se telecharge a la main, hors du store.
  # la rtx 4070 a 12 go : le surplus part en ram.
  services.ollama = {
    enable = true;
    package = ollama;
    host = "127.0.0.1";
    openFirewall = false;
    # le modele quitte la vram 2 min apres sa derniere reponse (defaut 5 min), pour les jeux.
    # flash attention + cache kv q8_0 : divise presque par deux la vram du contexte sur les 12 go.
    # cache shaders vulkan/nvidia persistant pour eviter de recompiler a chaque chargement de modele.
    environmentVariables = {
      OLLAMA_KEEP_ALIVE = "2m";
      OLLAMA_FLASH_ATTENTION = "1";
      OLLAMA_KV_CACHE_TYPE = "q8_0";
      XDG_CACHE_HOME = "/var/cache/ollama";
      __GL_SHADER_DISK_CACHE = "1";
      __GL_SHADER_DISK_CACHE_PATH = "/var/cache/ollama";
      __GL_SHADER_DISK_CACHE_SKIP_CLEANUP = "1";
    };
  };

  # ollama-vulkan declenche des "JIT session error: Permission denied" sous
  # MemoryDenyWriteExecute=true (defaut du module nixos), et CacheDirectory ouvre
  # /var/cache/ollama en ecriture sous ProtectSystem=strict + DynamicUser.
  systemd.services.ollama.serviceConfig = {
    MemoryDenyWriteExecute = lib.mkForce false;
    CacheDirectory = [ "ollama" ];
  };
}
