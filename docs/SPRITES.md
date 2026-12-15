# Graphismes PixelLab

Compteur : 16 générations utilisées pour ce projet (abonnement : 327,9 restantes sur 2000 avant ce projet, le 2026-12-15). Plafond du joueur : aucun (décision du 2026-12-15).

## Images
| Fichier | Outil | Coût | Prompt |
|---|---|---|---|
| `art/reference/style_ancrage.png` (256×144) | create-image-pro-flash, seed 7 | 9 | pixel art video game scene, side-on front view of a huge glassy barreling ocean wave peeling from right to left at golden sunset; the curling lip throws over a dark hollow tube on the left, smooth translucent turquoise face backlit by the low orange sun, white spray at the lip, whitewater foam trailing on the far left, calm sea and horizon behind, warm orange pink purple gradient sky, small dark surfer silhouette riding inside the barrel; high contrast silhouette style, rich colors, crisp clean pixels, detailed, beautiful |

Rôle : image d'ancrage du style (palette, contours, rendu) pour toutes les générations suivantes. Pas un élément du jeu tel quel.
| `art/vague/rouleau_plongeant.png` (192×128) | create-image-pro-flash, seed 11, style = recadrage 192×128 de l'ancrage | 6 | pixel art game sprite: the breaking curl section of a big ocean wave seen from the front, peeling from right to left; the thick lip throws forward and down over a dark hollow tube opening on the left side; translucent turquoise wave face glowing with orange sunset light from behind; white spray and foam along the lip edge; the right side continues as the smooth rising wave face; isolated on transparent background, no surfer, no sky, no horizon, no sun |
| `art/vague/rouleau_plongeant_anim.png` (8 × 192×128) | animate-pixminimax, seed 5, 8 images | 1 | the breaking wave keeps pouring: the lip continuously throws forward and curls down into the tube, white spray flies off the top of the lip, water streams upward along the glowing face; seamless loop, the camera does not move and the wave stays in place |
