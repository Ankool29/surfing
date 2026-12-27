# Étape 12 — Les vrais spots du Finistère

Statut : En cours — essai 1 et carte approuvés par le joueur le 2026-12-27 ; carte, marée et huit spots dans le jeu (essai 2), à confirmer sur le téléphone. Ensuite : étape 13 (spots du monde)

## Objectif
Choisir un vrai spot sur une carte du Finistère, et y trouver la vague que son vrai fond, la houle, le vent et la marée du jour fabriquent.

## Ce qui a été vérifié avant d'écrire
Essai du 2026-12-27, hors du jeu : relevé Litto3D (grille de 5 m) donné tel quel à `SpotSim`, houle de 1,5 m et 12 s, trois arrivées de houle (−15°, 0°, +15°), trois hauteurs de marée, plusieurs places le long de la côte.

| Spot | Cas essayés | Avec une vague | 6 s ou plus | Plus longue |
|---|---|---|---|---|
| La Palue | 174 | 106 | 15 | 12 s |
| Baie des Trépassés | 150 | 74 | 4 | 9,5 s |
| Le Dossen | 57 | 35 | 1 | 7,5 s |
| La Torche | 117 | 53 | 2 | 6,7 s |
| Le Petit Minou | 90 | 40 | 0 | 4,7 s |

- **Le relevé couvre la zone des vagues** sur ces cinq spots, sans trou gênant. Saint-Tugen et Penfoul n'ont pas donné de fenêtre exploitable dans cet essai (place ou dalle à revoir).
- **La marée change tout** : aux Trépassés, la meilleure vague n'existe qu'à basse mer.
- **Les vagues sont plus courtes** que sur les fonds inventés (9 s au minimum aujourd'hui) : une plage régulière ferme d'un bloc. C'est réaliste, mais il faut choisir la bonne place et le bon jour.

## A. Les fonds réels
- Un script (`tools/generer_spots.py`) lit les dalles du Shom, découpe chaque spot, le tourne face au large et l'enregistre en petit fichier (`data/cote/<spot>.bin`, fond et terre). Les dalles, 100 à 280 Mo chacune, ne vont jamais dans le dépôt.
- Le découpage est plus long que la fenêtre de calcul : la place du pic est cherchée le long du rivage selon la houle et la marée du jour.
- Visés : huit spots. Un spot entre dans le jeu s'il donne au moins 6 s de vague dans certaines conditions. Candidats : La Torche, Baie des Trépassés, La Palue, Le Dossen, Le Petit Minou, Saint-Tugen, Penfoul, Lostmarc'h, Tronoën, Pors Carn.
- Mention obligatoire dans le jeu et le README : « Litto3D Finistère 2014, Shom-IGN », licence ouverte 2.0. Ne pas utiliser pour naviguer.

## B. La marée
- Tirée avec la journée : coefficient et moment (basse mer, montante, haute mer, descendante), d'où une hauteur d'eau. Elle reste fixe pendant la session.
- Écart entre haute et basse mer propre à chaque côte (nord et sud du Finistère), d'après les données du Shom.
- La plage se découvre ou se couvre : le bord de l'eau change de place.

## C. La houle et le vent du jour
- Directions vraies (ouest, nord-ouest…), les mêmes pour toute la côte ; chaque spot garde sa vraie orientation. Le même vent est donc de terre à un endroit et de mer à un autre.
- Abri : une pointe ou une île arrête une partie de la houle. Un réglage par spot selon la direction, d'après la carte ; ce n'est pas un calcul de diffraction.

## D. La carte
- Écran d'ouverture de la journée : le Finistère en pixel art, tracé d'après la vraie côte, aux couleurs de l'ambiance du jour.
- Dessus : une flèche de houle, une flèche de vent, la marée, et les spots avec leur nom. Aucune note : c'est au joueur de juger.
- Toucher un spot affiche son nom, son fond (sable, roche) et un bouton « Y aller ». On arrive sur la plage, à pied, comme aujourd'hui.
- « Autre spot » est remplacé par une petite icône de carte.
- Au verdict, tous les spots sont classés, avec la raison de chacun.

## E. La plage du lieu
- Forme du rivage, pointes et rochers tirés du relevé ; dune ou falaise selon le spot.
- Ressemblant, pas identique : ni bâtiments, ni routes, ni végétation exacte.

## Ordre de travail
1. Deux spots, La Palue et la Baie des Trépassés, dans le jeu à la place de deux spots inventés → essai sur le téléphone. **On ne continue que si ça plaît.**
2. Maquette de la carte, envoyée en image.
3. Les autres spots, la marée et la carte dans le jeu → essai sur le téléphone.

## Résultat de l'essai 1 (2026-12-27)
- **Erreur de nom corrigée** : ce qui est appelé « La Palue » dans ce cahier jusqu'ici est surtout la plage voisine de Lostmarc'h (48,2097° N ; La Palue est à 48,1994° N, d'après le géocodage de l'IGN). Le spot du jeu s'appelle désormais Lostmarc'h et sa recherche de pic s'y limite : 18 jours sur 40 à 6 s ou plus, médiane 5,3 s. La vraie La Palue reste à découper et à tester.
- Deux des quatre spots du jour sont La Palue et la Baie des Trépassés, avec marée tirée au sort et houle d'ouest à nord-ouest pour eux seuls.
- Sur 40 jours tirés : La Palue donne 6 s ou plus 13 jours (médiane 4,5 s, maximum 10 s) ; les Trépassés 7 jours (médiane 3,6 s, maximum 11 s). Plus court que les spots inventés.
- Provisoire : écart de marée de chaque spot et niveau moyen de la mer mis à la main (2,9 m, 2,6 m, 0,5 m IGN69), à remplacer par les valeurs du Shom ; direction de houle par défaut (12° au nord de l'ouest, plus ou moins 16°), sans source pour l'instant ; pas d'abri par les îles.
- La plage est resserrée : la largeur réelle du sable à marée basse n'est pas rendue.

## Résultat de l'essai 2 (2026-12-27)
160 journées calculées avec la vraie orientation, l'abri et la marée du Shom. « Bonne » : 6 s ou plus et au moins 0,8 m.

| Spot | Journées bonnes | Durée médiane | Plus longue | Hauteur médiane |
|---|---|---|---|---|
| Pors Carn | 72 % | 10,1 s | 35,8 s | 1,8 m |
| Lostmarc'h | 55 % | 6,6 s | 23,7 s | 2,0 m |
| Le Dossen | 37 % | 5,9 s | 28,3 s | 1,1 m |
| Baie des Trépassés | 30 % | 4,2 s | 16,4 s | 1,6 m |
| La Palue | 20 % | 3,3 s | 14,6 s | 1,6 m |
| La Torche | 20 % | 3,3 s | 12,9 s | 1,3 m |
| Saint-Tugen | 14 % | 3,4 s | 28,1 s | 1,4 m |
| Le Petit Minou | 11 % | 4,4 s | 26,6 s | 0,9 m |

- **Écartés** : Tronoën (jamais plus de 4,2 s sur 40 journées) et Penfoul (le point de l'IGN tombe dans une crique de roche).
- **Journées** : le jeu tire parmi 133 journées (`data/jours.json`) où un spot au moins offre 6 s, 0,8 m et une note de 25 ou plus.
- **Marée** : niveau moyen et marnage du port de référence de chaque spot, Références altimétriques maritimes du Shom (Roscoff, Le Dellec, Camaret, Port du Vorlen, Audierne, Saint-Guénolé).
- **Houle** : d'ouest en moyenne, un peu au sud, d'après la climatologie de Météo-France pour les mers celtiques (archimer 00328/43921) ; l'écart de 17° d'un jour à l'autre est un choix de jeu.
- **Abri** : part du large ouverte dans chaque direction sur 60 km, mesurée sur la carte de l'IGN. Ce n'est pas un calcul de diffraction.
- Les spots inventés ne restent que dans le mode libre.

## Retour du joueur (2026-12-27)
- **Pic du jour** : choisi pour la vague normale et pour la grosse vague des séries (`places` et `poids_grosse` dans `data/journee.json`). Sur 192 cas, la grosse vague ferme 43 fois au lieu de 62. Le tableau ci-dessus est calculé ainsi.
- **Prime de taille** : le choix du pic ne suffisait pas à récompenser la patience ; les points d'une vague sont multipliés selon sa hauteur (×0,9 à 1,5 m, ×1,34 à 2,6 m). Attendre les grosses donne 220 points contre 176 (`banc_series.gd`).
- **Mousse** : plus de chute au contact. Un équilibre s'épuise dans la mousse (1,2 s environ sur 2,5 m, 2,8 s sur 1 m), moins vite si on file vers l'épaule, et se refait dehors. L'eau pleine d'air secoue et tient moins le rail ; le surfeur s'accroupit. Conseils réels suivis : garder de la vitesse, rester bas, viser la partie lisse (rapturecamps.com, « Foam climb » et « Floater »). Les durées sont des choix de jeu.
- **Lèvre** : l'effleurer déséquilibre, la prendre en plein fait encore tomber (0,08 s, puis 0,35 s une fois retombée).

## Hors étape
Météo réelle en direct, plusieurs moments dans la journée, marée qui bouge pendant la session, courants, autres régions (étape 13), carnet, records et planches (étape 14).
Les fonds inventés restent dans le mode libre.

## Critères de réussite (sur le téléphone)
- On reconnaît La Torche ou les Trépassés à la forme de la baie.
- La même plage donne une autre vague quand la marée ou la houle change.
- Chaque jour, au moins un spot offre une vague de 6 s ou plus.
- La carte se lit d'un coup d'œil, au pouce.
- Au moins 60 images/s sur la plage, 120 en surfant ; arrivée sur un spot aussi rapide qu'aujourd'hui.

## Contrôle sans écran
- Fonds : profondeurs relues et comparées au relevé en des points choisis.
- 600 jours tirés : une vague de 6 s au moins chaque jour, chaque spot est le meilleur de temps en temps.
- Bancs existants (énergie, glisse, figures, plage, son) inchangés.

## Risques
- Vagues trop courtes pour s'amuser malgré la recherche du pic : c'est ce que l'essai 1 doit trancher.
- Bancs de sable figés à la date du relevé (2011 à 2013), alors qu'ils bougent sans cesse.
- Calcul plus long, avec huit spots au lieu de quatre : ne calculer d'abord que le spot visité, le reste en tâche de fond.

## Sources
- Fiche Litto3D Finistère 2014 (grille de 1 m, capteurs, dates des levés de février 2011 à juillet 2013) — https://services.data.shom.fr/geonetwork/srv/api/records/BATHYMETRIE_LITTO3D_FINISTR_2014.xml
- Licence ouverte 2.0 — https://www.data.gouv.fr/datasets/litto3d-finistere-2014
- La Torche : fond de sable, orientée à l'ouest, vent d'est idéal — https://www.surf-report.com/surf-info/la-torche-s1040.html
- Bancs qui se déplacent à La Torche — https://www.bateaux.com/article/31610/la-torche-le-berceau-des-sports-de-glisse
- Marée semi-diurne, 12 h 25 entre deux pleines mers — https://refmar.shom.fr/sites/default/files/2025-01/GT-TSH_CatD_Fiche_Prediction_maree.pdf
