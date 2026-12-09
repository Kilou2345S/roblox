# THE RAGE — Documentation matériaux

5 slots matériaux sur le mesh `RageMonsterMesh` :

| Matériau | Couleur | Roughness | Emission | Usage |
|---|---|---|---|---|
| `RAGE_Black` | RGB (0.010, 0.010, 0.013) | 0.55 | — | Tête, bras, jambes, mains, sourcils, cou |
| `RAGE_Charcoal` | RGB (0.055, 0.055, 0.062) | 0.62 | — | Torse, pelvis (légèrement plus clair que le corps) |
| `RAGE_EyesEmissive` | RGB (1.0, 1.0, 1.0) | 0.25 | blanc, strength **3.0** | Les deux yeux (lecture à distance garantie) |
| `RAGE_RedAccent` | RGB (0.11, 0.008, 0.008) | 0.45 | — | Intérieur de la bouche (snarl) |
| `RAGE_Teeth` | RGB (0.85, 0.85, 0.85) | 0.35 | blanc, strength 0.25 | Crocs de la bouche |

## Principes

- Le corps **n'émet pas de lumière** : seul le visage (yeux + crocs) émet. La lueur
  rouge d'ambiance est un effet à ajouter côté Roblox (PointLight rouge à la tête),
  pas une propriété du matériau.
- Sous faible lumière, la silhouette reste lisible grâce aux yeux émissifs ; sous
  forte lumière, le contraste charcoal/noir distingue le torse du reste.
- Compatibilité Roblox : couleurs 0-1 sRGB exportées en diffuse FBX. Si tu assignes
  la texture bakée `textures/RageBaseColor.png`, elle reproduit ces couleurs.

## Édition

Dans `THE_RAGE_MONSTER.blend` : onglet Shading → sélectionner le matériau →
ajuster `Base Color` / `Emission Strength`. Les yeux utilisent le Principled BSDF
(emission color + strength), donc aucun node custom à recâbler.
