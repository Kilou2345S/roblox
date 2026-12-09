# THE RAGE — Monstre 3D (Blender + Roblox)

Personnage 3D complet, modélisé, riggué et animé d'après le concept sheet THE RAGE
(monstre noir type stickman : très grosse tête ronde, yeux émissifs blancs, snarl
rouge, corps trapu, bras immenses, mains énormes à 5 doigts, jambes fines).

## Fichiers

| Fichier | Description |
|---|---|
| `THE_RAGE_MONSTER.blend` | Projet Blender 4.3 éditable (modèle + rig + 8 actions d'animation + UV) |
| `THE_RAGE_MONSTER.fbx` | Export principal (mesh + armature, sans animation) |
| `animations/THE_RAGE_*.fbx` | 8 animations exportées individuellement |
| `textures/RageBaseColor.png` | Texture base color bakée 1024x1024 |
| `qc/` | Rendus de contrôle qualité (front/side/back/iso + poses) |

## Caractéristiques

- Hauteur : 2,35 m — envergure T-pose : 3,27 m — tête ≈ 19% de la hauteur, torse ≈ 15% de largeur (calé sur le concept sheet)
- Mesh : 5 414 vertices, 5 446 faces (budget mobile OK)
- Symétrie parfaite gauche/droite (2 667 / 2 667 vertices)
- 53 os dont 48 os de déformation et 30 os de doigts (3 par doigt)
- 5 matériaux : `RAGE_Black` (principal), `RAGE_Charcoal` (torse), `RAGE_EyesEmissive`
  (yeux blancs émissifs, strength 3), `RAGE_RedAccent` (intérieur de bouche),
  `RAGE_Teeth` (croc blancs faiblement émissifs)

## Import dans Roblox Studio

1. Ouvrir Roblox Studio → ton place.
2. **Avatar Setup / Import 3D** : `File → Import 3D` (ou Avatar Importer) et
   sélectionner `THE_RAGE_MONSTER.fbx`. Le nommage des os suit la convention R15
   (`HumanoidRootPart`, `LowerTorso`, `UpperTorso`, `Neck`, `Head`,
   `Left/RightShoulder`, `Left/RightUpperArm`, `Left/RightLowerArm`, `Left/RightHand`,
   `Left/RightHand{Thumb,Index,Middle,Ring,Pinky}1..3`, `Left/RightUpperLeg`,
   `Left/RightLowerLeg`, `Left/RightFoot`), ce qui permet la détection automatique du rig.
3. Le mesh importé est statique par défaut : vérifier l'échelle (2,35 studs × ~2,35 m)
   et ajuster `ModelScale` si besoin.
4. Les matériaux FBX arrivent en couleurs plates : si tu veux la texture bakée,
   uploader `textures/RageBaseColor.png` et l'assigner au MeshPart, ou garder les
   couleurs solides (recommandé : plus léger et fidèle au concept).
5. Animations : pour chaque fichier `animations/THE_RAGE_*.fbx`, utiliser l'import
   d'animation (`Avatar → Animation Importer`) sur le rig importé, puis publier
   l'animation sur Roblox et la jouer avec `Animator:LoadAnimation()`.

### Jouer une animation (Luau)

```lua
local humanoid = workspace.THE_RAGE_MONSTER.Humanoid -- rig importé
local animator = humanoid:FindFirstChildOfClass("Animator")
local track = animator:LoadAnimation(animAssetId) -- anim publiée depuis le FBX
track:Play()
```

## Rig / IK

- Chaînes `Left/RightLowerArm` et `Left/RightLowerLeg` avec contraintes **IK**
  (chaîne de 2) vers les cibles non-deform `Left/RightHandIK` et `Left/RightFootIK`.
- En mode Pose, désactiver l'influence IK (réglée à 0 dans les actions) pour animer
  en FK, ou l'activer pour poser les mains/pieds.
- Root : `HumanoidRootPart` (non-deform) → `LowerTorso` → `UpperTorso` → `Neck` → `Head`.

## Animations

| Action | Durée | Description |
|---|---|---|
| `IdleRage` | 120 f | Respiration subtile, micro-mouvements de tête |
| `HeavyBreathing` | 160 f | Respiration lente et marquée du torse |
| `HeadTilt` | 150 f | Inclinaison lente de la tête gauche/droite |
| `AngryStare` | 100 f | Fixation agressive, tête légèrement baissée |
| `ArmReach` | 120 f | Le bras droit s'étend vers l'avant |
| `SlowWalk` | 96 f | Marche lourde et menaçante |
| `Run` | 48 f | Course rapide, torse penché |
| `Roar` | 140 f | Tête en arrière, épaules hautes, posture de rugissement |

## Qualité (QC)

Passes effectuées (scripts `qc_full.py` / `export_qc.py`) :

1. Géométrie : hauteur/envergure mesurées, symétrie vérifiée, 5 matériaux présents.
2. Rig : 30 os de doigts attendus = 30 trouvés, os requis R15 tous présents,
   aucun vertex group de déformation vide.
3. Déformation : poses `Roar` / `SlowWalk` / `Run` évaluées — 0 vertex non-fini,
   plage Z stable ; rendus de contrôle dans `qc/`.
4. Export : FBX principal ré-importé dans une scène Blender vierge —
   1 mesh / 1 armature / 53 os / 5 matériaux / 5 414 vertices (identique à la source).

Le test d'import **dans Roblox Studio** n'a pas pu être exécuté depuis cet
environnement (pas d'accès à Studio) : suivre les étapes d'import ci-dessus.

## Édition

Ouvrir `THE_RAGE_MONSTER.blend` dans Blender 4.3+ : tout est éditable (mesh,
matériaux, rig, actions). Les scripts de construction sont dans le dépôt
(`build_model.py`, `build_rig.py`, `build_anims.py`, `export_qc.py`).
