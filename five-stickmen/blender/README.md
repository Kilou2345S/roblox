# THE RAGE — Assets Blender & Pipeline

## Ce qui a été fait avec Blender (réel, vérifié)

Blender **4.3.2** a été installé et piloté en headless via son API Python (`bpy`).
Script : `build_assets.py` — régénère tout (idempotent) :

```bash
blender --background --python build_assets.py
```

### Modèles créés
| Collection | Contenu |
|---|---|
| `Stickmen` | 5 Stickmen (tête ronde blanche, membres d'encre fins, yeux) — ~2,6 studs |
| `GeantEnrage` | Stickman géant ×9 avec yeux rouges émissifs et bouche agressive |
| `KitCarton` | Salle démo : murs cannelés (ondulations visibles), fenêtre encadrée, porte avec poignée, caisses scotchées, escalier, dessins au marqueur |

### Matériaux PBR
- `Kraft` / `KraftSombre` : bruit de fibre procédural + bump (relief carton)
- `StickInk` (corps), `HeadWhite` (têtes), `EyeGlow` (émissif rouge), `Scotch` (adhésif)

### Exports (`exports/`)
- `stickmen.fbx` / `geant.fbx` / `kit_carton.fbx` → pour l'importeur 3D de Roblox Studio
- `stickmen.glb` / `geant.glb` / `kit_carton.glb` → glTF
- `the_rage_assets.blend` → projet Blender complet

### Rendus de contrôle (`renders/`)
- `stickmen_lineup.png`, `geant_enrage.png`, `salle_carton.png`

## Comment importer dans Roblox Studio

1. Ouvrir `five-stickmen.rbxlx` dans Roblox Studio.
2. **Importeur 3D** : glisser-déposer un fichier `.fbx` de `exports/` dans la fenêtre 3D
   (ou `Avatar` → `Import 3D`). Ajuster l'échelle, puis `Insérer`.
3. Les MeshParts importés remplacent alors les équivalents en Parts, ou servent de décor.

> Contrainte technique assumée : un fichier `.rbxlx` ne peut pas embarquer des meshes
> FBX sans passer par l'upload d'assets Roblox (non disponible ici). Les décors du jeu
> sont donc construits en Parts **au design identique** (validé dans Blender), et les FBX
> sont fournis pour import manuel dans Studio.

## Rapport de tests

| # | Test | Résultat |
|---|---|---|
| 1 | Blender s'ouvre et exécute bpy en headless | ✅ 4.3.2 |
| 2 | Modèles + matériaux générés | ✅ 3 collections |
| 3 | Rendus d'inspection | ✅ 3 PNG (exposition corrigée au cycle 2) |
| 4 | Exports FBX/glTF valides | ✅ 6 fichiers |
| 5 | Compilation Luau de tous les scripts (`luau-compile`) | ✅ 0 erreur |
| 6 | Références croisées (world.*, ancres CinShot, remotes, sons) | ✅ aucune référence manquante |
| 7 | Build Rojo → `five-stickmen.rbxlx` | ✅ |
| 8 | Test en jeu (Studio) | ⚠️ impossible depuis le bac à sable — à faire côté utilisateur |

## Bugs détectés et corrigés

1. **Sous-exposition des rendus Blender** (66–88 % de pixels sombres) → sun ×2,
   2 lights de remplissage, world ambiant, `view_transform = Standard`, exposure +0.9.
2. **Denoiser absent** du build Debian → débranché, samples 64.
3. **numpy manquant** pour l'export FBX → installé via `python3-numpy`.
4. Matériau `Enum.Material.Cardboard` protégé par `pcall` avec repli `WoodPlanks`.

## Limites connues (non résolues)

- Pas de contrôle à distance de Roblox Studio (aucun connecteur disponible) : les tests
  "en jeu" doivent être faits par l'utilisateur.
- L'analyse d'image automatique était indisponible (quota) : inspection visuelle faite
  par statistiques de luminance + re-rendus.
