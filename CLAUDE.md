# Surfing — notes pour Claude

Jeu mobile de surf en pixel art où la physique des vagues est réaliste, de la houle au large jusqu'à la fin du ride.
Principe : physique fondée sur les vraies lois (théorie linéaire de la houle, shoaling, critères de déferlement, eau peu profonde), pas une simulation complète des fluides.
Godot 4.8 (vérifiée le 2026-12-15), GDScript, rendu Mobile, paysage, cible Galaxy S25 Ultra. Le joueur parle français : réponses, commentaires et docs en français.

## Façon de travailler
- Applique la skill `ponytail` sur toute tâche de code : plus petit changement qui règle le problème.
- Aucun code sans cahier d'étape validé par le joueur (`docs/ETAPEn.md`, statut en tête).
- Ne lis que les fichiers utiles à la tâche, de façon ciblée. Commence par ce plan, pas par une exploration du dépôt.
- Réponses courtes : ce qui a changé et comment le tester (`jeu surfing` dans Termux, puis ▶ dans Godot).
- Mets à jour `docs/A_CORRIGER.md` quand un défaut est découvert ou corrigé.
- Nouveau phénomène physique : recherche sérieuse d'abord, formules et sources dans le cahier d'étape.

## Règles d'architecture
- Simulation séparée de l'affichage : les scripts de physique ne touchent à aucun nœud.
- Valeurs de jeu et constantes réglables dans `data/` (JSON), pas en dur.
- Calculs par colonne ou par cellule en GDScript seulement s'ils restent petits (quelques centaines de valeurs par image) ; le coloriage pixel par pixel se fait dans un shader.
- Pixel art : rendu basse résolution (480×270), filtre « nearest ». Graphismes PixelLab ; ne jamais mettre la clé PixelLab dans le dépôt.

## Plan du code
(vide : aucun code avant validation de l'étape 1)

## Ailleurs
- `docs/CONCEPTION.md` : décisions de conception et physique retenue. `docs/ETAPEx.md` : cahiers d'étape (lire seulement le dernier). `docs/A_CORRIGER.md` : défauts connus.

## Vérification
`timeout 180 godot --headless --import --path . < /dev/null` puis `timeout 120 godot --headless --path . -s res://tools/verif.gd < /dev/null` (binaire `Godot_v4.8-stable_linux.x86_64`). La même vérification tourne sur GitHub Actions à chaque push.
