# Stellia — Artwork

Stellia uses five AI-generated celestial illustrations created with OpenAI ImageGen from text prompts. The visual direction combines luxury editorial design with a romantic galaxy theme.

The four lineup illustrations are abstract sculptures associated with the artist cards. They are not photographs, portraits, or visual depictions of the artists themselves. **No real artist photographs are bundled with the application.** I chose to retain these illustrations to maintain a consistent visual identity and avoid redistributing photographs without established usage rights.

Stellia is a fictional concert developed for an academic project. The artist names are used only for an illustrative lineup and do not imply participation, endorsement, or affiliation.

## Bundled assets

| Asset | Usage | Visual subject |
| --- | --- | --- |
| `assets/event/among-the-stars.webp` | Home campaign; Celestial Platinum ticket | Four-point silver and pearl-pink star with an orbital band |
| `assets/event/quang.webp` | Quang Hùng MasterD lineup card | Lavender-white sculptural star |
| `assets/event/duong.webp` | Dương Domic lineup card; Moonlight Glass ticket | Pearl-blue eclipse ring |
| `assets/event/congb.webp` | CONGB lineup card; Stardust Silver ticket (silver-blue treatment) | Faceted pearlescent quartz prism |
| `assets/event/captain.webp` | Captain Boy lineup card | Silvery crescent and folded ribbon |

The illustrations were resized while preserving their aspect ratios and encoded as WebP. They are bundled locally in `assets/event/`. The logo and ambient particles are drawn in Flutter, and interface text is rendered separately. No remote image service is required.

## Generation prompts

The following prompts document how the artwork was generated.

### Home campaign

> Original digital campaign artwork for Stellia, a fictional Vietnamese concert in a Luxury Editorial × Romantic Galaxy style. Deliver one square hero artwork, full bleed, no lettering, no people, no logos. A single centered sculptural elongated FOUR-POINT silver and pearl-pink star, with inward-curved sides and only one main vertical point pair and one main horizontal point pair. A single broad orbital band of dusty mauve, pale lavender and rose light sweeps diagonally behind and in front of the sculpture, like a long exposure. Add restrained deep violet and blue-black dust clouds in the corners, small sparse pinpoint stars, subtle analog film grain. Emphasize layered luminous depth, a believable physical chrome sculpture and dramatic luxury fragrance editorial lighting. The scene must feel romantic and elegant, with well-controlled black levels and a crystalline focal point, no bright cyberpunk colors, no stock 3D icons. Hero center near x=50%, y=47%, generous outer midnight navy edges around focal objects for phone and wide crops. It will transition into a dark navy application at the bottom.

### Lineup illustrations

> Create a portrait-format original abstract editorial artist-card artwork for the fictional Stellia concert gallery. Main sculpture: {subject}. Palette: {palette}. The style is realistic luxury fragrance campaign object photography, suspended in a dark Romantic Galaxy shadow with sparse subtle celestial dust, velvet dark background, skimming rim light and strong sculptural form. Graphic clarity at thumbnail scale. Center the sculpture with enough headroom and keep the outer edges dark. The main object should fill the center 70% of the portrait, subtle analog grain, no borders. This is a symbolic stand-in for a photograph, so no people, no faces, no silhouettes of people, no words, no icons or logos. Produce one unified composition.

| Asset | Subject | Palette |
| --- | --- | --- |
| `quang.webp` | Lavender-white four-point concave sculptural star with translucent crystal edges, asymmetric engraved orbital arcs | Soft pale lilac, warm pearl pink, midnight plum |
| `duong.webp` | Vertical pearl-blue eclipse loop, a single icy chrome open ring with the edges turning into a ribbon and a small luminous sphere at its center | Icy blue, silver pearl, desaturated ultraviolet |
| `congb.webp` | Suspended faceted pearlescent quartz prism, triangular crystals and restrained angular reflected light | Tender blush, amethyst, deep aubergine |
| `captain.webp` | Silvery crescent blade wrapped in one luminous folded ribbon, an elegant flowing comet sculpture | Mist lavender, muted floral rose, indigo black |

## Typography

The application uses Be Vietnam Pro and Cormorant Garamond. Their bundled license files are located in [`assets/fonts/`](assets/fonts/).
