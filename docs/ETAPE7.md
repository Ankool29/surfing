# Étape 7 — Le vent

Statut : En cours (cahier validé le 2026-12-26 ; livré, à tester sur téléphone)

## Objectif
Le vent joue deux fois. Au large, il fabrique la houle. Sur le spot, il rend la même vague propre et creuse, ou molle et hachée. On ne règle plus la houle à la main : elle vient de la météo.

## Physique

### 1. Le vent au large fabrique la houle
Une tempête = vitesse du vent U, longueur de mer X où il souffle, durée, distance D jusqu'au spot, direction.
- Croissance limitée par X (Coastal Engineering Manual) : g·H/u*² = 0,0413·(g·X/u*²)^½ et g·T/u* = 0,651·(g·X/u*²)^⅓, avec u*² = Cd·U² et Cd = 0,001·(1,1 + 0,035·U).
- Durée nécessaire pour profiter de tout X : t = 77,23·X^0,67 / (U^0,34·g^0,33). Si la tempête est plus courte, on calcule avec le X que cette durée permet.
- Voyage : l'énergie s'étale en s'éloignant, loin de la tempête comme 1/D² environ, donc la hauteur comme 1/D. Retenu : H au spot = H·X/(X + D). Les vagues longues voyagent plus vite (cg = gT/4π) et arrivent en tête : la période s'allonge un peu avec la distance (réglage de jeu, calé sur les abaques).

### 2. Le vent sur le spot change la vague
Repère : W = vent dans le sens de la vague ÷ vitesse de la vague. Positif : vent de mer ; négatif : vent de terre.
- **Où elle casse** : le vent de terre retarde la cassure, qui se fait dans moins d'eau ; le vent de mer l'avance, dans plus d'eau. En laboratoire, le rapport H/h à la cassure bouge d'environ +10 % d'un côté à −40 % de l'autre, par vent fort. L'indice de Weggel sera multiplié par un facteur dans ces bornes. La ligne de cassure se déplace donc, et le déroulement avec elle.
- **Le tube** : mesuré au Surf Ranch sur des vagues de 2,25 m, l'aire du tube passe d'environ 0,20·H² par vent de mer (W ≈ 0,75) à 0,40·H² par vent de terre (W < −0,4), puis n'augmente plus. Le tube est aussi plus rond : largeur/longueur de 0,25 à 0,48.
- **La hauteur** de la vague change peu : on n'y touche pas.
- **L'effet est plus fort** sur les vagues à la limite entre molle et creuse : les bancs de sable en profiteront le plus.

## Contenu
1. **Météo du large** : trois curseurs remplacent houle, période et direction : force de la tempête, distance, direction. La houle obtenue s'affiche (« 1,8 m, 13 s »). La taille et la durée de la tempête viennent avec la météo.
2. **Vent du spot** : une petite flèche sur la carte, à tourner et allonger au pouce. Un mot clair à côté : « vent de terre, 20 km/h ».
3. **Bouton « Météo au hasard »** : tire une tempête et un vent local vraisemblables.
4. **Vague** : cassure plus tôt ou plus tard, tube plus grand ou plus petit, selon le vent.
5. **Aspect de l'eau** : sans vent, eau d'huile ; vent de terre, face lisse et panache d'embruns arraché vers le large ; vent de mer, clapot sur la face, crête qui s'effrite, moutons au loin ; vent de côté, embruns et rides de travers.
6. **Glisse** : le clapot freine et secoue la planche ; le vent de terre freine la descente au départ et tient la planche haut sur la face ; le vent dans le dos pousse un peu.
7. Réglages dans `data/vent.json`, physique dans `scripts/vent.gd`, sans nœud.

## Hors étape
Comparer plusieurs spots et choisir le meilleur du jour, évolution de la météo dans la journée (étape 8). Marée, séries de vagues, son du vent, pluie et ciel changeant.

## Critères de réussite (sur le téléphone)
1. On reconnaît le vent de terre et le vent de mer rien qu'en regardant la vague.
2. Le même spot devient nettement meilleur ou moins bon quand on tourne la flèche.
3. Une tempête lointaine donne une houle longue ; un vent proche, une houle courte.
4. On sent le clapot dans la glisse, sans que la chute paraisse injuste.
5. « Météo au hasard » donne souvent quelque chose de surfable, pas toujours.
6. Toujours autour de 120 images par seconde, jamais moins de 60.

## Contrôle sans écran
Banc `tools/banc_vent.gd` : houle comparée au calcul direct des formules ; limites par longueur et par durée ; déplacement de la cassure dans le bon sens et dans les bornes mesurées ; aire du tube entre 0,20 et 0,42·H² ; le pilote tient ses vagues par vent de terre et sans vent, et moins bien par fort vent de mer ; vent nul = exactement la vague de l'étape 6.

## Choix faits en codant
- Le tube du jeu était déjà plus grand que nature (0,95·H² sans vent) : on garde les proportions mesurées entre les vents, pas les aires absolues (contrôle prévu entre 0,20 et 0,42 abandonné). Grand tube : environ 1,3 fois le tube sans vent.
- Le vent agit selon la direction de la vague à l'endroit où elle casse : un vent de côté est « de terre » sur un bord d'un récif et « de mer » sur l'autre.
- Poussée de l'air sur le surfeur comptée en écart avec un air calme : sans vent, la glisse est exactement celle de l'étape 6.
- La houle est bornée entre 0,2 et 6 m. La taille et la durée de la tempête ne se règlent pas : elles changent avec « Météo au hasard ».

## Résultats sans écran (2026-12-26)
Houle conforme aux formules (à 4 % près) ; cassure dans moins d'eau et plus creuse par vent de terre, l'inverse par vent de mer, sur les trois familles ; pilote sur récif : 100 % du ride par vent de terre ou sans vent, 59 % par vent de mer de 18 km/h, 47 % à 29 km/h ; météo au hasard : 34 fois sur 60 surfable sur un même spot, 51 en cherchant un nouveau spot.

## Risques
- Le tube agrandi demande une troisième forme dans `data/vague3d.bin`, à reporter à l'identique dans le shader et dans `VagueForme`.
- Le clapot ne doit pas brouiller le pixel art : essai isolé en image avant de l'intégrer.
- Le facteur d'éloignement et l'allongement de la période sont simplifiés : c'est une météo de jeu, pas une prévision.

## Sources
- Croissance des vagues avec le vent : *Coastal Engineering Manual*, partie II-2, éq. II-2-35 et 36 — https://coastalengineeringmanual.tpub.com/Part-II-Chap2/Part-II-Chap20049.htm
- Étalement de la houle loin des tempêtes : Collard, Ardhuin, Chapron, *Observation of swell dissipation across oceans* — https://arxiv.org/pdf/0809.2497
- Sens du vent, profondeur et type de déferlement : Douglass et Weggel (1988) — https://icce-ojs-tamu.tdl.org/icce/article/view/4253
- Variation de H/h à la cassure (synthèse de Douglass, King et Baker) : Zdyrski et Feddersen (2022) — https://arxiv.org/pdf/2110.05519
- Aire et forme du tube selon le vent, en vraie grandeur : Feddersen et al. (2023), *Journal of Fluid Mechanics* — https://www.cambridge.org/core/journals/journal-of-fluid-mechanics/article/crossshore-windinduced-changes-to-fieldscale-overturning-wave-shape/4236FD21F9A9EA5AFCF6ED8966B93596
