# Palette - the only colours the game uses

status: active

One warm storybook palette. Every asset (characters, props, background, UI) picks from it; if something new needs a colour that isn't here, add it here first. The generator `_tools/art/palette.py` holds the same values, so code and this page never disagree.

Each material has three tones: **base**, **shadow** (cel shadow, on the side away from the sun), **light** (highlight and rim light, on the sun's side, upper right).

| Group | Base | Shadow | Light | Notes |
|---|---|---|---|---|
| Ink (outer lines) | `#2b1a12` | | | warm brown-black, never pure black |
| Ink (inner lines) | `#4a2e1f` | | | thinner details, fur strokes |
| Sky | `#9fd6ee` top | `#dff2f4` horizon | | soft vertical gradient |
| Clouds | `#ffffff` | `#d9e9ef` | | inked with the soft ink at 60% |
| Far hills | `#c3dca4` | `#adcd8c` | `#d6e8b8` | calm, low contrast |
| Tree line | `#93bb7c` | `#7ea96a` | | silhouette only |
| Grass / ground | `#86c65c` | `#66a846` | `#abdc7c` | |
| Soil edge | `#9b7650` | `#7a5a3a` | | |
| Flowers | `#fffaf0` | `#ffd23f` centre | `#ffa9bf` pink | |
| Wood | `#c98d4e` | `#9c6433` | `#e6b77c` | grain `#7d4e27` |
| Metal (brackets, nails) | `#a2adb5` | `#6f7b85` | `#e8eef2` | |
| Stone (the seesaw rock) | `#b9b1a4` | `#8e8578` | `#dcd6cb` | warm grey, softer than the metal |
| Honey | `#ffb81f` | `#e0890f` | `#ffe27a` | |
| Clay (honey pot) | `#d9773a` | `#a8532a` | `#f2a066` | |
| Cloth (pot lid) | `#f4e6c4` | `#d8c194` | `#fffaf0` | string `#c0493a` |
| Moss fur | `#8a5a34` | `#68401f` | `#b27b4a` | |
| Moss belly and muzzle | `#f1d3a2` | `#d9b27c` | `#fff0d2` | |
| Pip fur | `#c9733a` | `#9a5226` | `#eb9a5c` | |
| Pip face and belly | `#f6dcb0` | `#ddb683` | `#fff2d8` | |
| Pip tail | `#6e4b3b` | `#4f3328` | `#8f6a55` | scale pattern in shadow tone |
| Teeth | `#fffaf0` | `#e3d7c0` | | |
| Nose | `#3a221a` | | `#8a6a5a` | |
| Hard hat | `#ffcc33` | `#e0a21a` | `#fff0a0` | sticker `#ff7b6b` |
| Leaf | `#6cc04a` | `#4e9a34` | `#a6e27f` | |
| Mouth inside | `#7a2e2a` | | `#ff8f8f` tongue | |
| Inner ears | `#d99a7a` | | | |
| Bark (Pip's stick) | `#9a6a3e` | `#6e4826` | `#c4915c` | |
| Eyes | `#fffdf6` | `#e4ded0` | | pupils are ink, two white highlights |
| Cheeks | `#ff8a8a` at 55% | | | |
| Ball | `#e63946` | `#b8232f` | `#ff8a93` | stripes `#fff1c9` and `#2fa8a0` |
| Go / play-again (green) | `#4cc45a` | `#2f9a3e` | `#a6ef98` | |
| House (orange) | `#ff9a2e` | `#d9731a` | `#ffcf8a` | |
| Settings button (teal) | `#38b2c2` | `#23879a` | `#9fe3ec` | also one logo letter colour |
| Exit / "no" button (red) | `#e63946` | `#b8232f` | `#ff8a93` | same tones as the ball |
| Menu panels | `#fff3d6` | `#ecd5a6` | `#fffbef` | settings and confirm boards |
| Disabled button | `#bdb6a8` | `#958e80` | `#e2ddd2` | |
| Star and sparkles | `#ffd23f` | `#e0a21a` | `#fff3a8` | |
| Contact shadow | `#2b1a12` at 22% | | | soft oval under everything that stands |

Characters use the most saturated tones; the background uses the calm ones, so the characters and the moving parts always stand out.
