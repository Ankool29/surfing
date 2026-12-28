# Étape 14 — La progression : records, carnet des spots, planches

Statut : En attente (2026-12-27) — passe après les étapes 12 (Finistère) et 13 (monde) ; à relire et valider à ce moment-là, aucun code avant

## Demande du joueur (2026-12-28) — à intégrer au cahier avant de le valider
Une courbe d'apprentissage, des tournois, et voyager dans le monde entier pour essayer des vagues différentes. Proposition :
- **Le circuit** : chaque région s'ouvre en réussissant dans la précédente, des spots pour débutants vers les spots d'experts.
- **Un tournoi par région** : des séries contre des adversaires simulés de niveau croissant, les deux meilleures vagues comptent.
- **Apprendre** : un objectif simple par spot de débutant (tenir 10 s, premier virage, premier retour), puis le tube.
- Le mode actuel reste ouvert à côté, pour surfer sans enjeu dans les régions déjà ouvertes.
Le carnet, les planches et la sauvegarde ci-dessous servent de base au circuit.

## Objectif
Que chaque journée laisse quelque chose : un record à battre, une côte qu'on apprend à connaître, une planche de plus à essayer.

## Constat
- Rien n'est gardé à la fermeture, sauf le bouton du son.
- L'étape 12 donne des spots réels et permanents : le carnet s'appuie dessus.
- Une seule planche ; le décor change, pas la glisse.

## A. (remplacé par l'étape 12 : la vraie côte du Finistère)

## B. Le carnet
- Petite icône de carnet sur la plage, sous les jumelles. Deux pages.
- **Records** : meilleure vague (points), plus long tube (s), plus longue vague (s), plus grande vitesse (km/h), plus grosse vague surfée (m), meilleure journée (total des vagues comptées), nombre de journées et de bons choix de spot.
- **Spots** : ceux de la carte, dans l'ordre de la côte. Jamais surfé : seulement le nom et « à découvrir ». Surfé : type, meilleure vague, et les conditions de ce jour-là (houle, période, vent, marée).
- Au verdict, un record battu est signalé avec l'ancienne valeur ; les notes des quatre spots restent.
- Le mode libre ne compte pas.

## C. Quatre planches
Réglages dans `data/planches.json`, en facteurs appliqués à ceux de `data/surfeur.json`. La planche actuelle garde exactement sa glisse.

| Planche | Longueur | Forte dans | Faible dans | Ce qui change dans la physique |
|---|---|---|---|---|
| Courte (de départ) | 1,85 m | tout, surtout les virages | rien de marqué | réglages actuels |
| Fish | 1,70 m | petites vagues et vagues molles | grosses vagues raides : elle dérape | moins de traînée, moins d'accroche du rail |
| Longue | 2,75 m | petites vagues : part tôt, garde sa vitesse | virages lents, tubes étroits | départ plus facile, moins de traînée, rotation lente |
| Gun | 2,45 m | grosses vagues, clapot, tubes rapides | petites vagues : elle se traîne | plus d'accroche, moins secouée, rotation plus lente, traînée plus forte à basse vitesse |

- Chaque planche a sa vraie forme, sculptée comme l'actuelle (contour, courbure, épaisseur, queue), et ses décors.
- Choix sur la plage, par une petite icône de planche sous le carnet : on voit les quatre, avec une phrase claire chacune. On part avec celle choisie ; pas de changement pendant la session.
- Aucun bonus de points : une planche vaut par sa glisse.

### Déblocage
Par des exploits, pas par une monnaie. L'objectif est écrit sous la planche encore fermée.
- **Fish** : surfer 10 vagues.
- **Longue** : tenir 15 secondes debout sur une vague.
- **Gun** : surfer jusqu'au bout une vague de 2,5 m.

Seuils à ajuster : le pilote automatique doit montrer que chacun est atteignable, et le joueur devrait avoir les quatre planches en quelques journées.

## D. La sauvegarde
- Un fichier sur le téléphone (`user://carnet.json`), écrit à chaque fin de vague et au verdict.
- Écriture dans un fichier provisoire puis remplacement, avec une copie de la version d'avant : une coupure ne fait pas perdre le carnet. Fichier abîmé : on reprend la copie.
- Numéro de version dans le fichier, pour les étapes suivantes.
- Limite à connaître : le carnet reste lié à l'éditeur Godot du téléphone. Quand le jeu deviendra une application à part, il faudra le transférer.

## Ordre de travail
1. Sauvegarde et records (sans image nouvelle) → essai sur le téléphone.
2. Maquette du carnet et des quatre planches, envoyée en image avant d'entrer dans le jeu.
3. Glisse des planches et déblocages → essai sur le téléphone.

## Hors étape
Argent ou boutique, classement en ligne, amélioration du surfeur, défis du jour, plus de quatre planches, dérives au choix, appli APK, plage vivante.

## Critères de réussite (sur le téléphone)
- Fermer complètement le jeu et le rouvrir : records, spots et planches sont là.
- On reconnaît un spot déjà surfé, et le carnet aide à choisir.
- Les yeux fermés sur le nom, on sent quelle planche on a sous les pieds.
- Aucune planche n'est la meilleure partout.
- Images par seconde inchangées en surfant.

## Contrôle sans écran
- Banc des planches : le même pilote, quatre planches, trois tailles de vagues (1 m, 1,8 m, 3 m). Chacune doit gagner dans son domaine, aucune dans les trois ; la courte doit donner exactement les chiffres d'aujourd'hui.
- Banc de la sauvegarde : écriture coupée, fichier vide, fichier abîmé, ancienne version.

## Sources
Les tendances sont établies ; aucune mesure publiée ne donne les facteurs exacts, ils seront donc réglés au banc et au pouce.
- Surface mouillée, courbure, longueur, largeur, queue et leurs effets ; fish rapide dans le mou mais qui dérape dans le raide — https://www.surfertoday.com/surfing/everything-you-need-to-know-about-surfboard-design-and-performance/amp
- Volume et départ plus tôt, courbure et maniabilité, queue large et portance dans les petites vagues — https://www.evo.com/guides/how-to-choose-a-surfboard
- Longueurs et usages des familles (courte, fish, gun, longue) — https://clubofthewaves.com/feature/types-of-surfboard/
- Une planche au planing : portance hydrodynamique et frottement (comparaison numérique planche moderne et alaia, 2017) — https://www.scitepress.org/Papers/2017/64884/64884.pdf
