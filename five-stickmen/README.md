# Five Stickmen: The Rage Escape

Jeu d'horreur coop en **première personne** : cinq Stickmen piégés dans un immense bâtiment en carton, poursuivis par un grand Stickman enragé.

## Lancer le jeu

Le fichier **`five-stickmen.rbxlx`** (à la racine du repo) est déjà construit : télécharge-le et **double-clique dessus** → Roblox Studio s'ouvre avec le jeu complet → bouton **Play**.

Pour reconstruire soi-même : `rojo build five-stickmen/five-stickmen.project.json -o five-stickmen.rbxlx`.

## Cinématique d'introduction (Phase 1)

Au lancement, chaque joueur vit l'intro (~80 s, skippable avec **Entrée**) :

1. **Extérieur nuit + pluie** — plan large, travelling vers le magasin « MART », porte automatique
2. **Les 5 Stickmen** (tête ronde blanche, membres fins) entrent, se servent : boisson, lampe torche
3. **Caisse** — tapis roulant animé, écran : total puis caractères glitchés, lumières qui vacillent
4. **La force invisible** — produits qui flottent, papiers qui s'envolent, cuts rapides, shake caméra
5. **Black-out** — les Stickmen s'effondrent, fondu au noir, craquements de carton
6. **Réveil** — POV allongé dans le bâtiment en carton géant (grande fenêtre, pluie, arbres, mobilier surdimensionné), l'**ombre du géant** passe devant la fenêtre, pas lourds
7. Titre **« OÙ SOMMES-NOUS ? »** → contrôle rendu au joueur en **première personne avec les mains** (style Stickman) visibles

Fichiers : `src/server/CinematicWorld.lua` (décors + ancres caméra), `StickmanActor.lua` (acteurs animés), `Cinematic.lua` (timeline serveur synchronisée), `src/client/CinematicClient.lua` (caméra, letterbox, fondu, mains). Durées des plans : `src/shared/CinematicConfig.lua`.

## Gameplay (déjà en place)

- **5 chapitres** : Le réveil → Le bâtiment (3 leviers) → La chasse → La destruction (barricade brisée par le monstre) → L'évasion (clé rouillée)
- **IA du grand Stickman** : patrouille, enquête (bruits), détection avec ligne de vue, poursuite, casse du carton, recherche, retour à la patrouille
- **5 rôles** : Courageux (+PV), Rapide (+vitesse), Intelligent (+indices), Discret (-bruit), Bricoleur (ralentit le monstre)
- Cachettes (boîtes), portes, sprint/endurance, accroupissement, HUD, leaderboard « Victoires » sauvegardé

## Réglages

Tout dans `src/shared/Config.lua` : vitesses, tailles, agressivité par chapitre, nombre de clés/leviers.

## Testé dans Studio

- Build Rojo validé (JSON + arbre)
- Timeline serveur synchronisée par RemoteEvent, caméra 100 % client, skip fonctionnel
- À vérifier en jeu : déroulé complet, transition première personne, multijoueur (chaque joueur vit sa cinématique)
