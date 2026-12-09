# THE RAGE — Monstre Roblox-ready (selon le guide)

Construit avec Blender en suivant le guide "Claude Design" à la lettre.
Fichier : `exports/the_rage_monstre_roblox.glb` (+ `.fbx`).

## Vérifications passées (automatiques)
- ✅ 10 animations exportées, noms EXACTS : `Idle, Walk, Run, Attack1_GroundSmash,
  Attack2_SweepBlow, Attack3_Charge, Attack4_StompQuake, Attack5_RageUltimate,
  HitReaction, Defeated` (30 fps, tout dans le même GLB)
- ✅ 15 parties nommées séparées + 11 contours inverted-hull (`<Part>_Outline`)
- ✅ Couleurs vertex (COLOR_0), une couleur plate par partie
- ✅ 3 376 triangles au total (budget < 35 000)
- ✅ Face à -Z, sol à Y = 0, ~22 studs de haut (1 unité = 1 stud)
- ✅ Rendus de comparaison : `renders/monstre_face/dos/profil/dessus.png`

## Parties et hiérarchie
```
Body (racine, pivot bassin)
├─ Head (pivot base du cou)
│  ├─ EyeL, EyeR (GLOW — pas de contour)
│  ├─ BrowL, BrowR
│  ├─ Mouth
│  ├─ TeethTop, TeethBottom (GLOW — pas de contour)
├─ ArmL (pivot épaule) → HandL (pivot poignet)
├─ ArmR (pivot épaule) → HandR (pivot poignet)
└─ LegL, LegR (pivots hanches)
```

## Couleurs (vertex, sRGB)
| Partie | HEX |
|---|---|
| Corps / tête / bras / jambes | #0B0A0D |
| Mains (paumes + doigts) | #141215 |
| Yeux (glow) | #FFFFFF |
| Dents (glow) | #F5F2E8 |
| Bouche | #5A0F0C |
| Sourcils | #1A161A |
| Contour | #000000 (inverted-hull 0.15 stud) |

## Timings des attaques (à copier 1:1 dans les scripts)
| Animation | Durée | HIT | Zone | Cooldown |
|---|---|---|---|---|
| Attack1_GroundSmash | 1,5 s | 1,0 s | Cercle 12 studs | 6 s |
| Attack2_SweepBlow | 1,2 s | 0,8 s | Cône 14 studs (~120°) | 5 s |
| Attack3_Charge | 1,2 s | 0,7 s | Ligne 18 × 6 studs (translation sur Body) | 8 s |
| Attack4_StompQuake | 1,6 s | 1,2 s | Cercle 16 studs | 8 s |
| Attack5_RageUltimate | 2,5 s | 1,5 s + 2,0 s | Cercle 22 studs autour | 25 s |
| HitReaction | 0,4 s | — | — | — |
| Defeated | 3 s | — | Dernière pose au sol, rien ne s'enfonce | — |

Sélection par distance : proche → GroundSmash / SweepBlow, moyenne → Charge,
loin → StompQuake, rare → RageUltimate. Chaque attaque a un temps de
préparation visible (wind-up) avant le HIT pour pouvoir esquiver.

## Import dans Roblox Studio
1. Ouvrir le jeu → glisser `the_rage_monstre_roblox.glb` dans la fenêtre 3D
   (Importeur 3D) — les parties et animations arrivent avec leurs noms.
2. Les scripts serveur déplacent le monstre ; Walk/Run sont en place
   (mouvement avant porté par Body).

## Bugs corrigés pendant la construction (boucle de vérification)
1. Animations écrasées les unes par les autres (une seule action active) →
   stash NLA → export des 10.
2. `Defeated` dupliqué 15 fois (action active sur chaque partie) →
   nettoyage des animation_data, stash unique sur Body.
3. **Décalage de pivot** : géométrie en coordonnées absolues + origine au
   pivot = tête rendue 14 studs trop haut → géométrie relative au pivot.
4. Rendus de contrôle : monstre effondré (pose Defeated restante) →
   reset à la pose neutre avant rendu.
5. Cadre trop large (sujet < 5 %) → caméras rapprochées.
