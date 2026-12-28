# Étape 15 — Quatre planches

Statut : En attente (2026-12-28) — séparée de l'étape 14, dont elle utilise la sauvegarde ; à relire et valider le moment venu, aucun code avant

## Objectif
Quatre planches qui glissent vraiment différemment, à choisir selon la vague du jour.

## Les planches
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

## Critères de réussite (sur le téléphone)
- Les yeux fermés sur le nom, on sent quelle planche on a sous les pieds.
- Aucune planche n'est la meilleure partout.

## Contrôle sans écran
Le même pilote, quatre planches, trois tailles de vagues (1 m, 1,8 m, 3 m). Chacune doit gagner dans son domaine, aucune dans les trois ; la courte doit donner exactement les chiffres d'aujourd'hui.

## Sources
Les tendances sont établies ; aucune mesure publiée ne donne les facteurs exacts, ils seront donc réglés au banc et au pouce.
- Surface mouillée, courbure, longueur, largeur, queue et leurs effets ; fish rapide dans le mou mais qui dérape dans le raide — https://www.surfertoday.com/surfing/everything-you-need-to-know-about-surfboard-design-and-performance/amp
- Volume et départ plus tôt, courbure et maniabilité, queue large et portance dans les petites vagues — https://www.evo.com/guides/how-to-choose-a-surfboard
- Longueurs et usages des familles (courte, fish, gun, longue) — https://clubofthewaves.com/feature/types-of-surfboard/
- Une planche au planing : portance hydrodynamique et frottement (comparaison numérique planche moderne et alaia, 2017) — https://www.scitepress.org/Papers/2017/64884/64884.pdf
