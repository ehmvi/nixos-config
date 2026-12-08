# CI sur games (runner Forgejo)

`check.yml` (GitHub) évalue les trois hôtes sans rien compiler. `.forgejo/workflows/build.yml` compile vraiment le système de `games`, sur `games` lui-même, à chaque push sur `main` ou sur une branche `update/...`. Le résultat reste dans le store de `games`.

Le runner est déclaré dans `modules/programs/forgejo-runner.nix`. Son label `games:host` fait tourner les jobs directement sur l'hôte, sans conteneur, avec le Nix du système : les builds passent par le démon, donc en priorité CPU idle. Un seul job tourne à la fois.

## Mise en place (une fois)

### 1. Créer le runner dans Forgejo

Au niveau du dépôt, pas du compte : seul `nixos-config` doit pouvoir lancer du code sur `games`.

`https://forge.fyrr.me/ehmvi/nixos-config/settings/actions/runners` → Créer un nouveau runner. Nom : `games`. Forgejo affiche alors un UUID et un jeton ; le jeton n'est montré qu'une fois.

### 2. Ranger le jeton sur games

Dans nushell. `input -s` lit le jeton sans l'afficher ni le garder dans l'historique :

```nu
sudo install -d -m 700 /var/lib/secrets
input -s "token : " | sudo tee /var/lib/secrets/forgejo-runner-games | ignore
sudo chmod 600 /var/lib/secrets/forgejo-runner-games
```

Le jeton n'entre jamais dans le dépôt : systemd le lit au démarrage (`LoadCredential`).

### 3. Mettre l'UUID dans le module

`uuid` dans `modules/programs/forgejo-runner.nix`. Ce n'est pas un secret : sans le jeton, il ne permet rien. Puis `just switch` sur `games`.

Vérifier : `systemctl status forgejo-runner-games` est actif, et le runner apparaît « Idle » dans Forgejo. Le prochain push sur `main` lance `build`.

Pour remplacer le runner : le supprimer dans Forgejo, en créer un autre, refaire les étapes 2 et 3.

## Déploiement automatique sur games

`modules/programs/autodeploy.nix` (logique dans `autodeploy.sh`). Toutes les 10 minutes, `games` récupère `main` depuis Forgejo et construit son système. Le build de la CI est déjà dans le store, donc en général rien ne compile. Puis :

- **en direct** (`switch`) si rien ne bloque ;
- **au prochain démarrage** (`boot`) si un jeu tourne (gamemode), ou si le switch redémarrerait `tailscaled` ou `NetworkManager` : ça couperait Moonlight et l'accès à distance ;
- **en pause** si le système en place a été appliqué à la main (`just switch`) et n'est pas celui de `main`. La reprise est automatique dès que `main` donne le même système (le test a été poussé), ou avec `just resume`.

Après un switch, `tailscaled` doit tourner et aucune unité ne doit être tombée. Sinon, retour à la version précédente, et ce commit n'est pas retenté. `boot.loader.systemd-boot.bootCounting` couvre l'autre cas : une génération qui ne démarre pas est abandonnée au profit de la précédente.

`just deploy-status` affiche le dernier état et le journal.

### Clé de déploiement (une fois)

Le dépôt Forgejo est privé : `games` le lit avec une clé SSH en lecture seule, hors du dépôt. Sur `games`, dans nushell :

```nu
sudo install -d -m 700 /var/lib/secrets
sudo ssh-keygen -t ed25519 -N "" -C autodeploy@games -f /var/lib/secrets/autodeploy-key
sudo cat /var/lib/secrets/autodeploy-key.pub
```

Copier la clé publique affichée dans `https://forge.fyrr.me/ehmvi/nixos-config/settings/keys` → Ajouter une clé de déploiement, **sans** cocher l'accès en écriture. La clé d'hôte de Forgejo est déjà déclarée dans le module (`programs.ssh.knownHosts`).

## Sécurité

Un job `games:host` exécute le code de la branche poussée sur `games`, sous un utilisateur systemd temporaire (`DynamicUser`). C'est acceptable parce que seul `ehmvi` pousse sur ce dépôt et que le runner n'est rattaché qu'à lui.
