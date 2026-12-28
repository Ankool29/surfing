# Étape 13 — Les spots du monde

Statut : Cahier à valider (2026-12-28) — aucun code avant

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
- Un spot n'entre que s'il offre 6 s de vague dans certaines conditions, comme en Finistère.
- Un spot sans relevé fin n'est pas inventé : il reste dehors tant qu'aucune source libre n'est trouvée. Teahupo'o sera essayé sur sa grille de 20 m, et signalé comme approché s'il entre.
- Le poids reste raisonnable : environ 0,8 Mo par spot. Une seule région en mémoire.

## Risques
- Sur un récif, les vagues sont souvent plus brusques que sur du sable : la forme « grand tube » peut devoir être retouchée.
- Mavericks et Waimea dépassent les tailles testées jusqu'ici.
- Les bancs de sable (Ocean Beach, Hossegor) bougent : le jeu garde ceux du jour du relevé.

## Hors étape
Carnet, records et planches (étape 14), météo réelle, marée qui bouge pendant la session, foule et requins.

## Critères de réussite
- Waikiki et Pipeline se reconnaissent et se surfent de façon nettement différente.
- Au moins douze spots hors Finistère, sur au moins quatre régions et quatre niveaux de difficulté.
- 60 images par seconde sur la plage, comme en Finistère.

## Tester
`jeu surfing` dans Termux, puis ▶ dans Godot.

## Sources
- Oahu, Maui : https://www.fisheries.noaa.gov/inport/item/65476 ; Californie et Porto Rico : catalogue https://noaa-nos-coastal-lidar-pds.s3.amazonaws.com/laz/index.html (licence à noter jeu par jeu avant intégration)
- Shom, Litto3D et lidar de Tahiti, licence ouverte 2.0 : https://diffusion.shom.fr/donnees/altimetrie-littorale.html
- Tahiti à 20 m : https://diffusion.shom.fr/donnees/bathymerie/mnt-topo-bathymetrique-cotier-de-tahiti.html
- Houle à Oahu : https://www.pacioos.hawaii.edu/voyager/info/sea_surface_wave_significant_height.html ; https://uhslc.soest.hawaii.edu/outreach/climo/nshore/ns_climo_obs_table.pdf
