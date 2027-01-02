# nixos-config. `just` pour lister.
flake := justfile_directory()

# nix garde un cache d'evaluation par url de flake, avec un seul ecrivain a la
# fois : deux evaluations en parallele sur la meme url en perdent une. le depot
# n'a pas de sous-module, donc `?submodules=1` donne les memes sources et les
# memes derivations, avec un cache a part pour sommei.
sommei := flake + "?submodules=1#darwinConfigurations.sommei"

# liste les recettes
default:
    @just --list

# NIX_REMOTE : en root, nix construit sans passer par le demon, donc sans sa priorite cpu idle.
# rebuild + switch ce host
switch:
    @if [ "$(uname)" = "Darwin" ]; then \
        sudo darwin-rebuild switch --flake {{flake}}#$(scutil --get LocalHostName); \
    else \
        sudo env NIX_REMOTE=daemon nixos-rebuild switch --flake {{flake}}#$(hostname); \
    fi

# etat de l'auto-deploiement de cet hote (games)
deploy-status:
    @cat /var/lib/autodeploy/status 2>/dev/null || echo "autodeploy : pas encore lance"
    @journalctl -u autodeploy -n 20 --no-pager -o cat

# reprend l'auto-deploiement apres un `just switch` a la main : le systeme
# en place devient la reference, puis main est applique au prochain passage
resume:
    readlink -f /nix/var/nix/profiles/system | sudo tee /var/lib/autodeploy/deployed >/dev/null
    sudo systemctl start --no-block autodeploy

# build seul, pas d'activation
build:
    @if [ "$(uname)" = "Darwin" ]; then \
        darwin-rebuild build --flake {{flake}}#$(scutil --get LocalHostName); \
    else \
        nixos-rebuild build --flake {{flake}}#$(hostname); \
    fi

# construit, puis compare le systeme en cours, celui du depot et celui du
# prochain boot. s'ils different, liste les paquets qui changent. la sortie
# du build ne s'affiche que s'il echoue
# ce host suit-il le depot ?
status:
    #!/usr/bin/env bash
    set -euo pipefail
    if ! log=$(just build 2>&1); then printf '%s\n' "$log" >&2; exit 1; fi
    running=$(readlink -f /run/current-system)
    repo=$(readlink -f {{flake}}/result)
    boot=$(readlink -f /nix/var/nix/profiles/system)
    printf 'en cours      %s\ndepot         %s\nprochain boot %s\n' "$running" "$repo" "$boot"
    if [ "$running" = "$repo" ] && [ "$boot" = "$repo" ]; then
        echo "a jour : ce host est le depot, maintenant et apres un reboot"
        exit 0
    fi
    if [ "$boot" != "$repo" ]; then echo "le prochain boot n'est pas le depot : just switch"; fi
    if [ "$running" != "$repo" ]; then
        echo "en cours -> depot :"
        nix store diff-closures "$running" "$repo"
    fi

# hex ecrit lui-meme ses reglages et ignore les liens symboliques : on copie, sans hjem.
# applique les regles de dictee de config/hex, identiques sur games et sommei
hex:
    #!/usr/bin/env bash
    set -euo pipefail
    model=ministral-3:8b
    if ! ollama show "$model" >/dev/null 2>&1; then ollama pull "$model"; fi
    hex start
    hex commands init >/dev/null
    install -m 644 {{flake}}/config/hex/hex.config.ts "$HOME/.config/hex/hex.config.ts"
    hex commands check
    hex model use parakeet_v3 --language fr || hex model install parakeet_v3 --language fr
    hex settings set labs.modes_editor on
    hex settings set dictation_processing.modes "$(cat {{flake}}/config/hex/modes.json)" >/dev/null
    # sommei : un service lance avant le telechargement peut ignorer le modele
    if [ "$(uname)" = "Darwin" ] && ! opencode models 2>/dev/null | grep -qx "ollama/$model"; then
        opencode service restart
        sleep 5
    fi
    if opencode models 2>/dev/null | grep -qx "ollama/$model"; then
        echo "hex : regles appliquees, traduction prete"
    else
        echo "hex : regles appliquees, mais opencode ne voit pas ollama/$model" >&2
        exit 1
    fi

# formate tous les fichiers nix
fmt:
    nix fmt

# statix + deadnix + shellcheck de l'activation darwin (nix-darwin echoue sur
# un avertissement shellcheck). --inputs-from epingle local et CI au meme lock.
lint:
    #!/usr/bin/env bash
    set -euo pipefail
    nix run --inputs-from {{flake}} nixpkgs#statix -- check .
    nix run --inputs-from {{flake}} nixpkgs#deadnix -- --fail .
    nix eval --raw '{{sommei}}.config.system.activationScripts.postActivation.text' \
        | nix run --inputs-from {{flake}} nixpkgs#shellcheck -- --shell=bash -

# gate local : format + lint + eval. la CI le rejoue, puis `just commits` et `just scan`.
# games et sommei sont verifies en parallele ; le journal de sommei s'affiche a la fin.
check:
    #!/usr/bin/env bash
    set -euo pipefail
    log=$(mktemp)
    trap 'rm -f "$log"' EXIT
    just _check-sommei >"$log" 2>&1 &
    code=0
    just _check-games || code=$?
    wait $! || code=$?
    cat "$log"
    exit "$code"

# les etapes d'une meme file partagent un cache d'evaluation : elles restent en serie
_check-games:
    nix build --no-link {{flake}}#checks.$(nix eval --impure --raw --expr 'builtins.currentSystem').formatting
    just eval-games
    just hypr

_check-sommei:
    just lint
    just eval-sommei

# checks.hyprland du flake. paquet linux : rien a verifier sur sommei
# verifie hyprland.lua avec hyprland --verify-config
hypr:
    @if [ "$(uname)" = "Linux" ]; then \
        nix build --no-link {{flake}}#checks.x86_64-linux.hyprland; \
    fi

# teste le hook, puis refuse co-auteur, attribution ia et merge dans les commits recents
commits rev="HEAD":
    {{flake}}/.githooks/test
    cd {{flake}} && .githooks/check-commits {{rev}}

# branche les hooks commit-msg, pre-commit et pre-push (gitleaks) : une fois par clone, vaut pour tous ses worktrees
hooks:
    git -C {{flake}} config core.hooksPath .githooks

# évalue les 2 hosts sans rien construire : attrape options inexistantes et fautes de frappe
eval: eval-games eval-sommei

# `path-info --derivation` et pas `nix eval` : la meme evaluation, mais nix eval ne
# lit pas le cache. sources inchangees : reponse immediate, et `just build` en profite.
eval-games:
    nix path-info --derivation {{flake}}#nixosConfigurations.games.config.system.build.toplevel

eval-sommei:
    nix path-info --derivation '{{sommei}}.config.system.build.toplevel'

# controle rapide (lecture seule, sans build) de l'etat reel de cet hote :
# unites en echec, liens nix casses, mimeapps obsoletes, garde-fous materiels.
doctor:
    #!/usr/bin/env bash
    set -euo pipefail
    issues=0
    ok()   { printf 'ok    %s\n' "$1"; }
    warn() { printf 'warn  %s\n' "$1"; issues=$((issues + 1)); }

    if [ "$(uname)" = "Darwin" ]; then
        host=$(scutil --get LocalHostName 2>/dev/null || hostname -s)
        if [ "$host" = "sommei" ]; then
            ok "LocalHostName = sommei"
        else
            warn "LocalHostName = $host (attendu : sommei)"
        fi
    else
        host=$(hostname)
        sys_failed=$(systemctl --failed --no-legend --plain | awk '{print $1}')
        if [ -z "$sys_failed" ]; then
            ok "systemd systeme : 0 unite en echec"
        else
            warn "systemd systeme en echec : $(printf '%s' "$sys_failed" | tr '\n' ' ')"
        fi
        usr_failed=$(systemctl --user --failed --no-legend --plain 2>/dev/null | awk '{print $1}' || true)
        if [ -z "$usr_failed" ]; then
            ok "systemd utilisateur : 0 unite en echec"
        else
            warn "systemd utilisateur en echec : $(printf '%s' "$usr_failed" | tr '\n' ' ')"
        fi

        # seuls les liens casses vers /nix/store comptent (chrome/electron utilisent des liens Singleton* casses)
        broken=()
        while IFS= read -r -d '' link; do
            case "$(readlink "$link" 2>/dev/null || true)" in
                /nix/store/*) broken+=("$link") ;;
            esac
        done < <(find "$HOME/.config" -maxdepth 4 -xtype l -print0 2>/dev/null || true)
        if [ "${#broken[@]}" -eq 0 ]; then
            ok "liens hjem/nix dans ~/.config : tous valides"
        else
            warn "liens /nix/store casses : ${broken[*]}"
        fi

        # verifie que chaque .desktop de ~/.config/mimeapps.list existe encore
        if [ -f "$HOME/.config/mimeapps.list" ]; then
            dead=()
            while IFS= read -r desktop; do
                found=0
                IFS=: read -ra dirs <<< "${XDG_DATA_DIRS:-/usr/share}:/run/current-system/sw/share:${XDG_DATA_HOME:-$HOME/.local/share}"
                for dir in "${dirs[@]}"; do
                    if [ -f "$dir/applications/$desktop" ]; then found=1; break; fi
                done
                [ "$found" -eq 0 ] && dead+=("$desktop")
            done < <(awk -F= '/^[^[#]/ && NF>=2 { n=split($2,a,";"); for(i=1;i<=n;i++) if(a[i] ~ /\.desktop$/) print a[i] }' "$HOME/.config/mimeapps.list" | sort -u)
            if [ "${#dead[@]}" -eq 0 ]; then
                ok "mimeapps.list : toutes les cibles .desktop existent"
            else
                warn "mimeapps.list pointe vers des .desktop absents : ${dead[*]}"
            fi
        fi

        if [ "$host" = "games" ]; then
            if command -v nvidia-smi >/dev/null 2>&1; then
                pl=$(nvidia-smi --query-gpu=power.limit --format=csv,noheader,nounits 2>/dev/null | head -n1 | tr -d ' ')
                case "$pl" in
                    170|170.0|170.00) ok "gpu power limit = ${pl} W" ;;
                    *) warn "gpu power limit = ${pl:-inconnu} W (attendu : 170 W)" ;;
                esac
            fi
        fi

        wayle_log=$(find "$HOME/.local/state/wayle" -maxdepth 1 -name 'wayle-shell.*.log' 2>/dev/null | sort | tail -n1 || true)
        if [ -n "$wayle_log" ]; then
            if grep -qE 'Read-only file system|deprecated config key' "$wayle_log"; then
                warn "wayle : avertissements config/schema dans $(basename "$wayle_log")"
            else
                ok "wayle : aucun avertissement config/schema dans $(basename "$wayle_log")"
            fi
        fi
    fi

    [ "$issues" -eq 0 ]

# cherche des secrets (cles, tokens, mots de passe) dans tout l historique git.
# repo public : un secret commite reste lisible dans l historique meme apres suppression.
scan:
    nix run --inputs-from {{flake}} nixpkgs#gitleaks -- git {{flake}} --redact --verbose

# met a jour un seul input, ex : `just bump nixpkgs`
bump input:
    nix flake update {{input}}

# choisit le commit de main, un tag (v0.1.0) ou un hash complet sans publier de release
bump-bubbleton ref="main":
    #!/usr/bin/env bash
    set -euo pipefail
    repo=https://github.com/ehmvi/Bubbleton
    ref={{quote(ref)}}
    if [[ $ref == main ]]; then
        rev=$(git ls-remote --exit-code "$repo.git" refs/heads/main | cut -f1)
    elif [[ $ref =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
        # pour un tag annote, garder le commit et non l'objet tag
        rev=$(git ls-remote --exit-code "$repo.git" "refs/tags/$ref" "refs/tags/$ref^{}" |
            awk '/\^\{\}$/ { peeled=$1 } { tag=$1 } END { print peeled ? peeled : tag }')
    else
        rev=$ref
    fi
    [[ $rev =~ ^[0-9a-f]{64}$ ]] || { echo "attendu : main, vX.Y.Z ou un commit complet" >&2; exit 1; }
    url="$repo/archive/$rev.tar.gz"
    if ! grep -Fq "$url" flake.nix || ! grep -Fq "$url" flake.lock; then
        # verifier l'archive avant de toucher au flake
        nix flake prefetch "$url" >/dev/null
        backup=$(mktemp -d)
        trap 'rm -rf "$backup"' EXIT
        cp flake.nix flake.lock "$backup/"
        sed -E "s|https://github[.]com/ehmvi/Bubbleton/archive/[0-9a-f]{64}[.]tar[.]gz|$url|" flake.nix > "$backup/new.nix"
        grep -Fq "$url" "$backup/new.nix"
        cp "$backup/new.nix" flake.nix
        if ! nix flake lock; then
            cp "$backup/"{flake.nix,flake.lock} .
            exit 1
        fi
    fi
    echo "bubbleton $rev"

# compare la config, le lanceur systeme et le processus audio sans couper le micro
bubbleton-status:
    #!/usr/bin/env bash
    set -euo pipefail
    rev=$(sed -nE 's|.*ehmvi/Bubbleton/archive/([0-9a-f]{64})[.]tar[.]gz.*|\1|p' flake.nix)
    pkg=$(nix eval --raw --impure --expr '(builtins.getFlake (toString ./.)).inputs.bubbleton.packages.${builtins.currentSystem}.default.outPath')
    echo "Config : $rev"
    if [[ $(readlink -f /run/current-system/sw/bin/bubbleton) != "$pkg/"* ]]; then
        echo "La version installee differe de la config. Lance just switch."
    else
        echo "La version installee correspond a la config."
    fi
    # pas de /proc sur macos : le processus en cours n'est compare que sur games
    [[ $(uname) == Linux ]] || exit 0
    for pid in $(pgrep -u "$USER" -ix bubbleton || true); do
        if [[ $(readlink "/proc/$pid/exe") == "$pkg/bin/bubbleton" ]]; then
            echo "Bubbleton ($pid) utilise la version de la config."
        else
            echo "Bubbleton ($pid) utilise un autre binaire."
        fi
    done

# installe la revision choisie sur ce host puis laisse l'utilisateur relancer le mixeur
bubbleton ref="main":
    @just bump-bubbleton {{quote(ref)}}
    @just switch
    @echo "Quitte Bubbleton via File > Quit Bubbleton puis relance-le (Rofi sur games, /Applications/Nix Apps sur sommei)."

# le `-` devant chaque bump laisse continuer si un depot amont tombe (404,
# release cassee) : l erreur s affiche, le paquet garde sa version.
# met a jour tous les inputs et les paquets suivis sur les releases github
update:
    nix flake update
    -just bump-release pkgs/artcraft-launcher.nix
    -just bump-release pkgs/t3code-nightly.nix
    -just bump-release pkgs/switchblade-darwin.nix
    -just bump-craft
    -just bump-darkline
    -just bump-bloodshot
    -just bump-tern
    -just bump-ladybird
    -just bump-paper
    -just bump-cursor
    -just bump-grok-build

# passe pkgs/cursor.nix (app bureau de grok build) a la derniere release stable.
# version et commit viennent de l'api de mise a jour cursor, qui ne donne pas
# de sha256 : l'appimage (~330 mo) est telechargee pour le calculer.
bump-cursor:
    #!/usr/bin/env bash
    set -euo pipefail
    file="{{flake}}/pkgs/cursor.nix"
    jq="$(nix build --no-link --print-out-paths --inputs-from {{flake}} nixpkgs#jq.bin)/bin/jq"
    meta=$(curl -sSfL "https://api2.cursor.sh/updates/api/download/stable/linux-x64/cursor")
    version=$("$jq" -r '.version // empty' <<<"$meta")
    commit=$("$jq" -r '.commitSha // empty' <<<"$meta")
    url=$("$jq" -r '.downloadUrl // empty' <<<"$meta")
    if ! [[ "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]] || ! [[ "$commit" =~ ^[0-9a-f]{40}$ ]]; then
        echo "cursor : reponse inattendue : $meta" >&2
        exit 1
    fi
    # l'url de pkgs/cursor.nix est rebatie depuis commit et version : elle doit
    # rester celle que donne l'api
    if [ "$url" != "https://downloads.cursor.com/production/$commit/linux/x64/Cursor-$version-x86_64.AppImage" ]; then
        echo "cursor : url inattendue : $url" >&2
        exit 1
    fi
    current=$(sed -nE 's|^ *version = "(.*)";$|\1|p' "$file")
    if [ "$version" = "$current" ]; then
        echo "cursor : deja en $version"
        exit 0
    fi
    hash=$(nix hash convert --hash-algo sha256 --to sri "$(nix-prefetch-url --type sha256 "$url")")
    sed -E -i.bak \
        -e "s|^( *version = \").*(\";)$|\\1$version\\2|" \
        -e "s|^( *commit = \").*(\";)$|\\1$commit\\2|" \
        -e "s|^( *hash = \").*(\";)$|\\1$hash\\2|" "$file"
    rm "$file.bak"
    echo "cursor : $current -> $version"

# passe pkgs/grok-build.nix a la derniere release du feed unified. version et
# sha256 (un fichier .sha256 par binaire) viennent du feed : rien a telecharger.
bump-grok-build:
    #!/usr/bin/env bash
    set -euo pipefail
    file="{{flake}}/pkgs/grok-build.nix"
    base="https://x.ai/cli/unified"
    version=$(curl -sSfL "$base/latest")
    if ! [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo "grok-build : version inattendue : $version" >&2
        exit 1
    fi
    current=$(sed -nE 's|^ *version = "(.*)";$|\1|p' "$file")
    if [ "$version" = "$current" ]; then
        echo "grok-build : deja en $version"
        exit 0
    fi
    args=(-e "s|^( *version = \").*(\";)$|\\1$version\\2|")
    for platform in linux-x86_64 macos-aarch64; do
        hex=$(curl -sSfL "$base/agent-host-$version-$platform.sha256" | cut -d' ' -f1)
        if ! [[ "$hex" =~ ^[0-9a-f]{64}$ ]]; then
            echo "grok-build $version : sha256 $platform absent" >&2
            exit 1
        fi
        hash=$(nix hash convert --hash-algo sha256 --to sri "$hex")
        # le hash est la ligne qui suit la plateforme
        args+=(-e "/platform = \"$platform\";/{" -e n -e "s|^( *hash = \").*(\";)$|\\1$hash\\2|" -e "}")
    done
    sed -E -i.bak "${args[@]}" "$file"
    rm "$file.bak"
    echo "grok-build : $current -> $version"

# passe pkgs/tern.nix a la derniere release stable.
# le service de builds donne version et id de build ; le sha256 vient du
# manifeste de la release, dont la signature est verifiee avec la cle de
# stencil (pkgs/tern-release-key.pem, celle de leur install.sh) : rien a telecharger.
bump-tern:
    #!/usr/bin/env bash
    set -euo pipefail
    file="{{flake}}/pkgs/tern.nix"
    jq="$(nix build --no-link --print-out-paths --inputs-from {{flake}} nixpkgs#jq.bin)/bin/jq"
    openssl="$(nix build --no-link --print-out-paths --inputs-from {{flake}} nixpkgs#openssl.bin)/bin/openssl"
    answer=$(curl -sSfL "https://build.stencil.so/api/products/tern/latest/linux-x86_64?channel=stable")
    version=$("$jq" -r '.build.version // empty' <<<"$answer")
    build=$("$jq" -r '.build.id // empty' <<<"$answer")
    if ! [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || ! [[ "$build" =~ ^[0-9]{8}-[0-9]{6}-[0-9a-f]+$ ]]; then
        echo "tern : reponse inattendue (version=$version build=$build)" >&2
        exit 1
    fi
    current=$(sed -nE 's|^ *version = "(.*)";$|\1|p' "$file")
    if [ "$version" = "$current" ]; then
        echo "tern : deja en $version"
        exit 0
    fi
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    curl -sSfL -o "$tmp/manifest" "https://build.stencil.so/web/tern/$version/tern-build-manifest.txt"
    curl -sSfL -o "$tmp/sig" "https://build.stencil.so/web/tern/$version/tern-build-manifest.txt.sig"
    { printf 'stencil.build-manifest.v1\n'; cat "$tmp/manifest"; } > "$tmp/message"
    if ! "$openssl" dgst -sha256 -verify "{{flake}}/pkgs/tern-release-key.pem" -signature "$tmp/sig" "$tmp/message" >/dev/null; then
        echo "tern $version : signature du manifeste invalide" >&2
        exit 1
    fi
    if ! grep -qx "version $version" "$tmp/manifest" || ! grep -qx "channel stable" "$tmp/manifest"; then
        echo "tern $version : le manifeste signe n'est pas celui de la $version stable" >&2
        exit 1
    fi
    signed() { awk -v n="$1" '$1 == "file" && $5 == n { print $2 }' "$tmp/manifest"; }
    hex=$(signed "Tern-$version-linux-x86_64.tar.gz")
    if ! [[ "$hex" =~ ^[0-9a-f]{64}$ ]]; then
        echo "tern $version : sha256 absent du manifeste" >&2
        exit 1
    fi
    sed -E -i.bak \
        -e "s|^( *version = \").*(\";)$|\\1$version\\2|" \
        -e "s|^( *build = \").*(\";)$|\\1$build\\2|" \
        -e "s|^( *sha256 = \").*(\";)$|\\1$hex\\2|" "$file"
    rm "$file.bak"
    echo "tern : $current -> $version"

# passe pkgs/darkline.nix et pkgs/darkline-darwin.nix a la derniere release
# d'anomaly (stable si publiee, sinon dev). version et sha256 viennent des
# manifestes json : rien a telecharger.
bump-darkline:
    #!/usr/bin/env bash
    set -euo pipefail
    linux_file="{{flake}}/pkgs/darkline.nix"
    darwin_file="{{flake}}/pkgs/darkline-darwin.nix"
    jq="$(nix build --no-link --print-out-paths --inputs-from {{flake}} nixpkgs#jq.bin)/bin/jq"
    base="https://anoma.ly/release/darkline"
    channel="stable"
    status=$(curl -sSL -o /dev/null -w '%{http_code}' "$base/desktop/stable.json" || true)
    if [ "$status" = "404" ]; then
        channel="dev"
    elif [ "$status" != "200" ]; then
        echo "darkline : stable.json injoignable (HTTP ${status:-none})" >&2
        exit 1
    fi
    desktop=$(curl -sSfL "$base/desktop/$channel.json")
    cli=$(curl -sSfL "$base/cli/$channel.json")
    version=$("$jq" -r '.release.version // empty' <<<"$desktop")
    cli_version=$("$jq" -r '.release.version // empty' <<<"$cli")
    if ! [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9.-]+)?$ ]] || [ "$version" != "$cli_version" ]; then
        echo "darkline : versions inattendues (desktop=$version cli=$cli_version)" >&2
        exit 1
    fi
    current_linux=$(sed -nE 's|^ *version = "(.*)";$|\1|p' "$linux_file")
    current_darwin=$(sed -nE 's|^ *version = "(.*)";$|\1|p' "$darwin_file")
    if [ "$version" = "$current_linux" ] && [ "$version" = "$current_darwin" ]; then
        echo "darkline : deja en $version ($channel)"
        exit 0
    fi
    deb_hex=$("$jq" -r '.release.targets["linux-x64-deb"].sha256 // empty' <<<"$desktop")
    app_hex=$("$jq" -r '.release.targets["macos-arm64"].sha256 // empty' <<<"$desktop")
    cli_hex=$("$jq" -r '.release.targets["macos-arm64"].sha256 // empty' <<<"$cli")
    for hex in "$deb_hex" "$app_hex" "$cli_hex"; do
        if ! [[ "$hex" =~ ^[0-9a-f]{64}$ ]]; then
            echo "darkline $version : sha256 manquant ou invalide" >&2
            exit 1
        fi
    done
    sed -E -i.bak \
        -e "s|^( *version = \").*(\";)$|\\1$version\\2|" \
        -e "s|^( *debSha256 = \").*(\";)$|\\1$deb_hex\\2|" "$linux_file"
    rm "$linux_file.bak"
    sed -E -i.bak \
        -e "s|^( *version = \").*(\";)$|\\1$version\\2|" \
        -e "s|^( *appSha256 = \").*(\";)$|\\1$app_hex\\2|" \
        -e "s|^( *cliSha256 = \").*(\";)$|\\1$cli_hex\\2|" "$darwin_file"
    rm "$darwin_file.bak"
    echo "darkline : $current_linux -> $version ($channel)"

# passe pkgs/bloodshot.nix a la derniere release stable d'anomaly. version et
# sha256 (linux et macos) viennent du manifeste json : rien a telecharger.
bump-bloodshot:
    #!/usr/bin/env bash
    set -euo pipefail
    file="{{flake}}/pkgs/bloodshot.nix"
    jq="$(nix build --no-link --print-out-paths --inputs-from {{flake}} nixpkgs#jq.bin)/bin/jq"
    manifest=$(curl -sSfL "https://anoma.ly/release/bloodshot/cli/stable.json")
    version=$("$jq" -r '.release.version // empty' <<<"$manifest")
    if ! [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        echo "bloodshot : version inattendue : $version" >&2
        exit 1
    fi
    current=$(sed -nE 's|^ *version = "(.*)";$|\1|p' "$file")
    if [ "$version" = "$current" ]; then
        echo "bloodshot : deja en $version"
        exit 0
    fi
    linux_hex=$("$jq" -r '.release.targets["linux-x64"].sha256 // empty' <<<"$manifest")
    darwin_hex=$("$jq" -r '.release.targets["macos-arm64"].sha256 // empty' <<<"$manifest")
    for hex in "$linux_hex" "$darwin_hex"; do
        if ! [[ "$hex" =~ ^[0-9a-f]{64}$ ]]; then
            echo "bloodshot $version : sha256 manquant ou invalide" >&2
            exit 1
        fi
    done
    sed -E -i.bak \
        -e "s|^( *version = \").*(\";)$|\\1$version\\2|" \
        -e "s|^( *linuxSha256 = \").*(\";)$|\\1$linux_hex\\2|" \
        -e "s|^( *darwinSha256 = \").*(\";)$|\\1$darwin_hex\\2|" "$file"
    rm "$file.bak"
    echo "bloodshot : $current -> $version"

# passe pkgs/ladybird.nix et pkgs/ladybird-darwin.nix a la derniere release.
# version et sha256 mac viennent de download.ladybird.org/releases.json, le
# sha256 du .deb 24.04 de l'index apt : rien a telecharger.
bump-ladybird:
    #!/usr/bin/env bash
    set -euo pipefail
    linux_file="{{flake}}/pkgs/ladybird.nix"
    darwin_file="{{flake}}/pkgs/ladybird-darwin.nix"
    jq="$(nix build --no-link --print-out-paths --inputs-from {{flake}} nixpkgs#jq.bin)/bin/jq"
    rel=$(curl -sSfL "https://download.ladybird.org/releases.json")
    version=$("$jq" -r '.releases[0].version // empty' <<<"$rel")
    if ! [[ "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]]; then
        echo "ladybird : version inattendue : $version" >&2
        exit 1
    fi
    current_linux=$(sed -nE 's|^ *version = "(.*)";$|\1|p' "$linux_file")
    current_darwin=$(sed -nE 's|^ *version = "(.*)";$|\1|p' "$darwin_file")
    if [ "$version" = "$current_linux" ] && [ "$version" = "$current_darwin" ]; then
        echo "ladybird : deja en $version"
        exit 0
    fi
    darwin_hex=$("$jq" -r '.releases[0].downloads[] | select(.platform == "macOS" and .architecture == "arm64") | .sha256' <<<"$rel" | head -n1)
    linux_hex=$(curl -sSfL "https://apt.ladybird.org/dists/noble/main/binary-amd64/Packages" \
        | awk -v f="pool/main/l/ladybird/ladybird_${version}-1~ubuntu24.04_amd64.deb" '
            /^Filename: / { match_pkg = ($2 == f) }
            match_pkg && /^SHA256: / { print $2; exit }
        ')
    if [ -z "$linux_hex" ] || [ -z "$darwin_hex" ]; then
        echo "ladybird $version : sha256 linux ou darwin absent" >&2
        exit 1
    fi
    linux_hash=$(nix hash convert --hash-algo sha256 --to sri "$linux_hex")
    darwin_hash=$(nix hash convert --hash-algo sha256 --to sri "$darwin_hex")
    sed -E -i.bak \
        -e "s|^( *version = \").*(\";)$|\\1$version\\2|" \
        -e "s|^( *hash = \").*(\";)$|\\1$linux_hash\\2|" "$linux_file"
    rm "$linux_file.bak"
    sed -E -i.bak \
        -e "s|^( *version = \").*(\";)$|\\1$version\\2|" \
        -e "s|^( *hash = \").*(\";)$|\\1$darwin_hash\\2|" "$darwin_file"
    rm "$darwin_file.bak"
    echo "ladybird : $current_linux -> $version"

# passe pkgs/paper-desktop.nix a la derniere release. version, build todesktop
# et sha256 viennent de l'index apt de paper : rien a telecharger.
bump-paper:
    #!/usr/bin/env bash
    set -euo pipefail
    file="{{flake}}/pkgs/paper-desktop.nix"
    entry=$(curl -sSfL "https://download.paper.design/apt/dists/stable/main/binary-amd64/Packages" \
        | awk '/^Package: paper$/ { p = 1 } p && /^(Filename|SHA256): / { print $2 } p && /^$/ { exit }')
    filename=$(sed -n 1p <<<"$entry")
    hex=$(sed -n 2p <<<"$entry")
    if ! [[ "$filename" =~ ^paper-desktop-([0-9]+(\.[0-9]+)+)-build-([a-z0-9]+)-amd64\.deb$ ]] || [ -z "$hex" ]; then
        echo "paper : entree apt inattendue : $filename" >&2
        exit 1
    fi
    version=${BASH_REMATCH[1]}
    build=${BASH_REMATCH[3]}
    current=$(sed -nE 's|^ *version = "(.*)";$|\1|p' "$file")
    current_build=$(sed -nE 's|^ *build = "(.*)";$|\1|p' "$file")
    if [ "$version" = "$current" ] && [ "$build" = "$current_build" ]; then
        echo "paper : deja en $version"
        exit 0
    fi
    hash=$(nix hash convert --hash-algo sha256 --to sri "$hex")
    sed -E -i.bak \
        -e "s|^( *version = \").*(\";)$|\\1$version\\2|" \
        -e "s|^( *build = \").*(\";)$|\\1$build\\2|" \
        -e "s|^( *hash = \").*(\";)$|\\1$hash\\2|" "$file"
    rm "$file.bak"
    echo "paper : $current -> $version"

# passe les apps craft de pkgs/craft-apps.json a leur derniere release github.
# les hashes du tarball linux et du dmg mac viennent du SHA256SUMS.txt de la
# release : rien a telecharger. releases/latest ignore les pre-releases. le
# fichier n'est reecrit qu'a la fin : une app en echec n'ecrit rien.
bump-craft:
    #!/usr/bin/env bash
    set -euo pipefail
    file="{{flake}}/pkgs/craft-apps.json"
    jq="$(nix build --no-link --print-out-paths --inputs-from {{flake}} nixpkgs#jq.bin)/bin/jq"
    json=$(cat "$file")
    # une requete par app, toutes en parallele : urlnum rend chaque reponse a son app
    urls=()
    for repo in $("$jq" -r 'keys[] as $id | .[$id].repo' <<<"$json"); do
        urls+=(-o /dev/null "https://github.com/$repo/releases/latest")
    done
    answers=$(curl -sSfL --parallel --parallel-max 8 -w '%{urlnum} %{url_effective}\n' "${urls[@]}")
    n=0
    for id in $("$jq" -r 'keys[]' <<<"$json"); do
        repo=$("$jq" -r --arg id "$id" '.[$id].repo' <<<"$json")
        current=$("$jq" -r --arg id "$id" '.[$id].version' <<<"$json")
        latest=$(awk -v n="$n" '$1 == n { print $2 }' <<<"$answers")
        n=$((n + 1))
        version=${latest##*/v}
        if ! [[ "$version" =~ ^[0-9]+(\.[0-9]+)+$ ]]; then
            echo "$repo : tag inattendu : $latest" >&2
            exit 1
        fi
        if [ "$version" = "$current" ]; then
            echo "$id : deja en $version"
            continue
        fi
        sums=$(curl -sSfL "https://github.com/$repo/releases/download/v$version/SHA256SUMS.txt")
        sum() { awk -v f="$1" '$2 == f || $2 == "*" f { print $1 }' <<<"$sums"; }
        linux=$(sum "$id-$version-linux-x86_64.tar.gz")
        darwin=$(sum "$id-$version-macos-universal.dmg")
        if [ -z "$linux" ] || [ -z "$darwin" ]; then
            echo "$repo $version : tarball linux ou dmg absent de SHA256SUMS.txt" >&2
            exit 1
        fi
        json=$("$jq" --arg id "$id" --arg v "$version" \
            --arg l "$(nix hash convert --hash-algo sha256 --to sri "$linux")" \
            --arg d "$(nix hash convert --hash-algo sha256 --to sri "$darwin")" \
            '.[$id] += { version: $v, linux: $l, darwin: $d }' <<<"$json")
        echo "$id : $current -> $version"
    done
    printf '%s\n' "$json" > "$file"

# passe un paquet de pkgs/ a la derniere release github : reecrit version et hash.
# releases/latest ignore les pre-releases : un paquet en version -nightly. prend
# la derniere nightly de la liste. un tag sans `v` (`launcher@0.2.69`) vient d'un
# monorepo : releases/latest peut y etre un autre produit, donc on prend le
# dernier tag a ce prefixe. seul le hash qui suit l'url github change. rien
# n'est ecrit si le telechargement echoue.
bump-release file:
    #!/usr/bin/env bash
    set -euo pipefail
    file="{{file}}"
    template=$(sed -nE 's|^ *url = "(https://github\.com/.*)";$|\1|p' "$file")
    if [ -z "$template" ] || [ "$(printf '%s\n' "$template" | wc -l)" -ne 1 ]; then
        echo "$file : il faut une seule url github" >&2
        exit 1
    fi
    repo=$(printf '%s\n' "$template" | cut -d/ -f4-5)
    current=$(sed -nE 's|^ *version = "(.*)";$|\1|p' "$file")
    prefix=$(printf '%s\n' "$template" | sed -nE 's|.*/releases/download/(.*)\$\{finalAttrs\.version\}/.*|\1|p')
    if [[ "$current" == *-nightly.* ]]; then
        latest=$(curl -sSfL "https://api.github.com/repos/$repo/releases?per_page=30" | grep -oE '"tag_name": *"v[^"]*-nightly\.[^"]*"' | sed -n 1p | cut -d'"' -f4 || true)
        pattern='^[0-9]+(\.[0-9]+)+-nightly\.[0-9]+\.[0-9]+$'
    elif [ "$prefix" != v ]; then
        latest=$(curl -sSfL "https://api.github.com/repos/$repo/releases?per_page=100" | grep -oE "\"tag_name\": *\"${prefix}[0-9][^\"]*\"" | sed -n 1p | cut -d'"' -f4 || true)
        pattern='^[0-9]+(\.[0-9]+)+$'
    else
        latest=$(curl -sSfL -o /dev/null -w '%{url_effective}' "https://github.com/$repo/releases/latest")
        pattern='^[0-9]+(\.[0-9]+)+$'
    fi
    version=${latest##*/v}
    version=${version#v}
    version=${version#"$prefix"}
    if ! [[ "$version" =~ $pattern ]]; then
        echo "$repo : tag inattendu : $latest" >&2
        exit 1
    fi
    if [ "$version" = "$current" ]; then
        echo "$file : deja en $version"
        exit 0
    fi
    url=${template//'${finalAttrs.version}'/$version}
    hash=$(nix hash convert --hash-algo sha256 --to sri "$(nix-prefetch-url --type sha256 "$url")")
    sed -E -i.bak -e "s|^( *version = \").*(\";)$|\\1$version\\2|" -e "\\|^ *url = \"https://github\\.com/|,\\|^ *hash = |s|^( *hash = \").*(\";)$|\\1$hash\\2|" "$file"
    rm "$file.bak"
    echo "$file : $current -> $version"
