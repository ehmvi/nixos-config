# optmem : memoire permanente pour agents ia (commandes `memo` et `optmem-sync`).
# fork VanTanev/OptMem epingle au commit : heredoc cote, refus des secrets,
# wake en une partie et correctifs d'integrite par rapport a l'amont.
# pas de fichier LICENSE en amont, donc classe unfree.
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  python3,
  git,
  openssh,
  writeText,
}:

let
  # synchro git du depot ~/.optmem/memory avec forgejo. prend le meme verrou
  # fcntl que `memo` (.lock) pour ne jamais se croiser avec une ecriture.
  # silencieux si le depot n'est pas initialise en git ou si le reseau est absent.
  syncScript = writeText "optmem-sync" ''
    #!${lib.getExe python3}
    import fcntl
    import os
    import socket
    import subprocess
    import sys

    GIT = "${lib.getExe git}"
    SSH = "${lib.getExe' openssh "ssh"}"
    SSH_KEYGEN = "${lib.getExe' openssh "ssh-keygen"}"


    def git_cmd(repo, env, *args):
        return subprocess.run(
            [GIT, "-c", f"gpg.ssh.program={SSH_KEYGEN}", "-C", repo, *args],
            env=env,
            capture_output=True,
            text=True,
        )


    def tighten_perms(d):
        os.chmod(d, 0o700)
        tree = os.path.join(d, "TREE")
        if os.path.isdir(tree):
            os.chmod(tree, 0o700)
            for name in os.listdir(tree):
                p = os.path.join(tree, name)
                if os.path.isfile(p):
                    os.chmod(p, 0o600)
        for name in ("LOG.txt", "config", ".gitignore"):
            p = os.path.join(d, name)
            if os.path.isfile(p):
                os.chmod(p, 0o600)


    def main():
        d = os.path.expanduser(os.environ.get("MEMORY_DIR") or "~/.optmem/memory")
        if not os.path.isdir(os.path.join(d, ".git")):
            return 0

        env = dict(
            os.environ,
            GIT_TERMINAL_PROMPT="0",
            GIT_SSH_COMMAND=f"{SSH} -o BatchMode=yes -o ConnectTimeout=5",
        )

        with open(os.path.join(d, ".lock"), "a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)

            st = git_cmd(d, env, "status", "--porcelain")
            if st.returncode != 0:
                print(st.stderr.strip(), file=sys.stderr)
                return 1
            if st.stdout.strip():
                git_cmd(d, env, "add", "-A")
                host = socket.gethostname().split(".")[0]
                cm = git_cmd(d, env, "commit", "-q", "-m", f"sync: {host}")
                if cm.returncode != 0:
                    print(cm.stderr.strip(), file=sys.stderr)
                    return 1

            # hors lan ou forgejo coupe : on sort sans erreur, le prochain passage reessaiera
            if git_cmd(d, env, "fetch", "--quiet", "origin", "main").returncode != 0:
                tighten_perms(d)
                return 0

            cnt = git_cmd(d, env, "rev-list", "--left-right", "--count", "HEAD...origin/main")
            if cnt.returncode != 0:
                tighten_perms(d)
                return 0
            ahead, behind = (int(x) for x in cnt.stdout.strip().split())

            if behind > 0:
                rb = git_cmd(d, env, "rebase", "--quiet", "origin/main")
                if rb.returncode != 0:
                    git_cmd(d, env, "rebase", "--abort")
                    print(
                        "optmem-sync: conflit entre deux hotes sur LOG.txt/TREE, rebase annule",
                        file=sys.stderr,
                    )
                    tighten_perms(d)
                    return 1
                cnt = git_cmd(d, env, "rev-list", "--left-right", "--count", "HEAD...origin/main")
                ahead = int(cnt.stdout.strip().split()[0]) if cnt.returncode == 0 else 0

            if ahead > 0:
                git_cmd(d, env, "push", "--quiet", "origin", "main")

            tighten_perms(d)
        return 0


    if __name__ == "__main__":
        sys.exit(main())
  '';
in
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
    install -Dm755 ${syncScript} $out/bin/optmem-sync
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    export HOME=$(mktemp -d)
    export PATH="$out/bin:${lib.makeBinPath [ git ]}:$PATH"

    # --help ne cree pas de memoire et ne plante pas
    memo --help > /dev/null
    memo note --help > /dev/null
    test ! -e "$HOME/.optmem"

    # init imprime `memo` (pas /nix/store) et pose le mode 700
    init_out=$(memo init)
    printf '%s\n' "$init_out" | grep -qF 'Run `memo wake` bare'
    if printf '%s\n' "$init_out" | grep -qF '/nix/store'; then
      echo "chemin /nix/store dans la sortie de memo init" >&2
      exit 1
    fi
    mode() { stat -c %a "$1" 2>/dev/null || stat -f %Lp "$1"; }
    test "$(mode "$HOME/.optmem/memory")" = "700"

    # optmem-sync sans depot git : no-op propre
    optmem-sync

    # optmem-sync entre deux clones via un depot nu local
    bare=$(mktemp -d)
    git init -q --bare -b main "$bare"
    storeA=$(mktemp -d)
    storeB=$(mktemp -d)
    MEMORY_DIR="$storeA" memo init > /dev/null
    git -C "$storeA" init -q -b main
    git -C "$storeA" config user.name test
    git -C "$storeA" config user.email test@example.invalid
    printf '.lock\n' > "$storeA/.gitignore"
    git -C "$storeA" add -A
    git -C "$storeA" commit -q -m init
    git -C "$storeA" remote add origin "$bare"
    git -C "$storeA" push -q -u origin main

    git clone -q "$bare" "$storeB"
    git -C "$storeB" config user.name test
    git -C "$storeB" config user.email test@example.invalid

    MEMORY_DIR="$storeA" memo note "synced fact across hosts" > /dev/null
    MEMORY_DIR="$storeA" optmem-sync
    MEMORY_DIR="$storeB" optmem-sync
    MEMORY_DIR="$storeB" memo wake | grep -qF "synced fact across hosts"
    test "$(mode "$storeB")" = "700"
    test "$(mode "$storeB/LOG.txt")" = "600"

    # signature ssh sans ssh-keygen dans le PATH (cas du service systemd/launchd)
    key=$(mktemp -d)/id_ed25519
    ${lib.getExe' openssh "ssh-keygen"} -q -t ed25519 -N "" -f "$key"
    git -C "$storeA" config gpg.format ssh
    git -C "$storeA" config commit.gpgsign true
    git -C "$storeA" config user.signingkey "$key"
    MEMORY_DIR="$storeA" memo note "signed under minimal PATH" > /dev/null
    PATH="" MEMORY_DIR="$storeA" "$out/bin/optmem-sync"
    git -C "$storeA" cat-file commit HEAD | grep -q '^gpgsig '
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
