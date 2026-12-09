# Horror Escape (backrooms)

<<<<<<< HEAD
Repo de développement Roblox de Kilou2345S — jeux construits avec [Rojo](https://rojo.space) (code Luau versionné sur GitHub, synchronisé dans Roblox Studio).

## Jeux en cours

- **five-stickmen** — *Five Stickmen: The Rage Escape* : jeu d'horreur coop en première personne dans un bâtiment géant en carton, poursuivis par un grand Stickman enragé. Voir `five-stickmen/README.md`.
- **horror-escape** — petit jeu d'horreur backrooms (labyrinthe généré, monstre traqueur, clés, sortie). Voir la pull request dédiée.
=======
Petit jeu d'horreur Roblox : un labyrinthe jaune généré procéduralement, un monstre qui te traque, 3 clés à ramasser et une sortie à atteindre. Parties courtes, conçu pour l'algorithme Roblox (sessions rapides, retries, leaderboard « Victoires »).

## Gameplay

- **Shift** : courir (jauge d'endurance), **F** : lampe torche
- Ramasse les **3 clés** (objets jaunes lumineux, généralement dans les culs-de-sac)
- La **sortie rouge** passe au vert quand toutes les clés sont ramassées — fuis par là
- Le monstre (yeux rouges) traque en permanence le joueur vivant le plus proche ; s'il te touche, tu meurs et tu ressurgis
- Tes victoires sont comptées dans le leaderboard et **sauvegardées** (DataStore)

Tout est généré par le code : aucune asset à importer, la map change à chaque serveur.

## Structure (Rojo)

```
default.project.json      # arbre Rojo (DataModel)
src/
  shared/Config.lua       # tous les réglages (taille du labyrinthe, vitesses, nb de clés...)
  server/
    init.server.lua       # orchestration : remotes, clés, sortie, monstre, flicker des lumières
    MapGen.lua            # génération du labyrinthe (recursive backtracker) + lumières + spawn
    Monster.lua           # construction du monstre + IA de poursuite (PathfindingService)
    GameManager.lua       # leaderstats + sauvegarde DataStore
  client/init.client.lua  # HUD (objectifs, endurance, messages), sprint, lampe torche
```

## Synchroniser dans Roblox Studio

### Méthode simple (fichier)

1. Installe [Rojo](https://github.com/rojo-rbx/rojo/releases) (prendre `rojo.exe` pour Windows, le mettre dans le PATH)
2. Dans ce dossier :
   ```
   rojo build -o horror-escape.rbxlx
   ```
3. Ouvre `horror-escape.rbxlx` avec Roblox Studio → c'est le jeu complet, appuie sur **Play**
4. Pour publier : **Fichier → Publier sur Roblox As...**

### Méthode live (recommandée pour développer)

1. `rojo serve` dans ce dossier
2. Dans Studio : installe le [plugin Rojo](https://create.roblox.com/store/asset/13916111004) puis **Rojo → Connect**
3. Chaque `git pull` / édition de fichier se réplique en direct dans Studio

## Personnaliser

Tout est dans `src/shared/Config.lua` :

| Clé | Effet |
|---|---|
| `MazeCells` | Taille du labyrinthe (6 = 6×6 cellules ; 10 = grand) |
| `KeysRequired` | Nombre de clés |
| `MonsterSpeed` | Vitesse du monstre (18 : plus vite qu'en marchant, plus lent qu'en sprintant) |
| `SprintSpeed` / `WalkSpeed` | Vitesses joueur |
| `CatchDistance` | Distance de capture |

## Idées de suites (mises à jour = boost algo)

- Sons d'ambiance + pas du monstre (audio 3D)
- Siège de lampe torche avec batterie limitée
- Salles spéciales (fausses sorties, casiers pour se cacher)
- Gamepass « lampe torche gold » (monétisation)
- Badge de première évasion
>>>>>>> e98a131 (Jeu horror escape : labyrinthe généré, monstre traqueur, clés, sortie, HUD, sauvegarde)
