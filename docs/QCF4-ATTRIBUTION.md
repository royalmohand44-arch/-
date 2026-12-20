# QCF4 Hafs reader integration

This integration uses the QCF4 Hafs page glyphs and page-line map served by the
official Am9li9 Mushaf viewer:

- Glyph data: https://am9li9.com/data/QCF4-HafsData-604/qpc-v4-ayah-by-ayah-glyphs.json
- Page map: https://am9li9.com/data/QCF4-HafsData-604/qcf4hafs_page_map.json
- Official viewer: https://am9li9.com/mushaf

The page-specific TrueType fonts are from the user-provided
`QCF4-HAFS • @Am9li9.zip` archive attributed in its accompanying terms to
Ahmed Elgharib (@Am9li9). The font files are extracted and loaded unchanged:
their filenames and internal font metadata are not rewritten.

The accompanying archive states that the fonts are free for personal,
da'wah, and design use; must not be sold or repackaged into paid font bundles;
and must not be attributed to another creator. Preserve those terms and the
original credits when distributing the app.

## Runtime behavior

The app downloads and caches the official glyph data and page map on first use.
It uses HTTP byte-range requests to extract only the TTF for the requested page
from the uploaded archive, then caches that TTF locally. A page and its font
are available offline after they have been loaded once. Viewing a page for the
first time requires an internet connection.
