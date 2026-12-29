# supprime les dossiers de build cargo de bubbleton inutilises depuis MAX_AGE_DAYS jours.
# lance par le timer utilisateur bubbleton-target-clean sur games.

max_age_days=${MAX_AGE_DAYS:-5}
max_age_min=$((max_age_days * 1440))
cache_home=${XDG_CACHE_HOME:-$HOME/.cache}
dry_run=${DRY_RUN:-0}

is_cargo_target() {
    local dir=$1
    [ -d "$dir" ] && [ ! -L "$dir" ] || return 1
    [ ! -e "$dir/.git" ] || return 1
    if [ ! -f "$dir/.rustc_info.json" ]; then
        [ -f "$dir/CACHEDIR.TAG" ] && grep -qxF 'Signature: 8a477f597d28d172789f06886806bc55' "$dir/CACHEDIR.TAG" || return 1
    fi
    [ -d "$dir/debug" ] || [ -d "$dir/release" ]
}

is_stale() {
    local dir=$1 recent
    # /home est monte avec noatime : on regarde la date de modification la plus recente.
    recent=$(find "$dir" -mmin "-$max_age_min" -print -quit) || return 1
    [ -z "$recent" ]
}

live_paths_loaded=0
live_paths=""

load_live_paths() {
    if [ "$live_paths_loaded" -eq 1 ]; then
        return 0
    fi
    live_paths=$(find /proc/[0-9]* -maxdepth 2 \( -name cwd -o -path '/proc/[0-9]*/fd/*' \) -printf '%l\n' 2>/dev/null || true)
    live_paths_loaded=1
}

is_in_use() {
    local dir real path
    dir=$1
    real=$(realpath -m "$dir")
    load_live_paths
    while IFS= read -r path; do
        [ -n "$path" ] || continue
        case "$path" in
            "$dir" | "$dir/"* | "$real" | "$real/"*) return 0 ;;
        esac
    done <<<"$live_paths"
    return 1
}

prune_target() {
    local dir=$1
    is_cargo_target "$dir" || return 0
    is_stale "$dir" || return 0
    if is_in_use "$dir"; then
        printf 'skip (in use): %s\n' "$dir"
        return 0
    fi
    if [ "$dry_run" = 1 ]; then
        printf 'dry-run remove: %s\n' "$dir"
        return 0
    fi
    printf 'remove: %s\n' "$dir"
    rm -rf -- "$dir"
}

scan_cache_root() {
    local root=$1 d1 d2
    [ -d "$root" ] || return 0
    shopt -s nullglob
    for d1 in "$root"/*; do
        [ -d "$d1" ] && [ ! -L "$d1" ] || continue
        if is_cargo_target "$d1"; then
            prune_target "$d1"
        elif [ ! -e "$d1/.git" ]; then
            for d2 in "$d1"/*; do
                prune_target "$d2"
            done
        fi
    done
}

scan_cache_root "$cache_home/bubbleton-target"
scan_cache_root "$cache_home/bubbleton-agents"

shopt -s nullglob
for wt_target in \
    "$HOME/Projects/rusty-rea/bubbleton/.claude/worktrees"/*/target \
    "$HOME/.t3/worktrees/rusty-rea"/*/bubbleton/target \
    "$HOME/.t3/worktrees/Bubbleton"/*/target; do
    prune_target "$wt_target"
done
