# Stellia artwork sources

Phase 5B uses five original celestial illustrations generated with the built-in OpenAI ImageGen tool from text prompts. The lineup uses abstract studies for each artist. The photos, Figma exports, lower-resolution crops, and linked sources remain in the ignored `references/` directory. The reference pack does not establish redistribution rights, so the app ships the original illustrations.

| Bundled asset | Use |
| --- | --- |
| `assets/event/among-the-stars.webp` | Home campaign artwork |
| `assets/event/quang.webp` | Quang Hùng MasterD lineup artwork |
| `assets/event/duong.webp` | Dương Domic lineup artwork |
| `assets/event/congb.webp` | CONGB lineup artwork |
| `assets/event/captain.webp` | Captain Boy lineup artwork |

The originals were resized with preserved aspect ratios and encoded as WebP for a combined footprint of about 173 KiB. All five assets are bundled locally. The logo and ambient particles are drawn in Flutter. Text is live UI. Bundled font licenses are beside the font files in `assets/fonts/`.

## ImageGen prompt set

**Home**

> Original digital campaign artwork for Stellia, a fictional Vietnamese concert in a Luxury Editorial × Romantic Galaxy style. Deliver one square hero artwork, full bleed, no lettering, no people, no logos. A single centered sculptural elongated FOUR-POINT silver and pearl-pink star, with inward-curved sides and only one main vertical point pair and one main horizontal point pair. A single broad orbital band of dusty mauve, pale lavender and rose light sweeps diagonally behind and in front of the sculpture, like a long exposure. Add restrained deep violet and blue-black dust clouds in the corners, small sparse pinpoint stars, subtle analog film grain. Emphasize layered luminous depth, a believable physical chrome sculpture and dramatic luxury fragrance editorial lighting. The scene must feel romantic and elegant, with well-controlled black levels and a crystalline focal point, no bright cyberpunk colors, no stock 3D icons. Hero center near x=50%, y=47%, generous outer midnight navy edges around focal objects for phone and wide crops. It will transition into a dark navy application at the bottom.

**Lineup**

> Create a portrait-format original abstract editorial artist-card artwork for the fictional Stellia concert gallery. Main sculpture: {subject}. Palette: {palette}. The style is realistic luxury fragrance campaign object photography, suspended in a dark Romantic Galaxy shadow with sparse subtle celestial dust, velvet dark background, skimming rim light and strong sculptural form. Graphic clarity at thumbnail scale. Center the sculpture with enough headroom and keep the outer edges dark. The main object should fill the center 70% of the portrait, subtle analog grain, no borders. This is a symbolic stand-in for a photograph, so no people, no faces, no silhouettes of people, no words, no icons or logos. Produce one unified composition.

| Asset | Subject | Palette |
| --- | --- | --- |
| `quang.webp` | Lavender-white four-point concave sculptural star with translucent crystal edges, asymmetric engraved orbital arcs | Soft pale lilac, warm pearl pink, midnight plum |
| `duong.webp` | Vertical pearl-blue eclipse loop, a single icy chrome open ring with the edges turning into a ribbon and a small luminous sphere at its center | Icy blue, silver pearl, desaturated ultraviolet |
| `congb.webp` | Suspended faceted pearlescent quartz prism, triangular crystals and restrained angular reflected light | Tender blush, amethyst, deep aubergine |
| `captain.webp` | Silvery crescent blade wrapped in one luminous folded ribbon, an elegant flowing comet sculpture | Mist lavender, muted floral rose, indigo black |

## Replacing artist images later

1. Export each authorized portrait as a 2:3 WebP, about 720 × 1080 pixels, with the face near the upper center. Check the crop at both thumbnail and full-gallery sizes.
2. Put the file directly in `assets/event/`, for example `assets/event/quang-portrait.webp`. In `lib/features/event/stellia_event.dart`, set `portraitAsset: 'assets/event/quang-portrait.webp'` on `LineupArtist.quangHung`. Use the same optional field on `duongDomic`, `congb` or `captainBoy` for their portraits.
3. Keep each existing `artworkAsset` path and illustration. The shared image widget uses that illustration during loading or when the portrait cannot be read. Files directly in `assets/event/` are already covered by `pubspec.yaml`. A new directory needs its own asset entry.
4. Fully restart the app. Check the portrait in Home, tap it to open that artist in Lineup, and inspect the full crop, adjacent slide, and Hero transition. Flip the device or resize the browser to confirm both views still use the same image. Update this file with the authorized source and usage rights.

Phase 5C uses the original `duong.webp` ring for Moonlight Glass, `among-the-stars.webp` for Celestial Platinum, and a silver-blue rendering of `congb.webp` for Stardust Silver. Portrait changes do not affect these ticket artworks.
