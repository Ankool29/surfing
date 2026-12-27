# Étape 12 — La progression : records, carnet des spots, planches

Statut : Proposée (2026-12-27, à valider par le joueur ; aucun code avant)

## Objectif
Que chaque journée laisse quelque chose : un record à battre, une côte qu'on apprend à connaître, une planche de plus à essayer.

## Constat
- Rien n'est gardé à la fermeture, sauf le bouton du son.
- Les spots sont refaits au hasard chaque jour : un nom peut désigner deux fonds différents. Un carnet n'aurait pas de sens tel quel.
- Une seule planche ; le décor change, pas la glisse.

## A. Une côte fixe
- Quatorze spots pour toujours : les quatorze noms existants, chacun avec son fond et son orientation (pointe, récif ou plage). La même côte pour toutes les parties.
- Chaque jour, quatre d'entre eux sont proposés, avec une météo tirée au hasard comme aujourd'hui.
- On apprend donc que tel récif marche par houle longue et vent de terre : la connaissance devient une force pour choisir.
- Si aucun des quatre ne donne de vague correcte (note minimale actuelle), on retire la météo, jamais le fond d'un spot.

## B. Le carnet
- Petite icône de carnet sur la plage, sous les jumelles. Deux pages.
- **Records** : meilleure vague (points), plus long tube (s), plus longue vague (s), plus grande vitesse (km/h), plus grosse vague surfée (m), meilleure journée (total des vagues comptées), nombre de journées et de bons choix de spot.
- **Spots** : les quatorze, dans l'ordre de la côte. Jamais surfé : seulement le nom et « à découvrir ». Surfé : type, meilleure vague, et les conditions de ce jour-là (houle, période, vent).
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
1. Côte fixe, sauvegarde et records (sans image nouvelle) → essai sur le téléphone.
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
- Banc de la côte : quatorze spots distincts, identiques d'un lancement à l'autre ; sur 600 jours, les quatre du jour contiennent toujours une vague surfable et le bon choix change.
- Banc de la sauvegarde : écriture coupée, fichier vide, fichier abîmé, ancienne version.

## Sources
Les tendances sont établies ; aucune mesure publiée ne donne les facteurs exacts, ils seront donc réglés au banc et au pouce.
- Surface mouillée, courbure, longueur, largeur, queue et leurs effets ; fish rapide dans le mou mais qui dérape dans le raide — https://www.surfertoday.com/surfing/everything-you-need-to-know-about-surfboard-design-and-performance/amp
- Volume et départ plus tôt, courbure et maniabilité, queue large et portance dans les petites vagues — https://www.evo.com/guides/how-to-choose-a-surfboard
- Longueurs et usages des familles (courte, fish, gun, longue) — https://clubofthewaves.com/feature/types-of-surfboard/
- Une planche au planing : portance hydrodynamique et frottement (comparaison numérique planche moderne et alaia, 2017) — https://www.scitepress.org/Papers/2017/64884/64884.pdf
