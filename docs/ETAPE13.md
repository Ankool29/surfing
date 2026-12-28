# Étape 13 — Les spots du monde

Statut : En cours (cahier validé le 2026-12-28) — essai Waikiki et Pipeline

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
