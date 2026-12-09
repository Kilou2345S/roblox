# THE RAGE — Code Roblox du lobby LEVEL 00 (installation)

5 éléments à créer dans Roblox Studio après avoir importé le GLB
(voir README du niveau pour l'import). Copie-colle chaque fichier dans le
script correspondant. **Les noms doivent être exacts.**

## Hiérarchie à obtenir

```
ReplicatedStorage
├── TheRageShared            (ModuleScript  <- TheRageShared.lua)
└── TheRageRemotes           (Folder — créé automatiquement par le serveur)

ServerScriptService
├── TheRageLobbyServer       (Script        <- TheRageLobbyServer.server.lua)
└── TheRageAmbience          (Script        <- TheRageAmbience.server.lua)

StarterPlayer/StarterPlayerScripts
└── TheRageLobbyUI           (LocalScript   <- TheRageLobbyUI.client.lua)

Workspace
└── (le modèle importé : TheRageLevel00... avec Floor, Glow,
    LobbySpawn_01..05, QueuePoint_01..05, etc.)
```

## Étapes

1. **ReplicatedStorage** : clic droit → *Insert Object* → **ModuleScript**,
   nomme-le `TheRageShared`, colle le contenu de `TheRageShared.lua`.
2. **ServerScriptService** : insère deux **Script** nommés
   `TheRageLobbyServer` et `TheRageAmbience`, colle les contenus respectifs.
3. **StarterPlayer/StarterPlayerScripts** : insère un **LocalScript** nommé
   `TheRageLobbyUI`, colle le contenu.
4. Importe le niveau si ce n'est pas fait (`File → Import 3D` → GLB), **ancre**
   tous les MeshParts du modèle.
5. **Play** (F5) : chaque joueur est téléporté sur un `LobbySpawn_0X`, l'UI
   carton apparaît en bas à gauche, la pluie et l'éclairage sombre s'activent.

## Comment ça marche

- **Spawns** : le serveur réserve un slot `LobbySpawn_0X` par joueur (5 max,
  puis repli sur le spawn 1). Au respawn le joueur est re-téléporté sur son slot.
- **File d'attente** : le bouton envoie `TheRage_JoinQueue` (rate-limité côté
  serveur, payload client ignoré). Le serveur place les joueurs en file sur les
  `QueuePoint_0X`. À 5 joueurs : compte à rebours de 10 s puis départ.
- **Chapitre 1** : mets le `PlaceId` du chapitre dans
  `TheRageShared.CHAPTER1_PLACE_ID` (0 = notification sans téléportation, pour
  tester). La téléportation utilise `TeleportService:TeleportAsync` côté serveur.
- **Glow** : le mesh `Glow` reçoit une PointLight ambrée côté serveur
  (l'export n'en contient pas par conception). La lanterne flottante reçoit une
  lueur rouge discrète.
- **Pluie** : particules serveur au-dessus de l'arène (partie invisible
  `TheRage_Rain`), répliquées à tous.

## Notes sécurité (conformité pack de skills)

- Aucun état de jeu n'est décidé côté client : le serveur valide cooldown,
  taille de file et doublons ; le payload client est ignoré.
- Les remotes sont créés par le serveur dans `ReplicatedStorage.TheRageRemotes`.
- Les positions de spawn/file viennent exclusivement des nœuds vides du GLB.
