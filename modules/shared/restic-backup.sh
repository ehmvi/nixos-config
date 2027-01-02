# sauvegarde chiffree de l'historique des agents et de l'etat local vers pi5.
# les variables RESTIC_BACKUP_* ont des defauts poses par le module nix de l'hote.
set -euo pipefail

host="${RESTIC_BACKUP_HOST:?RESTIC_BACKUP_HOST manquant}"
remote_host="${RESTIC_BACKUP_REMOTE_HOST:?RESTIC_BACKUP_REMOTE_HOST manquant}"
remote_user="${RESTIC_BACKUP_REMOTE_USER:?RESTIC_BACKUP_REMOTE_USER manquant}"
remote_base="${RESTIC_BACKUP_REMOTE_BASE:?RESTIC_BACKUP_REMOTE_BASE manquant}"
ssh_key="${HOME}/${RESTIC_BACKUP_SSH_KEY_REL:?RESTIC_BACKUP_SSH_KEY_REL manquant}"
password_file="${HOME}/${RESTIC_BACKUP_PASSWORD_FILE_REL:?RESTIC_BACKUP_PASSWORD_FILE_REL manquant}"

log() { printf '%s restic-backup[%s]: %s\n' "$(date '+%F %T')" "$host" "$*" >&2; }

if [ ! -s "$password_file" ]; then
  log "mot de passe absent ($password_file), sauvegarde ignoree"
  exit 0
fi

if [ ! -r "$ssh_key" ]; then
  log "cle ssh absente ou illisible ($ssh_key)"
  exit 1
fi

sftp_cmd="ssh -i ${ssh_key} -o BatchMode=yes -o ConnectTimeout=10 -o IdentitiesOnly=yes ${remote_user}@${remote_host} -s sftp"
repo="sftp:${remote_user}@${remote_host}:${remote_base}/restic/${host}"

# avec des arguments, on passe la commande telle quelle a restic (snapshots, restore, check...)
if [ "$#" -gt 0 ]; then
  exec restic -r "$repo" --password-file "$password_file" -o "sftp.command=${sftp_cmd}" "$@"
fi

# verrou portable (linux + macos) pour eviter deux sauvegardes en parallele
cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}"
mkdir -p "$cache_dir"
lock_dir="${cache_dir}/restic-backup.lock"
stage_dir="${cache_dir}/restic-backup-stage"

if ! mkdir "$lock_dir" 2>/dev/null; then
  if [ -f "${lock_dir}/pid" ]; then
    old_pid=$(cat "${lock_dir}/pid" 2>/dev/null || true)
    if [ -n "$old_pid" ] && kill -0 "$old_pid" 2>/dev/null; then
      log "sauvegarde deja en cours (pid $old_pid)"
      exit 0
    fi
  fi
  rm -rf "$lock_dir"
  mkdir "$lock_dir"
fi
printf '%s\n' "$$" > "${lock_dir}/pid"

cleanup() {
  rm -rf "$stage_dir" "$lock_dir"
}
trap cleanup EXIT

# verifie que pi5 repond avant de copier plusieurs gigaoctets en local
if ! ssh -i "$ssh_key" -o BatchMode=yes -o ConnectTimeout=10 -o IdentitiesOnly=yes "${remote_user}@${remote_host}" true 2>/dev/null; then
  if [ "$(uname)" = "Darwin" ]; then
    log "pi5 injoignable ($remote_host), sortie propre hors ligne"
    exit 0
  fi
  log "pi5 injoignable ($remote_host)"
  exit 1
fi

# copie coherente des bases sqlite actives (wal) via .backup, puis verification rapide
rm -rf "$stage_dir"
mkdir -p "$stage_dir"

stage_sqlite() {
  local src="$1"
  local dst="$2"
  [ -f "$src" ] || return 0
  mkdir -p "$(dirname "$dst")"
  sqlite3 "$src" ".timeout 10000" ".backup '${dst}'"
  if ! sqlite3 "$dst" "PRAGMA quick_check;" | grep -qx ok; then
    log "integrite sqlite en echec sur $src"
    return 1
  fi
}

stage_sqlite "${HOME}/.t3/userdata/statev2.sqlite" "${stage_dir}/t3/statev2.sqlite"
stage_sqlite "${HOME}/.t3-nightly/userdata/statev2.sqlite" "${stage_dir}/t3-nightly/statev2.sqlite"
stage_sqlite "${HOME}/.local/share/opencode/opencode.db" "${stage_dir}/opencode/opencode.db"
stage_sqlite "${HOME}/.omp/agent/agent.db" "${stage_dir}/omp/agent.db"
stage_sqlite "${HOME}/.omp/agent/history.db" "${stage_dir}/omp/history.db"

for flavor in ".t3" ".t3-nightly"; do
  ag_root="${HOME}/${flavor}/userdata/providers/antigravity"
  if [ -d "$ag_root" ]; then
    while IFS= read -r -d '' db; do
      rel="${db#"$ag_root"/}"
      stage_sqlite "$db" "${stage_dir}/antigravity/${flavor#.}/${rel}"
    done < <(find "$ag_root" -maxdepth 3 -name 'conversation_summaries.db' -print0 2>/dev/null)
  fi
done

candidates=(
  "$stage_dir"
  "${HOME}/.t3/userdata"
  "${HOME}/.t3-nightly/userdata"
  "${HOME}/.codex/sessions"
  "${HOME}/.codex/archived_sessions"
  "${HOME}/.codex/session_index.jsonl"
  "${HOME}/.codex/config.toml"
  "${HOME}/.codex/generated_images"
  "${HOME}/.codex/skills"
  "${HOME}/.codex/prompts"
  "${HOME}/.codex/memories"
  "${HOME}/.grok/sessions"
  "${HOME}/.grok/memory-v2"
  "${HOME}/.grok/config.toml"
  "${HOME}/.local/share/opencode/snapshot"
  "${HOME}/.omp/agent/sessions"
  "${HOME}/.omp/agent/terminal-sessions"
  "${HOME}/.omp/agent/config.yml"
  "${HOME}/.optmem"
  "${HOME}/.agents/skills"
  "${HOME}/code/ai-bench"
  "${HOME}/code/archives"
  "${HOME}/.config/Bubbleton"
  "${HOME}/Documents/Bubbleton"
)

paths=()
for p in "${candidates[@]}"; do
  if [ -e "$p" ]; then
    paths+=("$p")
  fi
done

if [ "${#paths[@]}" -eq 0 ]; then
  log "aucun chemin a sauvegarder"
  exit 0
fi

# initialise le depot au premier passage si besoin (code 10 = depot absent)
set +e
restic -r "$repo" --password-file "$password_file" -o "sftp.command=${sftp_cmd}" cat config >/dev/null 2>&1
rc=$?
set -e
case "$rc" in
  0) ;;
  10)
    log "initialisation du depot $repo"
    restic -r "$repo" --password-file "$password_file" -o "sftp.command=${sftp_cmd}" init
    ;;
  *)
    log "impossible d'ouvrir le depot $repo (code $rc)"
    exit "$rc"
    ;;
esac

# exclusions strictes : jamais de secrets/tokens, ni de bases wal brutes deja copiees, ni de caches
excludes=(
  "--exclude" "**/.t3/userdata/secrets"
  "--exclude" "**/.t3-nightly/userdata/secrets"
  "--exclude" "**/antigravity-oauth-token"
  "--exclude" "**/acp_token.json"
  "--exclude" "**/auth.json*"
  "--exclude" "**/.credentials*"
  "--exclude" "**/.env"
  "--exclude" "**/.env.*"
  "--exclude" "**/mcp-oauth-locks"
  "--exclude" "**/.t3/userdata/statev2.sqlite*"
  "--exclude" "**/.t3-nightly/userdata/statev2.sqlite*"
  "--exclude" "**/.t3/userdata/providers/**/conversation_summaries.db*"
  "--exclude" "**/.t3-nightly/userdata/providers/**/conversation_summaries.db*"
  "--exclude" "**/.t3/userdata/logs"
  "--exclude" "**/.t3-nightly/userdata/logs"
  "--exclude" "**/.t3/userdata/speech"
  "--exclude" "**/.t3-nightly/userdata/speech"
  "--exclude" "**/.t3/userdata/browser-artifacts"
  "--exclude" "**/.t3-nightly/userdata/browser-artifacts"
  "--exclude" "**/.t3/userdata/usage-*-cache*"
  "--exclude" "**/.t3-nightly/userdata/usage-*-cache*"
  "--exclude" "**/antigravity-acp/cache"
  "--exclude" "**/antigravity-acp/log"
  "--exclude" "**/antigravity-acp/bin"
  "--exclude" "**/antigravity-acp/builtin"
  "--exclude" "**/antigravity-acp/crashes"
  "--exclude" "**/antigravity-acp/daemon"
  "--exclude" "**/antigravity-acp/media_cas"
  "--exclude" "**/antigravity-acp/persistent_terminals"
  "--exclude" "**/antigravity-acp/plugin_cli_shims"
  "--exclude" "*.lock"
  "--exclude" "*-wal"
  "--exclude" "*-shm"
  "--exclude" ".DS_Store"
)

log "demarrage de la sauvegarde (${#paths[@]} chemins)"
restic -r "$repo" --password-file "$password_file" -o "sftp.command=${sftp_cmd}" \
  backup \
  --host "$host" \
  --tag agent-history \
  --compression auto \
  --exclude-caches \
  "${excludes[@]}" \
  "${paths[@]}"

# retention sur 12 mois (au-dela des 6 mois demandes pour l'historique d'agents)
restic -r "$repo" --password-file "$password_file" -o "sftp.command=${sftp_cmd}" \
  forget \
  --host "$host" \
  --tag agent-history \
  --keep-daily 14 \
  --keep-weekly 8 \
  --keep-monthly 12 \
  --prune

# verification legere du depot chaque dimanche
if [ "$(date +%u)" = "7" ]; then
  log "verification hebdomadaire du depot (5 %)"
  restic -r "$repo" --password-file "$password_file" -o "sftp.command=${sftp_cmd}" \
    check --read-data-subset=5%
fi

# marqueur de succes sur pi5 (meme format que homelab/backup)
ts=$(date -u '+%Y-%m-%dT%H:%M:%SZ')
ssh -i "$ssh_key" -o BatchMode=yes -o ConnectTimeout=10 -o IdentitiesOnly=yes "${remote_user}@${remote_host}" \
  "mkdir -p '${remote_base}/status/${host}' && printf '{\"ts\":\"%s\",\"host\":\"%s\"}\n' '${ts}' '${host}' > '${remote_base}/status/${host}/last-success.tmp' && mv '${remote_base}/status/${host}/last-success.tmp' '${remote_base}/status/${host}/last-success'" \
  || log "avertissement : marqueur last-success non ecrit sur pi5"

log "sauvegarde terminee"
