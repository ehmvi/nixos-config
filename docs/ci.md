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

## Sécurité

Un job `games:host` exécute le code de la branche poussée sur `games`, sous un utilisateur systemd temporaire (`DynamicUser`). C'est acceptable parce que seul `ehmvi` pousse sur ce dépôt et que le runner n'est rattaché qu'à lui.
