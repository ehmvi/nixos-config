# autodeploy : applique sur cet hote le dernier commit de main (docs/ci.md).
# reglages passes par l'environnement (modules/programs/autodeploy.nix) :
# REPO_URL, SSH_KEY, HOST, DESKTOP_USER, GATED_UNITS, STATE_DIR.
#
# en direct (switch) si rien ne bloque, sinon prepare pour le prochain
# demarrage (boot). bloquent : un jeu lance (gamemode) ou un service de
# GATED_UNITS que le switch arreterait ou redemarrerait.

state=$STATE_DIR
repo=$state/repo.git
profile=/nix/var/nix/profiles/system

# une ligne dans le journal, et la meme dans $state/status pour `just deploy-status`
say() {
    printf '%s\n' "$*"
    printf '%s %s\n' "$(date '+%F %T')" "$*" >"$state/status"
}

# depot nu local : forgejo est prive, on le lit avec la cle de deploiement
export GIT_SSH_COMMAND="ssh -i $SSH_KEY -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=10"
if [ ! -d "$repo" ]; then
    git init --quiet --bare "$repo"
fi
if ! git -C "$repo" fetch --quiet "$REPO_URL" '+refs/heads/main:refs/heads/main'; then
    say "hors ligne : forgejo injoignable"
    exit 0
fi
rev=$(git -C "$repo" rev-parse refs/heads/main)
short=${rev:0:12}

# un commit qui a deja ete annule n'est pas retente : on attend le suivant
if [ "$(cat "$state/failed" 2>/dev/null || true)" = "$rev" ]; then
    say "$short a ete annule au dernier essai, en attente d'un nouveau commit"
    exit 0
fi

# une evaluation par commit, pas a chaque passage. le build de la ci est
# deja dans le store : nix le retrouve sans rien compiler. result est une
# racine gc : le systeme cible survit au nettoyage du store.
if [ "$(cat "$state/built-rev" 2>/dev/null || true)" = "$rev" ] && [ -e "$state/result" ]; then
    target=$(readlink -f "$state/result")
else
    # un main qui ne se construit pas est retente toutes les 10 min, pas a chaque passage
    if [ "$(cat "$state/build-failed" 2>/dev/null || true)" = "$rev" ] &&
        [ $(($(date +%s) - $(date -r "$state/build-failed" +%s))) -lt 600 ]; then
        say "$short ne se construit pas, prochain essai dans 10 min au plus"
        exit 0
    fi
    if ! target=$(nix build --print-out-paths --out-link "$state/result" \
        "git+file://$repo?ref=main&rev=$rev#nixosConfigurations.$HOST.config.system.build.toplevel"); then
        printf '%s\n' "$rev" >"$state/build-failed"
        say "$short ne se construit pas"
        exit 1
    fi
    printf '%s\n' "$rev" >"$state/built-rev"
fi

current=$(readlink -f /run/current-system)
staged=$(readlink -f "$profile")
# deployed : le dernier systeme pose par autodeploy. au premier lancement,
# le systeme en place sert de reference.
deployed=$(cat "$state/deployed" 2>/dev/null || true)
if [ -z "$deployed" ]; then
    deployed=$staged
    printf '%s\n' "$deployed" >"$state/deployed"
fi

# le profil a change sans autodeploy : un `just switch` a la main. on ne
# l'ecrase pas. reprise seule quand main donne le meme systeme (le test a
# ete pousse), ou avec `just resume`.
if [ "$staged" != "$deployed" ]; then
    if [ "$staged" = "$target" ]; then
        printf '%s\n' "$target" >"$state/deployed"
    else
        say "pause : un systeme applique a la main n'est pas celui de main ($short). just resume pour reprendre"
        exit 0
    fi
fi

if [ "$current" = "$target" ]; then
    say "a jour : $short"
    exit 0
fi

stage() {
    if [ "$(readlink -f "$profile")" != "$target" ]; then
        nix-env --profile "$profile" --set "$target"
        "$target/bin/switch-to-configuration" boot
    fi
    printf '%s\n' "$target" >"$state/deployed"
}

reasons=()
# gamemode tourne dans la session de l'utilisateur : on interroge son bus
uid=$(id -u "$DESKTOP_USER")
if [ -S "/run/user/$uid/bus" ]; then
    gamemode=$(runuser -u "$DESKTOP_USER" -- env DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" gamemoded -s 2>/dev/null || true)
    if [[ $gamemode == *"is active"* ]]; then
        reasons+=("un jeu tourne")
    fi
fi
# dry-activate liste ce que le switch arreterait ou redemarrerait, sans rien toucher.
# inutile si un jeu tourne : le switch attend deja. une reponse bloquante est gardee
# dans $state/gated : le minuteur passe chaque minute, et rien ne change tant que le
# systeme en place et la cible sont les memes.
if [ "${#reasons[@]}" -eq 0 ]; then
    if [ "$(sed -n 1p "$state/gated" 2>/dev/null || true)" = "$current $target" ]; then
        mapfile -t reasons < <(sed 1d "$state/gated")
    else
        affected=$("$target/bin/switch-to-configuration" dry-activate 2>&1 |
            sed -n -E 's/^would (stop|restart) the following units: //p' | tr ',' '\n' | tr -d ' ' || true)
        for unit in $GATED_UNITS; do
            if grep -qxF "$unit" <<<"$affected"; then
                reasons+=("redemarrerait $unit")
            fi
        done
        if [ "${#reasons[@]}" -gt 0 ]; then
            printf '%s\n' "$current $target" "${reasons[@]}" >"$state/gated"
        fi
    fi
fi

if [ "${#reasons[@]}" -gt 0 ]; then
    stage
    say "$short pret pour le prochain demarrage ($(IFS=,; printf '%s' "${reasons[*]}"))"
    exit 0
fi

failed_units() {
    systemctl list-units --state=failed --plain --no-legend | awk '{print $1}' | sort
}
failed_before=$(failed_units)

# sain : tailscale tourne (acces a distance) et aucune unite n'est tombee
# a cause du switch. une unite deja en echec avant ne compte pas.
healthy() {
    systemctl is-active --quiet tailscaled.service || return 1
    tailscale status >/dev/null 2>&1 || return 1
    [ -z "$(comm -13 <(printf '%s\n' "$failed_before") <(failed_units))" ]
}

nix-env --profile "$profile" --set "$target"
printf '%s\n' "$target" >"$state/deployed"
code=0
"$target/bin/switch-to-configuration" switch || code=$?

# 4 : des unites n'ont pas demarre, healthy dit si c'est nouveau. tout
# autre code est un switch casse.
ok=false
if [ "$code" -eq 0 ] || [ "$code" -eq 4 ]; then
    for _ in $(seq 24); do
        if healthy; then
            ok=true
            break
        fi
        sleep 5
    done
fi

if ! $ok; then
    nix-env --profile "$profile" --set "$current"
    "$current/bin/switch-to-configuration" switch || true
    printf '%s\n' "$current" >"$state/deployed"
    printf '%s\n' "$rev" >"$state/failed"
    say "$short annule : le systeme n'etait pas sain apres le switch, retour a la version precedente"
    exit 1
fi

say "deploye : $short"
