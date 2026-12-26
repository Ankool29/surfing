# Graphismes PixelLab

Depuis le 2026-12-26, la vue de face n'utilise plus ces images (retirées du projet, toujours dans l'historique git) ; seule l'image d'ancrage du style reste.

Compteur : 39 générations utilisées pour ce projet (abonnement : 327,9 restantes sur 2000 avant ce projet, le 2026-12-15). Plafond du joueur : aucun (décision du 2026-12-15).

## Images
| Fichier | Outil | Coût | Prompt |
|---|---|---|---|
| `art/reference/style_ancrage.png` (256×144) | create-image-pro-flash, seed 7 | 9 | pixel art video game scene, side-on front view of a huge glassy barreling ocean wave peeling from right to left at golden sunset; the curling lip throws over a dark hollow tube on the left, smooth translucent turquoise face backlit by the low orange sun, white spray at the lip, whitewater foam trailing on the far left, calm sea and horizon behind, warm orange pink purple gradient sky, small dark surfer silhouette riding inside the barrel; high contrast silhouette style, rich colors, crisp clean pixels, detailed, beautiful |

Rôle : image d'ancrage du style (palette, contours, rendu) pour toutes les générations suivantes. Pas un élément du jeu tel quel.
| `art/vague/brut/plongeant.png` (192×128) | create-image-pro-flash, seed 11, style = recadrage 192×128 de l'ancrage | 6 | pixel art game sprite: the breaking curl section of a big ocean wave seen from the front, peeling from right to left; the thick lip throws forward and down over a dark hollow tube opening on the left side; translucent turquoise wave face glowing with orange sunset light from behind; white spray and foam along the lip edge; the right side continues as the smooth rising wave face; isolated on transparent background, no surfer, no sky, no horizon, no sun |
| `art/vague/brut/ap/` (8 × 192×128) | animate-pixminimax, seed 5, 8 images | 1 | the breaking wave keeps pouring: the lip continuously throws forward and curls down into the tube, white spray flies off the top of the lip, water streams upward along the glowing face; seamless loop, the camera does not move and the wave stays in place |
| `art/vague/brut/fond.png` (256×144) | create-image-pro-flash, seed 21, style = ancrage | 9 | pixel art video game background: golden hour sunset sky with soft orange pink purple gradient and a few stylized clouds, low orange sun just above the horizon on the right side, calm ocean below the horizon with the sun's shimmering orange reflection, the horizon line is perfectly straight and horizontal at 58 percent of the image height, no waves, no surfer, no land; crisp clean pixels, rich colors |
| `art/vague/brut/glissant.png` (192×128) | create-image-pro-flash, seed 31, style = recadrage de l'ancrage | 6 | pixel art game sprite: a gently crumbling ocean wave crest seen from the front, peeling from right to left; the top of the wave spills down the face as tumbling white foam, no hollow tube, rolling whitewater on the left side, translucent turquoise face lit by orange sunset light from behind on the right side; the right side continues as the smooth rising wave face; isolated on transparent background, no surfer, no sky, no horizon, no sun |
| `art/vague/brut/ag/` (8 × 192×128) | animate-pixminimax, seed 6 | 1 | the crumbling crest keeps spilling: white foam continuously tumbles down the front of the wave and churns at its base, spray flickers on top, the turquoise face shimmers; seamless loop, the camera does not move and the wave stays in place |
| `art/vague/brut/mousse.png` (192×64) | create-image-pro-flash, seed 41, style = bas de l'ancrage | 6 | pixel art game sprite: a long band of white churning whitewater foam rolling on the sea surface after a wave has broken, seen from the front, bubbly cream white foam with soft blue shadows and small splashes on top, lit by orange sunset light, wide and low, isolated on transparent background, no sky, no horizon |
| `art/vague/brut/am/` (8 × 192×64) | animate-pixminimax, seed 7 | 1 | churning whitewater foam: bubbles boil and roll in place, small splashes pop up and fall back, foam crests shimmer; seamless loop, the foam band stays in place and keeps its shape |

Embruns : particules dans le jeu (aucune génération).
