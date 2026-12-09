# LEVEL 00 — THE CARDBOARD REFUGE : rapports de validation

## 1. Hiérarchie des meshes (23, noms exacts)

Floor, Wall_West, Wall_East, Wall_North, Wall_South, WallCaps_West, WallCaps_East,
WallCaps_North, WallCaps_South, Gate, ExitGate, Glow, Landmark, Benches,
CardboardLanterns, SupplyCrates, WindowFrames, WindowPanes, CentralFloorSymbol,
SpawnPads, QueuePads, FloatingLantern, LanternPlinths.

## 2. Nœuds vides (14, noms et positions exacts)

LevelCenter (0,0,0) · EntranceCenter (0,0,-67.5) · ExitCenter (0,0,67.5) ·
LandmarkCenter (48,0,56) · LobbySpawn_01..05 (X -12/-6/0/+6/+12, Z -34) ·
QueuePoint_01..05 (X -20/-10/0/+10/+20, Z +34).

## 3. Rapport meshes / triangles

Total : **9 086 triangles** (limite 80 000). Aucun mesh ne dépasse 10 000.

| Mesh | Tris | Mesh | Tris |
|---|---|---|---|
| Floor | 1802 | Wall_West | 240 |
| SupplyCrates | 1680 | Wall_East | 240 |
| CentralFloorSymbol | 736 | Wall_North / South | 108 / 108 |
| SpawnPads | 600 | WallCaps_West / East | 576 / 576 |
| QueuePads | 300 | WallCaps_North / South | 336 / 336 |
| FloatingLantern | 180 | Gate / ExitGate | 120 / 120 |
| Landmark | 168 | Benches | 120 |
| CardboardLanterns | 128 | Glow | 168 |
| WindowFrames | 288 | WindowPanes | 48 |
| LanternPlinths | 108 | | |

## 4. Validation dimensions et positions (extrait QC, tolérance ±7 cm)

- Floor : X -80..80, Y -4..0 (top exactement à 0), Z -70..70 ✅
- Murs ouest/est : faces intérieures ±75, extérieures ±85, épaisseur 10, piliers
  8-15 de large, hauteurs 32-44, casquettes +0.6 d'overhang, gouttes de carton ✅
- Murs nord/sud : ouvertures centrales X -25..25, Y 0..30, rien dedans ✅
- Portails : piliers 6×6×44 à X ±29, poutre Y 31..35 (X -32..32, encastrée à 5 cm) ✅
- Landmark : X 37.7..58.3, Z 46.7..64.95, H 27.75 (dos à 5 cm du mur nord) ✅
- Fenêtres : Z -18/+22 sur murs ±75..85, Y 16..26, panneaux scellant l'ouverture ✅
- Symbole central : 26×26, ≤ 0.10 d'épaisseur (limite 0.12) ✅
- Spawn pads 4×4 ≤ 0.15 · Queue pads 5×5 ≤ 0.15 ✅
- Lanterne flottante Y 10..17 à (34,28), plinthe 5×5×3 ✅

## 5. Rapport couleurs / vertex colors

- Vertex colors écrites en **octets bruts hex/255, sans conversion sRGB→linéaire**
  (vérifié empiriquement : COLOR_0 du GLB transporte l'octet exact, ex. #E4 → 228).
- Palette appliquée : sol #E4BD86/#C68F5B en damier 5×5 aligné sur les multiples de 5 ;
  murs #C88F58 / #855534 / #E6C28F ; casquettes #E8C18B / #A66B40 ; gouttes
  #B87747 / #E0A365 ; landmark #C68A50/#815334/#E2B77F ; bancs #A96F47/#D6A36B ;
  lanternes #BF814D/#845333 ; caisses #B87A49/#805033 ; fenêtres #9A643F/#78929A ;
  symbole #805637/#F0CC91 ; glow #FFB34F (ambre) et #EF6847 (orange) —
  tout le glow est dans le mesh **Glow** (2 slots matériaux émissifs), aucune vraie lumière.

## 6. Validation export

- GLB exporté : 681 KB, +Y up, origine (0,0,0), transforms appliquées.
- Ré-import du GLB dans une scène Blender vierge : **23/23 meshes, 14/14 empties,
  vertex colors présentes, 9 086 triangles** — identique à la source ✅

## 7. Problèmes corrigés pendant les passes QC

1. Poutres des portails traversaient les piliers → encoches d'assemblage (jeux 5 cm).
2. Cadres de fenêtres chevauchaient les murs → système liner + lèvres saillantes + vitrage.
3. Damier du sol dépassait 10k tris en boxes → shell unique (1 802 tris).
4. Coeurs lumineux invisibles (pris dans des solides fermés) → lanternes à fente ouverte /
   structure ouverte, glow visible.
5. Casquettes et gouttes de murs nord/sud entraient en collision avec les piliers de portail
   → overhang réduit à 2 cm et gouttes supprimées près des portails.
6. Toit du landmark débordait de 1 mm dans le mur nord → reculé à 64.75.
7. Bandes orange du glow affectées au matériau ambré → séparées (slot orange).
8. Contacts murs/portails et dos du landmark : jeu anti-z-fighting de 0.05 (le mur sud/nord
   est raccourci à ±74.95 en X, les coins sont fermés par les murs ouest/est).

## 8. Problèmes non résolus (conflits de spec, position exacte prioritaire)

1. **Lanternes sculptées (X ±68, Z +12)** : dans le couloir central Z (-15..15) —
   positions exactes de la spec conservées.
2. **Landmark à ~13 studs de l'ouverture nord** (règle des 20 studs) — position exacte
   de la spec conservée ; il ne bloque pas l'ouverture (X 38..58 vs ouverture -25..25).

## 9. Tests non exécutés

- Import dans Roblox Studio : non exécutable depuis cet environnement (pas d'accès Studio).
  Le GLB est prêt : Y up, échelle 1 unité = 1 stud, noms préservés.
