# optmem : memoire permanente pour agents ia (commande `memo`).
# fork VanTanev/OptMem epingle au commit : heredoc cote, refus des secrets,
# wake en une partie et correctifs d'integrite par rapport a l'amont.
# pas de fichier LICENSE en amont, donc classe unfree.
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  python3,
}:

stdenvNoCC.mkDerivation {
  pname = "optmem";
  version = "0-unstable-2026-11-17";

  src = fetchFromGitHub {
    owner = "VanTanev";
    repo = "OptMem";
    rev = "5c9b694c5d910db19bdf70231c33fd9c3db80963";
    hash = "sha256-sE9zaLMZ+xjMcsIatgv94xWer37X33mFBT2Fn1gVIyA=";
  };

  buildInputs = [ python3 ];

  dontConfigure = true;
  dontBuild = true;

  postPatch = ''
    # quand memo est dans le PATH, les commandes imprimees utilisent `memo` au
    # lieu d'un chemin /nix/store qui deviendrait invalide apres une mise a jour.
    # sans memo dans le PATH (tests), on retombe sur le chemin du script.
    substituteInPlace memo \
      --replace-fail \
        $'import re\nimport sys' \
        $'import re\nimport shutil\nimport sys' \
      --replace-fail \
        'ME = pretty(__file__)' \
        'ME = "memo" if shutil.which("memo") else pretty(__file__)'

    # restreint l'acces au dossier de memoire au seul utilisateur (0700).
    substituteInPlace memo \
      --replace-fail \
        '    os.makedirs(os.path.join(d, "TREE"), exist_ok=True)' \
        $'    os.makedirs(os.path.join(d, "TREE"), mode=0o700, exist_ok=True)\n    os.chmod(d, 0o700)'

    # corrige -h / --help (issue #23 : `memo note --help` enregistrait une note).
    substituteInPlace memo \
      --replace-fail \
        $'    if len(sys.argv) < 2:\n        print(usage)\n        sys.exit(0)' \
        $'    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help") or sys.argv[2:] in (["-h"], ["--help"]):\n        print(usage)\n        sys.exit(0)'

    patchShebangs memo
  '';

  doCheck = true;
  checkPhase = ''
    runHook preCheck
    ${lib.getExe python3} test.py
    runHook postCheck
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 memo $out/bin/memo
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME=$(mktemp -d)
    export PATH="$out/bin:$PATH"

    # --help ne cree pas de memoire et ne plante pas
    memo --help > /dev/null
    memo note --help > /dev/null
    test ! -e "$HOME/.optmem"

    # init imprime `memo` (pas /nix/store) et pose le mode 700
    out=$(memo init)
    printf '%s\n' "$out" | grep -qF 'Run `memo wake` bare'
    if printf '%s\n' "$out" | grep -qF '/nix/store'; then
      echo "chemin /nix/store dans la sortie de memo init" >&2
      exit 1
    fi
    test "$(stat -c %a "$HOME/.optmem/memory" 2>/dev/null || stat -f %Lp "$HOME/.optmem/memory")" = "700"
    runHook postInstallCheck
  '';

  meta = {
    description = "Permanent, append-only memory for AI agents";
    homepage = "https://github.com/VanTanev/OptMem";
    license = lib.licenses.unfree;
    platforms = lib.platforms.unix;
    mainProgram = "memo";
  };
}
