# THE RAGE — Documentation du rig

Armature : `RageArmature` — 53 os, dont **48 os de déformation**.

## Hiérarchie

```
HumanoidRootPart (non-deform)
└── LowerTorso
    ├── UpperTorso
    │   ├── Neck → Head
    │   ├── LeftShoulder → LeftUpperArm → LeftLowerArm → LeftHand
    │   │   └── LeftHand{Thumb,Index,Middle,Ring,Pinky}1 → 2 → 3   (×5)
    │   ├── RightShoulder → … (miroir)
    │   └── (idem bras droit)
    ├── LeftUpperLeg → LeftLowerLeg → LeftFoot
    └── RightUpperLeg → RightLowerLeg → RightFoot
LeftHandIK / RightHandIK   (non-deform, cibles IK bras)
LeftFootIK / RightFootIK   (non-deform, cibles IK jambes)
```

## Nommage

Convention **R15 Roblox** : l'import 3D de Roblox Studio reconnaît le rig
automatiquement (HumanoidRootPart, UpperTorso, LeftUpperArm, LeftHandIndex1…).

## IK

- `LeftLowerArm` / `RightLowerArm` : contrainte **IK**, target = `{Side}HandIK`, chaîne 2.
- `LeftLowerLeg` / `RightLowerLeg` : contrainte **IK**, target = `{Side}FootIK`, chaîne 2.
- Les 8 actions animent en **FK** avec `IK influence = 0` (keyframé). Pour une pose IK :
  passer l'influence à 1 et déplacer la cible, ou ajouter un pole target.

## Doigts

5 doigts par main × 3 phalanges = 30 os de doigts, positions calées sur la
géométrie (palmes éventailées en Z, pouce vers l'avant). Les vertex groups ont été
générés par poids automatiques (`ARMATURE_AUTO`) et vérifiés : **aucun group vide**.

## Rest pose

T-pose : bras le long de ±X, paumes face à -Y (avant), doigts éventailés.
Pieds au sol (z = 0), tête au sommet (z ≈ 2,35). Origine du root au centre du torse.
