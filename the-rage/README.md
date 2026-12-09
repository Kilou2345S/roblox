# THE RAGE — Base propre

Jeu Roblox d'horreur : cinq Stickmen enfermés dans un immense bâtiment en carton,
poursuivis par un grand Stickman enragé. Jouable à la première personne.

## Structure du projet

```
the-rage/
├── default.project.json     ← config Rojo (assemblage du jeu)
├── the-rage.rbxlx           ← jeu prêt à ouvrir dans Roblox Studio
└── src/
    ├── shared/              ← modules partagés serveur + client
    │   └── Config.lua       ← réglages du jeu (vitesses, chapitres, remotes)
    ├── server/              ← scripts serveur (un seul point d'entrée)
    │   └── init.server.lua  ← remotes, ambiance, spawn, première personne
    └── client/              ← scripts client
        └── init.client.lua  ← HUD, sprint, verrouillage première personne
```

## Ouvrir le jeu (sans rien installer)

1. Télécharger `the-rage.rbxlx` (bouton "Download raw file" sur la page du fichier)
2. Roblox Studio → **Fichier** → **Ouvrir depuis un fichier...**
3. **Play** ▶️

## Développer avec Rojo (optionnel)

```bash
rojo serve the-rage/default.project.json
```

puis connecter le plugin Rojo dans Studio.

## Où sont les choses

| Quoi | Où |
|---|---|
| Vitesses, chapitres, noms des remotes | `src/shared/Config.lua` |
| Création du monde, IA du monstre | `src/server/` (à venir) |
| Caméra, HUD, contrôles | `src/client/` |
| Ambiance (brouillard, atmosphere) | `default.project.json` (propriétés Lighting) |

## Prochaines étapes prévues

1. Cinématique d'introduction (rue sous la pluie → magasin → bâtiment en carton)
2. Le bâtiment en carton (murs cannelés, fenêtres, meubles)
3. Le grand Stickman enragé (IA : patrouille, recherche, poursuite, attaques)
4. Les 5 chapitres avec objectifs
