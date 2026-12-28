# Étape 13 — Les spots du monde

Statut : En cours (cahier validé le 2026-12-28) — les huit régions et vingt-neuf spots sont dans le jeu, à confirmer sur le téléphone ; tous les décors sont en jeu ; reste à confirmer les décors sur le téléphone

## Objectif
Partir surfer ailleurs qu'en Finistère : des spots connus, sur leurs vrais fonds, du plus facile au plus dangereux.

## Ce qui a été vérifié (2026-12-28)
Relevés lus à distance : bande de 1,1 km vers le large et 400 m de large devant chaque spot.

| Spot | Relevé | Couverture | Difficulté attendue |
|---|---|---|---|
| Waikiki (Oahu) | NOAA/USACE 2013, 1 m | 100 % | Débutant |
| Malibu (Californie) | USACE 2014, 1 m | 90 % | Facile |
| Steamer Lane (Californie) | NOAA 2009-2011, 1 m | 100 % | Moyen |
| Ocean Beach (San Francisco) | NOAA 2009-2011, 1 m | 100 % | Difficile |
| Honolua (Maui) | NOAA/USACE 2013, 1 m | 100 % | Difficile |
| Ho'okipa (Maui) | NOAA/USACE 2013, 1 m | 96 % | Difficile |
| Rincón (Porto Rico) | NOAA 2019, 1 m, complété à 3 m environ | 100 % | Moyen |
| Sunset (Oahu) | NOAA/USACE 2013, 1 m | 91 % | Expert |
| Waimea (Oahu) | NOAA/USACE 2013, 1 m | 100 % | Expert |
| Pipeline (Oahu) | NOAA/USACE 2013, 1 m | 100 % | Expert |
| Mavericks (Californie) | NOAA 2009-2011, 1 m | 100 % | Expert |

La difficulté affichée sera calculée, pas recopiée de cette colonne.

Dalle annoncée au catalogue du Shom, contenu à contrôler : Saint-Leu (Réunion, Litto3D 2016), Taapuna (Tahiti, 2015), Hossegor, Biarritz et Lacanau (Litto3D Nouvelle-Aquitaine 2020-2022).

À confirmer : côte nord de la Nouvelle-Galles du Sud (relevé 2018, licence CC BY 4.0, lien de téléchargement non trouvé).

Pas de relevé fin et libre trouvé : Teahupo'o (grille de 20 m seulement), Peniche et Nazaré (données sur demande), Jeffreys Bay, Uluwatu, Cloudbreak, Mundaka.

## Contenu
1. **Essai : deux spots d'Oahu**, Waikiki et Pipeline, un facile et un dangereux, avec le même relevé. Ils disent si la physique tient sur un récif corallien. Le joueur juge sur son téléphone avant la suite.
2. **Régions** : Finistère, Aquitaine, Hawaii, Californie, Porto Rico, Réunion, Tahiti. Un planisphère pour choisir la région, puis sa carte, comme celle du Finistère.
3. **Climat par région** : hauteur, période et direction de la houle, vent et marée tirés de statistiques publiées, sources notées ici. À Oahu, grosses houles du nord-ouest l'hiver sur la côte nord, 1 à 3 m l'été au sud (PacIOOS).
4. **Difficulté** : cinq niveaux calculés avec la hauteur, la vitesse de déroulement, le creux et la profondeur d'eau sous la lèvre. Affichée sur la carte ; elle multiplie les points.
5. **Décor** : récif sous l'eau claire, sable et végétation selon la région, combinaison ou short selon l'eau. Maquette en image avant le jeu.

## Règles
- Un spot garde son identité : taille, sens, creux et vitesse rappellent le vrai.
- Un spot sans relevé fin est signalé comme reconstitué (Teahupo'o part de sa grille de 20 m).
- Le poids reste raisonnable : environ 0,8 Mo par spot. Une seule région en mémoire.

## Risques
- Sur un récif, les vagues sont souvent plus brusques que sur du sable : la forme « grand tube » peut devoir être retouchée.
- Mavericks et Waimea dépassent les tailles testées jusqu'ici.
- Les bancs de sable (Ocean Beach, Hossegor) bougent : le jeu garde ceux du jour du relevé.

## Essai 1 (2026-12-28) : Waikiki et Pipeline
110 journées calculées. « Longue » : 6 s ou plus et au moins 0,8 m.

| Spot | Journées longues | Durée médiane | Plus longue | Hauteur médiane |
|---|---|---|---|---|
| Waikiki | 77 % | 8,2 s | 31,9 s | 1,6 m |
| Pipeline | 7 % | 2,4 s | 9,4 s | 1,8 m |

- **Caractères retrouvés sans rien forcer** : Waikiki déroule lentement et reste molle, Pipeline est haute (3 m et plus par houle du nord-ouest), creuse et courte.
- **Deux houles par jour**, une du nord-ouest et une du sud ; chaque spot prend celle qui lui arrive la plus haute. Une journée sur deux est d'hiver. Nord-ouest : dominante 315° (Caldwell et Aucan), un peu plus à l'ouest l'hiver ; exemple d'hiver, 2,5 m et 14 s. Sud : secteur 200°. Alizés : 6 m/s en moyenne, du nord-est (Ocean Atlas of Hawai'i). Dispersions choisies pour le jeu.
- **Marée** : 0,58 m d'écart à Honolulu (station NOAA 1612340).
- **Pente du fond** mesurée sur 24 m au lieu de 8 : sur un récif bosselé, chaque tête de corail rendait Waikiki creuse. La longueur est un réglage (`pente_m`).
- **Limites** : le frottement sur le corail n'est pas calculé ; Pipeline donne surtout des droites (Backdoor), la gauche célèbre ne sort que par houle d'ouest.
- **Décor** : cocotiers, collines vertes, récif sous l'eau claire.

Sources : https://www.researchgate.net/publication/252626626 ; http://radlab.soest.hawaii.edu/atlas/ ; https://hawaii.surf/surf-report/ ; https://api.tidesandcurrents.noaa.gov (datums 1612340)

## Règle du joueur (2026-12-28) : le réel inspire, le code amuse
Il a trouvé Pipeline trop courte et Waikiki trop petite. Décision : garder l'identité de chaque spot, l'adapter pour le jeu, et rester un peu imprévisible.
- **Caractère** (`data/caracteres.json`) : niveau de difficulté, sens préféré, durée visée, taille de houle, creux. Ce sont des choix de jeu, inspirés du vrai spot.
- **D'abord le vrai fond.** Si la vague n'y tient pas la durée tirée au sort pour ce jour, le même relevé est mis en pointe (`Cote.modeler`), avec l'angle qui s'en approche le mieux. Ses bosses restent, donc deux jours ne se ressemblent pas.
- **15 % de jours ratés** par spot : la durée visée est divisée par deux environ.
- La houle et le vent du jour varient toujours, mais entre les bornes du spot.
- Cette règle remplace « un spot sans relevé n'est pas inventé » : un spot célèbre sans relevé fin pourra entrer, signalé comme reconstitué.

| Spot | Durée médiane avant | après | Hauteur médiane après |
|---|---|---|---|
| Pipeline | 2,4 s | 6,6 s | 2,9 m et plus |
| Waikiki | 8,2 s | 13,4 s | 1,7 m |
| Finistère, les huit | 3,3 à 10,1 s | 7,1 à 14,4 s | 1,3 à 2,2 m |

(24 journées à Oahu, 8 en Finistère ; hauteur de Waikiki mesurée après avoir remonté ses bornes, sur 16.) Pilote automatique : Waikiki 82 points et presque aucune chute ; Pipeline 379 points, 5 s de tube, une chute deux fois sur trois.

Décor d'Oahu validé par le joueur le 2026-12-28 et mis dans le jeu.

## Essai 2 (2026-12-28) : reste d'Hawaii, Californie, planisphère
« Voyager » ouvre le planisphère ; quatre régions, dix-neuf spots. La difficulté multiplie les points (×1 à ×2, `niveaux` dans `data/journee.json`).
Dix journées par spot ; hauteur : petite, médiane, grosse.

| Spot | Niveau | Sens | Durée médiane | Hauteur (m) |
|---|---|---|---|---|
| Cowell's | Débutant | droite | 10,1 s | 0,7 – 1,2 – 1,5 |
| Malibu | Facile | droite | 11,0 s | 1,3 – 1,5 – 1,7 |
| Steamer Lane | Moyen | droite | 14,0 s | 1,3 – 2,0 – 2,3 |
| Ho'okipa | Moyen | gauche | 5,9 s | 1,6 – 2,6 – 3,7 |
| Honolua Bay | Difficile | droite | 9,3 s | 1,2 – 1,7 – 2,3 |
| Ocean Beach | Difficile | droite | 7,9 s | 1,8 – 2,6 – 3,2 |
| Sunset Beach | Difficile | droite | 7,8 s | 2,4 – 2,9 – 4,1 |
| Waimea Bay | Expert | droite | 5,7 s | 2,9 – 4,6 – 6,1 |
| Mavericks | Expert | droite | 7,9 s | 2,8 – 4,2 – 5,2 |

- **Relevés** : Maui 2013, Californie 2009-2011 et 2014 (Malibu), complétés au large. 18 % de la bande de Malibu est hors relevé, surtout au large : prolongée depuis le point le plus proche.
- **Mavericks** : la vraie vague casse à 800 m du bord ; ici elle est ramenée à moins de 500 m, la taille de la grille.
- **Cowell's** : la houle contourne la pointe ; la part qui arrive (35 % au moins) est un choix de jeu.
- **Climat de Californie** : 2,3 m en moyenne l'hiver et 1,5 m l'été, surtout de l'ouest (bouée 46026) ; houle du sud l'été, vent dominant de nord-ouest (USGS). Dispersions choisies pour le jeu.
- **Marées** : écart moyen (GT) de 1,78 m à San Francisco, 1,65 m à Santa Monica, 0,69 m à Kahului (NOAA).
- **Décor** : Maui prend celui d'Oahu ; la Californie garde pour l'instant celui du Finistère.

Sources : https://labouee.app/en/buoy/san-francisco-18nm-west-of-san-francisco-ca ; https://pubs.usgs.gov/of/2006/1219/of2006-1219.pdf ; https://www.perfectwavetravel.com/hawaii-surf-guide/ ; https://www.surfline.com/surf-report/malibu-first-point/584204214e65fad6a7709b9f/spot-guide

## Essai 3 (2026-12-28) : Aquitaine, Porto Rico, La Réunion, Tahiti
Vingt-neuf spots, huit régions. Douze journées par spot ; hauteur : petite, médiane, grosse.

| Spot | Niveau | Sens le plus fréquent | Durée médiane | Hauteur (m) |
|---|---|---|---|---|
| Côte des Basques (Biarritz) | Débutant | gauche | 11,1 s | 0,9 – 1,4 – 1,8 |
| Trois-Bassins (Réunion) | Facile | gauche | 8,6 s | 0,9 – 1,9 – 2,6 |
| Lacanau | Moyen | droite | 7,8 s | 1,7 – 2,3 – 3,0 |
| Domes (Rincón) | Moyen | droite | 8,0 s | 1,6 – 2,6 – 3,4 |
| Maria's (Rincón) | Facile | droite | 13,1 s | 1,5 – 1,9 – 4,0 |
| Saint-Leu (Réunion) | Difficile | gauche | 9,5 s | 0,8 – 2,7 – 3,4 |
| Taapuna (Tahiti) | Difficile | gauche | 8,0 s | 1,9 – 3,0 – 4,0 |
| La Gravière (Hossegor) | Expert | les deux | 6,5 s | 2,4 – 2,9 – 3,4 |
| Tres Palmas (Rincón) | Expert | droite | 11,2 s | 2,0 – 3,2 – 6,6 |
| Teahupo'o (Tahiti) | Expert | gauche | 5,3 s | 3,8 – 4,2 – 4,8 |

- **Relevés** : Litto3D Nouvelle-Aquitaine 2020-2022, Litto3D Réunion 2016 et lidar de Tahiti 2015 (Shom, IGN), à 5 m ; Porto Rico 2019 à 1 m, complété à 3 m environ (NOAA).
- **Teahupo'o est reconstitué** : seule existe la grille de 20 m du Shom. Elle est lissée sur 50 m le long du récif, et la fiche du spot dit « relevé approché ».
- **Îlot de sable** à Teahupo'o et Taapuna : le vrai récif est séparé de la côte par un lagon. Un îlot posé 90 m derrière la crête donne une plage face à la vague (`ilot` dans `tools/generer_monde.py`). Devant la crête, rien ne change.
- **Côte des Basques** : à marée haute, la vraie plage disparaît sous l'eau jusqu'à la falaise. 80 m de sable sont ajoutés au pied pour pouvoir y marcher.
- **Tres Palmas** : la vraie vague casse plus au large ; elle est ramenée dans la grille, comme Mavericks.
- **Teahupo'o** est mis en pointe plus fort que les autres (`angles` dans `data/caracteres.json`), sinon la vague ne durait que 4 s.
- **Climat d'Aquitaine** : 1,57 m et 9,6 s en moyenne, 80 % de la houle autour de 300° (Abadie et al., 2005).
- **Climat de Rincón** : calculé ici sur les relevés de la bouée 41115 (2019, 2022, 2023) : 1,16 m et 10,3 s de novembre à mars, 0,73 m de mai à septembre ; houles de plus de 1,5 m entre 330° et 30°.
- **Climat de La Réunion** : houles australes de sud-ouest, 17 épisodes par an en moyenne ; alizés de sud-est (DEAL).
- **Climat de Tahiti** : 2 m et 11,2 s en moyenne en Polynésie (Barruol et al., 2006) ; houles du sud l'hiver austral, du nord-ouest l'été.
- Dispersions, saisons à parts égales et part de houle qui contourne la pointe de Rincón (60 % au moins) : choix de jeu.
- **Marées** : Shom (Lacanau, Capbreton, Saint-Jean-de-Luz, Saint-Leu, Papeete, Vairao), NOAA (Magueyes Island).

Sources : https://comptes-rendus.academie-sciences.fr/geoscience/item/10.1016/j.crte.2005.03.012.pdf ; https://www.ndbc.noaa.gov/station_page.php?station=41115 ; https://www.reunion.developpement-durable.gouv.fr/IMG/pdf/2a_deal_fiches_evenements_remarquables_houle_australe_2007_a4_300524.pdf ; https://data-ww3.ifremer.fr/BIB/Barruol_etal_GJI2006.pdf ; https://thesurfingsite.com/surf-destinations-rincon.html ; https://www.strikemission.app/spots/teahupoo

## Difficulté du jour (2026-12-28, demandée par le joueur)
`Journee.difficulte` additionne la hauteur (de plus en plus forte), le creux, la vitesse de déroulement le long de la crête, et la hauteur rapportée à l'eau qui reste là où la lèvre retombe. Quatre seuils donnent les cinq niveaux ; tout se règle dans `difficulte` de `data/journee.json`. C'est une formule de jeu, calée pour que les spots retrouvent leur réputation un jour ordinaire.
La fiche de la carte montre la difficulté du jour et l'habituelle (`niveau` dans `data/caracteres.json`, aussi utilisé par le planisphère). C'est celle du jour qui multiplie les points. Quand un spot a une gauche et une droite, la plus dure compte.
Sur 12 journées par spot, la difficulté médiane reste à un niveau au plus de l'habituelle (`tools/banc_cote.gd`). Saint-Tugen passe de Difficile à Moyen et Maria's de Moyen à Facile : leurs vagues calculées sont plus douces que prévu.

## Décors (validés en image par le joueur le 2026-12-28)
- **Californie** : collines dorées et chênes, falaises ocre en couches, palmiers fins, deux postes de secours.
- **Landes** (Hossegor, Lacanau) : grande dune, oyats, ganivelles avec deux passages, 130 pins maritimes et la forêt derrière.
- **Pays basque** (Côte des Basques) : falaises vertes, plage plate.
- La terre haute d'Hossegor et de Lacanau est du sable : le relevé ne la compte plus comme de la roche (`dune` dans `tools/generer_monde.py`).

## Hors étape
Carnet, records et planches (étape 14), météo réelle, marée qui bouge pendant la session, foule et requins.

## Critères de réussite
- Waikiki et Pipeline se reconnaissent et se surfent de façon nettement différente.
- Au moins douze spots hors Finistère, sur au moins quatre régions et quatre niveaux de difficulté.
- 60 images par seconde sur la plage, comme en Finistère.

## Tester
`jeu surfing` dans Termux, puis ▶ dans Godot.

## Sources
- Oahu, Maui : https://www.fisheries.noaa.gov/inport/item/65476 ; Californie et Porto Rico : catalogue https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/laz/index.html ; aucune restriction d'accès ni licence indiquée pour Oahu, seulement une citation demandée (faite dans le README)
- Shom, Litto3D et lidar de Tahiti, licence ouverte 2.0 : https://diffusion.shom.fr/donnees/altimetrie-littorale.html
- Tahiti à 20 m : https://diffusion.shom.fr/donnees/bathymerie/mnt-topo-bathymetrique-cotier-de-tahiti.html
- Houle à Oahu : https://www.pacioos.hawaii.edu/voyager/info/sea_surface_wave_significant_height.html ; https://uhslc.soest.hawaii.edu/outreach/climo/nshore/ns_climo_obs_table.pdf
