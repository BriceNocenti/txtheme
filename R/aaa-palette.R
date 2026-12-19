# PURPOSE: the declared grids -- every colour, every place a colour is painted, every syntax token,
#   every brand role, every surface of the RStudio theme. This is the ONLY file a colour is decided in.
# ROLE: the single source the generator reads. Everything under inst/ and _extensions/ is written
#   from here by build_theme(); nothing downstream is edited by hand.
# KEY CONSTRAINTS:
#   - One grid per NAMESPACE a key belongs to: a colour name is ours, a `--bs-*` property is
#     Bootstrap's, a skylighting token is pandoc's, a brand role is Quarto's, a selector of the RStudio
#     theme is Ace's (TX_ACE; TX_ANSI is its terminal palette). Folding
#     them would force some hexes (the accent blue is also the Function token and the brand primary;
#     the gold is bold, the blockquote rule and an annotation class) to be stated more than once,
#     which is the one thing a grid may not do.
#   - A hex appears ONCE, in TX_PALETTE. Every other grid carries a foreign key to it, checked at load
#     by R/zzz-checks.R.
#   - `oklch` is the coordinate READ BACK off the hex, `spec` the construction the hex came from
#     where it has one. Both are re-derived and diffed at load, so neither can record a colour it
#     does not have.
# See: dev/design.md for the palette's rationale, R/build-theme.R for what is written from it.

# The modes a colour can declare, in the order a consumer meets them: `dark` is the half the palette
# was designed in, `light` the half derived from it. Everything downstream takes one of these as an
# ARGUMENT -- tx_hex(), every emitter, the contrast report, the per-mode check.
TX_MODES <- c("dark", "light")

# === SECTION: the colours =========================================================================
# name          the key everything else refers to
# dark          the hex on a dark page
# dark_spec     how that hex is DERIVED, where it is: "oklch <L> <C> <H>", or "tint <colour> <amount>".
#               Checked at load -- a hex that no longer matches its own construction is a silent drift.
# dark_oklch    what that hex IS: L C H, read back. Checked at load to 5e-3 / 5e-3 / 0.5 deg.
# light         the hex on a light page, and the same two columns after it. NA where the colour is
#               MODE-INDEPENDENT: the ten annotation hues and the note are one value in both modes by
#               construction (see the annotation block below), so a light cell there would be a
#               second name for the same colour.
# source        where the value comes from.
# why           filled ONLY where the value departs from its source, or where the departure is the point.
#
# The two halves are symmetric on purpose: a mode is an ARGUMENT everywhere downstream (tx_hex(),
# every emitter, the contrast report), never a second writer. Adding a third mode would be a third
# triple here and nothing else.
TX_PALETTE <- tx_grid(tx_tribble(
  ~name          , ~dark    , ~dark_spec            , ~dark_oklch        , ~light   , ~light_spec              , ~light_oklch       , ~source                                                                                 , ~why,

  # --- chrome ---------------------------------------------------------------------------------------------------------------------------------------------------------------------
  "page"         , "#21252b", NA                    , "0.263 0.013 258.4", "#FFFFFF", NA                       , "1.000 0.000 263.3", "Atom One Dark's ground -- what the editor shows"                                       , NA,
  "panel"        , "#282c34", NA                    , "0.293 0.016 264.3", "#F8F8F5", "oklch 0.978 0.004 100"  , "0.978 0.004 107.0", "Atom One Dark's raised surface"                                                        , NA,
  "ink"          , "#CDCBBC", NA                    , "0.840 0.020 100.7", "#34332C", "oklch 0.320 0.012 100"  , "0.320 0.012 100.4", "the maintainer's settings.json override"                                               , "the theme's own #fcfcfa is a near-white, which makes the text louder than the colours it sits among",
  "emphasis"     , "#fcfcfa", NA                    , "0.991 0.003 107.2", "#000000", NA                       , "0.000 0.000   0.0", "starless-monokai's own foreground; bootstrap's own --bs-emphasis-color on a light page", "demoted from body text to emphasis by the row above. Black on the light side is a DECISION, not a mirror: bold is loud enough on white without a hue, so the light half spends nothing on it (see the `bold` slot); on a dark page bold reads weakly, which is why the gold is added there",
  "border"       , "#3e4451", NA                    , "0.386 0.024 265.7", "#DAD9D3", "oklch 0.885 0.008 100"  , "0.884 0.008  99.0", "Atom One Dark"                                                                         , NA,
  "accent"       , "#61afef", NA                    , "0.730 0.121 245.3", "#1B7EC2", "oklch 0.573 0.135 245.2", "0.573 0.135 245.2", "Atom One Dark's blue -- also the Function token"                                       , "named `accent`, not `link`: Quarto silently promotes a `color.palette` entry whose NAME is a brand role (`link`, `primary`, `danger`, ...) to that role, in BOTH modes. Verified on 1.10.18 -- a palette key `link` put this blue on the light page at Lc 30. .onLoad() now refuses any such name",
  "accent-hover" , "#81bff2", "tint accent 0.2"     , "0.782 0.097 244.3", "#0069A7", "oklch 0.503 0.127 245.1", "0.503 0.127 245.1", "bootstrap's own dark-mode $link-shade-percentage"                                      , NA,
  "code-page"    , "#1f1f1f", NA                    , "0.239 0.000 263.3", "#F4F4EF", "oklch 0.965 0.006 100"  , "0.966 0.007 106.8", "VS Code's dark ground"                                                                 , "a starless theme sets no editor background, so the code block's ground is NAMED rather than inherited",
  "inline-code"  , "#fc9867", NA                    , "0.774 0.136  46.2", "#A54A14", "oklch 0.519 0.135 46.3" , "0.519 0.135  46.1", "starless-monokai's markup.inline.raw"                                                  , NA,

  # --- the heading ladder: warm-95-10 on a dark page, warm-24-32 on a light one ---------------------------------------------------------------------------------------------------------------------------------------------
  # One hue, the body ink's own (~100), lifted and given chroma back -- so a heading is LITERALLY the text colour, brighter. h6 is FLOORED on the ink at L 0.840 and nothing
  # goes below: the search that produced this family started because a heading was DARKER than the prose it led, and the floor is what stops that returning. A rung of
  # lightness buys ~0.02 of chroma at this hue (the sRGB ceiling is 0.086 at L 0.96, 0.107 at 0.95, 0.128 at 0.94), so the top rung asks for exactly what it can hold: one
  # rung higher and the ladder's first step would have been silently clipped away.
  # THE LIGHT HALF IS THE MIRROR, and a shallow one: h1 at L 0.240 down to h6 at 0.320, CEILINGED on
  # the ink instead of floored on it, so a heading is again the text colour with one step more
  # presence. It is nearly monochrome and that is the point -- at this lightness the warm hue holds
  # 0.05 of chroma at most, and a light course page is read as bookdown and pkgdown set one: the
  # size carries the hierarchy, the warmth only says whose page it is.
  "heading-1"    , "#FEF1A1", "oklch 0.950 0.10 100", "0.951 0.101 100.1", "#242003", "oklch 0.240 0.045 100"  , "0.241 0.046 101.8", "warm-95-10"                                                                            , NA,
  "heading-2"    , "#F5E9A3", "oklch 0.928 0.09 100", "0.928 0.090  99.6", "#282309", "oklch 0.256 0.042 100"  , "0.255 0.041  98.5", "warm-95-10"                                                                            , NA,
  "heading-3"    , "#ECE2A4", "oklch 0.906 0.08 100", "0.906 0.080 100.1", "#2B270F", "oklch 0.272 0.039 100"  , "0.271 0.039 100.0", "warm-95-10"                                                                            , NA,
  "heading-4"    , "#E5DB9D", "oklch 0.884 0.08 100", "0.885 0.081 100.1", "#2F2B16", "oklch 0.288 0.036 100"  , "0.287 0.035  98.8", "warm-95-10"                                                                            , NA,
  "heading-5"    , "#DED396", "oklch 0.862 0.08 100", "0.861 0.080  99.2", "#332F1C", "oklch 0.304 0.033 100"  , "0.304 0.032  97.8", "warm-95-10"                                                                            , NA,
  "heading-6"    , "#D6CC8F", "oklch 0.840 0.08 100", "0.839 0.080 100.0", "#363321", "oklch 0.320 0.030 100"  , "0.319 0.030  99.9", "warm-95-10, floored on the ink"                                                        , NA,

  # --- prose ----------------------------------------------------------------------------------------------------------------------------------------------------------------------
  "gold"         , "#e6ae02", NA                    , "0.781 0.160  85.2", NA       , NA                       , NA                 , "the maintainer's settings.json"                                                        , "MODE-INDEPENDENT on purpose. A yellow darkened for a light page goes muddy, and this one has been read on white: it stays as it is for the `resultat` annotation and the blockquote rule. Only BOLD changes side (see the `bold` slot)",
  "quote"        , "#B7B5AC", NA                    , "0.772 0.013  96.5", "#5F5E56", "oklch 0.480 0.012 96.5" , "0.480 0.013 101.1", "the maintainer's settings.json"                                                        , "a quote recedes: the ink's own hue, a step down in lightness",
  "note"         , "#c6bf93", NA                    , "0.799 0.059 100.1", NA       , NA                       , NA                 , "the page's own warm hue at C 0.06"                                                     , "the one annotation that keeps a fill: it must read as a few lines of light mode inside a dark one, not as a highlighter pen",
  "note-ink"     , "#2C2C2C", NA                    , "0.293 0.000 263.3", NA       , NA                       , NA                 , "the note's own text colour"                                                            , NA,

  # --- the code theme's remaining colours -----------------------------------------------------------------------------------------------------------------------------------------
  # Every other token reuses a colour already above: `ink` (Normal, Variable), `accent` (Function and friends), `inline-code` (Attribute, Information).
  "comment"      , "#8b8a8d", NA                    , "0.635 0.005 301.0", "#7B797E", "oklch 0.579 0.008 303.9", "0.579 0.008 303.9", "starless-monokai's #727072, lifted"                                                    , "measured on the three dark grounds a page can show, #727072 gives Lc 3.4 / 3.1 / 2.9 -- under WCAG AA everywhere, and a page is read smaller than an editor. #8b8a8d gives 4.8 / 4.5 / 4.1. It lands close to the punctuation grey, and that is fine: comments stay ITALIC, so the style carries the distinction the luminance no longer can",
  "keyword"      , "#ff6188", NA                    , "0.706 0.194   8.4", "#891B3D", "oklch 0.420 0.145 8.4"  , "0.420 0.145   8.4", "starless-monokai"                                                                      , NA,
  "string"       , "#a9dc76", NA                    , "0.836 0.142 130.7", "#517C16", "oklch 0.535 0.135 130.7", "0.535 0.135 130.7", "starless-monokai"                                                                      , NA,
  "constant"     , "#ab9df2", NA                    , "0.741 0.122 290.7", "#503894", "oklch 0.420 0.144 290.9", "0.420 0.144 290.9", "starless-monokai"                                                                      , NA,
  "datatype"     , "#78dce8", NA                    , "0.838 0.095 205.7", "#2AB9C7", "oklch 0.721 0.115 205.2", "0.721 0.115 205.2", "starless-monokai"                                                                      , NA,
  "punctuation"  , "#939293", NA                    , "0.661 0.002 324.1", "#6A686A", "oklch 0.520 0.004 325.1", "0.520 0.004 325.1", "starless-monokai's punctuation grey"                                                   , NA,

  # --- the pandoc-span annotation classes -----------------------------------------------------------------------------------------------------------------------------------------
  # MODE-INDEPENDENT BY CONSTRUCTION, which is why the annotations stylesheet needs no light/dark cascade at all: every one sits at medium OKLCH lightness (0.585-0.799)
  # with chroma at most 0.234, chosen to clear both #FFFFFF and a dark ground. `resultat` is the prose gold and `comment-bg` the note, so neither is a row here: one
  # colour, painted twice by TX_SLOTS.
  "enjeu"        , "#d64556", NA                    , "0.600 0.180  17.8", NA       , NA                       , NA                 , "the maintainer's Zettlr palette"                                                       , NA,
  "reflexivite"  , "#13c097", NA                    , "0.720 0.140 170.0", NA       , NA                       , NA                 , "the maintainer's Zettlr palette"                                                       , NA,
  "problematique", "#01a2d6", NA                    , "0.667 0.133 230.2", NA       , NA                       , NA                 , "the maintainer's Zettlr palette"                                                       , NA,
  "structure"    , "#83adbb", NA                    , "0.722 0.050 220.4", NA       , NA                       , NA                 , "the maintainer's Zettlr palette"                                                       , NA,
  "reference"    , "#488bfa", NA                    , "0.649 0.179 260.0", NA       , NA                       , NA                 , "the maintainer's Zettlr palette"                                                       , NA,
  "concept"      , "#b87bf5", NA                    , "0.696 0.180 305.3", NA       , NA                       , NA                 , "the maintainer's Zettlr palette"                                                       , NA,
  "terrain"      , "#d8714c", NA                    , "0.660 0.139  40.1", NA       , NA                       , NA                 , "the maintainer's Zettlr palette"                                                       , NA,
  "pertinent"    , "#05ae30", NA                    , "0.653 0.204 145.0", NA       , NA                       , NA                 , "the maintainer's Zettlr palette"                                                       , NA,

  # --- the five hues a figure legend points at ------------------------------------------------------------------------------------------------------------------------------
  # NOT annotations: an annotation says what a passage IS, these say WHICH MARK ON THE DRAWING the
  # words name -- "les fleches violettes", "le cercle rouge". The hue is therefore the figure's own
  # (ggfacto and FactoMineR draw it), and only the lightness is chosen: 0.660, the lightness the
  # annotation palette already uses, which is what makes one colour legible on a white page and on
  # a dark one without a second value. The courses wrote these as colorize(x, "#d32f2f"), a literal
  # frozen into the prose and wrong in dark mode.
  "fig-rouge"    , "#F4524B", "oklch 0.660 0.200  26.4", "0.660 0.199  26.6", NA       , NA                       , NA                 , "the hue of the mark itself, as ggfacto draws it"                                        , NA,
  "fig-violet"   , "#9E7ED7", "oklch 0.660 0.132 299.3", "0.659 0.132 299.3", NA       , NA                       , NA                 , "the hue of the mark itself, as ggfacto draws it"                                        , NA,
  "fig-orange"   , "#D87322", "oklch 0.660 0.153  53.5", "0.659 0.153  53.4", NA       , NA                       , NA                 , "the hue of the mark itself, as ggfacto draws it"                                        , NA,
  "fig-bleu"     , "#3798E6", "oklch 0.660 0.146 247.0", "0.660 0.146 247.0", NA       , NA                       , NA                 , "the hue of the mark itself, as ggfacto draws it"                                        , NA,
  "fig-vert"     , "#58A859", "oklch 0.660 0.138 144.0", "0.661 0.138 144.1", NA       , NA                       , NA                 , "the hue of the mark itself, as ggfacto draws it"                                        , NA,
  "preciser"     , "#ff8700", NA                    , "0.743 0.182  56.0", NA       , NA                       , NA                 , "the maintainer's Zettlr palette"                                                       , NA,
  "non"          , "#e61301", NA                    , "0.585 0.234  30.0", NA       , NA                       , NA                 , "the maintainer's Zettlr palette"                                                       , NA,

  # --- the slides: what `format: txtheme-revealjs` paints with besides the deck's main colour ----------------------------------------------------------------------------
  # Every other slide surface (cards, contours, chip, zebra, table rules, the clicked row, the title) is DERIVED from the main colour in OKLCH by inst/reveal/reveal.scss:
  # in light mode the accent's hue at a fixed lightness and a fraction of its chroma, in dark mode steps up from the page's ground. These rows are what no formula gives.
  "quote-card"   , "#342D21", "oklch 0.300 0.022 80" , "0.301 0.023  81.0", "#FCF6EC", "oklch 0.975 0.014 80"   , "0.975 0.015  80.7", "planche v3"                                                                            , "a quotation's card is WARM, the one surface off the accent's hue: it is someone else's voice",
  "logo-ground"  , "#F4F2EE", "oklch 0.962 0.006 95" , "0.962 0.006  84.6", NA       , NA                       , NA                 , "planche v3: the pale pill a bitmap logo sits on in dark mode"                           , "a PNG logo is drawn for white paper; on a dark slide it sits on this. The SVG logo (inst/logos/) needs none: its colours follow the mode",
  "ube-claret"   , "#E3636C", "oklch 0.660 0.160 18" , "0.661 0.160  18.3", "#A10E2F", "oklch 0.455 0.175 18"   , "0.455 0.175  18.0", "the UBE charter's claret (the quadri logo), lifted for a dark slide"                     , "the logo's mark, and a deck's default main colour in light mode: on a dark slide the same red at L 0.66 still reads as itself",

  # --- the figures: what a chart is painted with (dev/figures.md) ----------------------------------------------------------------------------------------------------------------
  # A chart is written in the LIGHT literals below and txtheme::tx_save_svg() rewrites each into `var(--tx-fig-<role>, #literal)`, so an SVG inlined in a page or a
  # deck follows the mode (R/figures.R). The ink and the ground are TX_PALETTE's own `ink` and `page`, so they are no rows here.
  "fig-serie"    , "#1B7EC2", "light accent"        , "0.573 0.135 245.2", NA       , NA                       , NA                 , "the page's accent, its light value"                                                     , "a single series takes the medium's main colour at its LIGHT value in both modes (the user's decision, 2026-11-11): on a page the blue of the links and of the exercises",
  "fig-serie-deck", "#A10E2F", "light ube-claret"   , "0.455 0.175  18.0", NA       , NA                       , NA                 , "the deck's default main colour, its light value"                                         , "the same rule on a slide: the claret at its light value, which reads on a dark slide too. A deck that names another colour gets its light value from diapos.lua",
  "fig-grille"    , "#3C4045", "oklch 0.370 0.010 258.0" , "0.370 0.010 254.0", "#E2E1DD", "oklch 0.910 0.006 100.0" , "0.909 0.005  95.3", "planche des figures, 2026-11-11", "the ink, nearly gone: a grid recedes behind the marks",
  "fig-neutre"    , "#53555A", "oklch 0.450 0.008 258.0" , "0.449 0.009 268.4", "#BEBEBB", "oklch 0.800 0.004 100.0" , "0.801 0.004 106.9", "planche des figures, 2026-11-11", NA,
  "fig-q-bleu"    , "#5BB2FC", "oklch 0.740 0.137 247.0" , "0.741 0.137 246.7", "#128BDF", "oklch 0.620 0.158 247.0" , "0.619 0.158 247.2", "the fig-* hue, its lightness staggered", "four hues, not the five fig-* at one lightness: at L 0.66 all five, orange/red reads Delta-E 2.6 for a deuteranope and 9.3 with full colour vision, blue/violet 3.2. Staggered (orange lightest, violet darkest, in BOTH modes, so a bar keeps its rank when the mode flips), the four clear Delta-E 14.8 (light) and 13.0 (dark) on every pair, the dataviz skill's validate_palette.js. Light orange is 2.2:1 on white: a figure of several series always carries a legend",
  "fig-q-orange"  , "#FDB07E", "oklch 0.820 0.112 53.5"  , "0.820 0.111  53.5", "#FD9244", "oklch 0.760 0.157 53.5"  , "0.761 0.157  53.6", "the fig-* hue, its lightness staggered", NA,
  "fig-q-violet"  , "#835AC3", "oklch 0.560 0.160 299.3" , "0.560 0.159 299.2", "#61359C", "oklch 0.440 0.160 299.3" , "0.440 0.160 299.3", "the fig-* hue, its lightness staggered", NA,
  "fig-q-vert"    , "#3C9E40", "oklch 0.620 0.160 144.0" , "0.620 0.161 144.0", "#137F1F", "oklch 0.520 0.160 144.0" , "0.520 0.160 144.0", "the fig-* hue, its lightness staggered", NA,
  "fig-div-p4"    , "#C6BEFD", "oklch 0.830 0.088 290.0" , "0.830 0.088 290.1", "#3449B3", "oklch 0.455 0.170 270.0" , "0.455 0.169 269.8", "tabxplor's p4 hue", "the diverging scale takes tabxplor's HUES, rung for rung, and its own lightness: tabxplor's text ramps are flat in lightness on a dark page (0.65 / 0.69 / 0.73 / 0.69), unreadable as an order for a colour-blind eye. Light mode goes darker toward the extremes, dark mode brighter (on a dark ground the strong end is what stands out); adjacent steps clear Delta-E 9.8 in both modes",
  "fig-div-p3"    , "#76A3EE", "oklch 0.715 0.120 260.0" , "0.714 0.121 260.2", "#3378CA", "oklch 0.570 0.145 255.0" , "0.570 0.144 254.7", "tabxplor's p3 hue", NA,
  "fig-div-p2"    , "#328BB0", "oklch 0.600 0.100 230.0" , "0.600 0.100 229.6", "#4BA4D4", "oklch 0.685 0.110 235.0" , "0.684 0.110 235.2", "tabxplor's p2 hue", NA,
  "fig-div-p1"    , "#21696D", "oklch 0.480 0.070 200.0" , "0.479 0.069 200.4", "#7DCDD7", "oklch 0.800 0.080 206.0" , "0.800 0.080 205.9", "tabxplor's p1 hue", NA,
  "fig-div-m4"    , "#FDB1A9", "oklch 0.830 0.091 25.0"  , "0.830 0.090  25.8", "#A01912", "oklch 0.455 0.170 29.0"  , "0.455 0.170  29.0", "tabxplor's m4 hue", NA,
  "fig-div-m3"    , "#E28868", "oklch 0.715 0.120 40.0"  , "0.715 0.120  40.2", "#BB5428", "oklch 0.570 0.145 42.0"  , "0.569 0.145  41.8", "tabxplor's m3 hue", NA,
  "fig-div-m2"    , "#AC713E", "oklch 0.600 0.100 60.0"  , "0.600 0.100  59.9", "#CB894F", "oklch 0.685 0.110 60.0"  , "0.685 0.110  60.7", "tabxplor's m2 hue", NA,
  "fig-div-m1"    , "#72592C", "oklch 0.480 0.070 80.0"  , "0.479 0.070  80.5", "#D9B982", "oklch 0.800 0.080 80.0"  , "0.801 0.080  80.7", "tabxplor's m1 hue", NA,
  "fig-div-0"     , "#35383C", "oklch 0.340 0.008 258.0" , "0.339 0.008 255.6", "#E7E6E3", "oklch 0.925 0.004 100.0" , "0.925 0.004  91.6", "planche des figures, 2026-11-11", "the centre of a diverging scale is a grey close to the ground, never a hue",
  "fig-seq-1"     , "#44597A", "oklch 0.460 0.060 260.0" , "0.461 0.060 259.2", "#B7CDE8", "oklch 0.840 0.045 255.0" , "0.841 0.045 253.6", "tabxplor's p3 hue", "one hue, tabxplor's p3, the lightness monotone in both modes; the pale end is pale on purpose (1.6:1 on white), as in every sequential scale",
  "fig-seq-2"     , "#5373A8", "oklch 0.555 0.090 260.0" , "0.554 0.091 260.1", "#86AADA", "oklch 0.730 0.080 255.0" , "0.729 0.081 255.8", "tabxplor's p3 hue", NA,
  "fig-seq-3"     , "#658FD5", "oklch 0.650 0.115 260.0" , "0.650 0.115 260.2", "#5488CA", "oklch 0.620 0.115 255.0" , "0.620 0.115 255.1", "tabxplor's p3 hue", NA,
  "fig-seq-4"     , "#7FADF8", "oklch 0.745 0.120 260.0" , "0.745 0.120 259.9", "#2466B4", "oklch 0.510 0.140 255.0" , "0.511 0.140 255.1", "tabxplor's p3 hue", NA,
  "fig-seq-5"     , "#AECCFD", "oklch 0.840 0.077 260.0" , "0.840 0.076 260.1", "#04468A", "oklch 0.400 0.128 255.0" , "0.399 0.128 255.0", "tabxplor's p3 hue", NA
))


# === SECTION: where each colour is painted ========================================================
# slot          the key, unique
# colour        a foreign key into TX_PALETTE -- the colour this slot is painted with
# colour_light  a DIFFERENT foreign key for the light page, where the slot is not the same decision
#               in both modes. NA everywhere but `bold`, and that one row is the whole reason the
#               column exists: on white, bold is loud enough as bold, so it stays the emphasis
#               black; on a dark page bold reads weakly, so it takes the gold. A colour that merely
#               has two VALUES needs nothing here -- that is TX_PALETTE's `light` column.
# emit      which generator stage owns the row: chrome / heading / prose / annotation. Replaces a switch().
# ground    the colour this one is READ ON, for the contrast report build_theme() prints. NA where the slot is itself a ground, a border or a rule.
# bs_var    a bootstrap 5.3 colour-mode custom property -- how pkgdown gets the chrome. Checked at load against the 52 bootstrap emits.
# bs_rgb    its `-rgb` twin, filled only where bootstrap derives from the LITERAL channels. See the warning below.
# sass_var  the bootstrap SASS variable the same slot is set through in a Quarto theme. Not derivable from bs_var: `--bs-emphasis-color` is
#           `$body-emphasis-color`, `--bs-heading-color` is `$headings-color`. NA where bootstrap derives the value itself from another variable.
# css_var   a custom property of ours, written into :root
# selector  a CSS selector, scoped by the emitter
# prop      the CSS property a `selector` row sets
# alpha     the colour at this opacity instead of opaque; rendered rgba(r,g,b,a)
# style     the extra declarations no palette can express, appended to the rule
# why       filled only where the row is not self-evident
#
# WARNING: `bs_rgb` is not decoration and no consumer can supply it. Bootstrap derives --bs-secondary-color / --bs-tertiary-color as rgba() of the
#   LITERAL body-colour channels, and pkgdown.scss reads var(--bs-body-color-rgb) in eleven places -- setting the hex alone leaves the sidebar, the
#   footer and the mermaid chrome on bootstrap's stock cool grey, visibly but subtly wrong. Links are worse: `a { color: rgba(var(--bs-link-color-rgb),
#   var(--bs-link-opacity,1)) }` reads ONLY the twin, so the hex alone does nothing at all.
# WARNING: exactly ONE of bs_var / css_var / selector is filled per row -- R/zzz-checks.R refuses anything else.
TX_SLOTS <- tx_grid(tx_tribble(
  ~slot             , ~colour        , ~colour_light, ~emit       , ~ground, ~bs_var                , ~bs_rgb                    , ~sass_var             , ~css_var         , ~selector         , ~prop              , ~alpha, ~style                                , ~why,

  # --- the chrome ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  "page-bg"         , "page"         , NA           , "chrome"    , NA     , "--bs-body-bg"         , "--bs-body-bg-rgb"         , "$body-bg"            , NA               , NA                , NA                 , NA    , NA                                    , NA,
  "ink"             , "ink"          , NA           , "chrome"    , "page" , "--bs-body-color"      , "--bs-body-color-rgb"      , "$body-color"         , NA               , NA                , NA                 , NA    , NA                                    , NA,
  "ink-secondary"   , "ink"          , NA           , "chrome"    , "page" , "--bs-secondary-color" , NA                         , NA                    , NA               , NA                , NA                 , 0.75  , NA                                    , "bootstrap would compute this from its own stock grey; stated so the sidebar and footer follow the ink. Quarto needs no row of its own: it derives it from $body-color",
  "ink-tertiary"    , "ink"          , NA           , "chrome"    , "page" , "--bs-tertiary-color"  , NA                         , NA                    , NA               , NA                , NA                 , 0.5   , NA                                    , NA,
  "emphasis"        , "emphasis"     , NA           , "chrome"    , "page" , "--bs-emphasis-color"  , "--bs-emphasis-color-rgb"  , "$body-emphasis-color", NA               , NA                , NA                 , NA    , NA                                    , NA,
  "heading-fallback", "heading-1"    , NA           , "chrome"    , "page" , "--bs-heading-color"   , NA                         , "$headings-color"     , NA               , NA                , NA                 , NA    , NA                                    , "bslib has ONE headings variable, so the ladder below cannot be one: this is only what its six rules do not reach",
  "panel-bg"        , "panel"        , NA           , "chrome"    , NA     , "--bs-tertiary-bg"     , NA                         , "$body-tertiary-bg"   , NA               , NA                , NA                 , NA    , NA                                    , NA,
  "border"          , "border"       , NA           , "chrome"    , NA     , "--bs-border-color"    , NA                         , "$border-color"       , NA               , NA                , NA                 , NA    , NA                                    , NA,
  "link"            , "accent"       , NA           , "chrome"    , "page" , "--bs-link-color"      , "--bs-link-color-rgb"      , "$link-color"         , NA               , NA                , NA                 , NA    , NA                                    , NA,
  "link-hover"      , "accent-hover" , NA           , "chrome"    , "page" , "--bs-link-hover-color", "--bs-link-hover-color-rgb", "$link-hover-color"   , NA               , NA                , NA                 , NA    , NA                                    , NA,
  "inline-code-ink" , "inline-code"  , NA           , "chrome"    , "page" , "--bs-code-color"      , NA                         , "$code-color"         , NA               , NA                , NA                 , NA    , NA                                    , NA,
  "highlight"       , "gold"         , "accent"     , "chrome"    , "page" , NA                     , NA                         , NA                    , "--highlight"    , NA                , NA                 , NA    , NA                                    , "the accent of the EXERCISE chrome -- webexercises' box borders and check button, and the courses' `.exercise` title rule. It is DECLARED IN webex.css, so a themed page without webexercises lost it silently. It changes side like `bold` does, and for the same reason: the blue that carries a page's links is the right accent on white and dies on a dark ground, where the gold is what the eye already reads as emphasis",

  # --- the heading ladder -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  "h1"              , "heading-1"    , NA           , "heading"   , "page" , NA                     , NA                         , NA                    , NA               , "h1"              , "color"            , NA    , NA                                    , NA,
  "h2"              , "heading-2"    , NA           , "heading"   , "page" , NA                     , NA                         , NA                    , NA               , "h2"              , "color"            , NA    , NA                                    , NA,
  "h3"              , "heading-3"    , NA           , "heading"   , "page" , NA                     , NA                         , NA                    , NA               , "h3"              , "color"            , NA    , NA                                    , NA,
  "h4"              , "heading-4"    , NA           , "heading"   , "page" , NA                     , NA                         , NA                    , NA               , "h4"              , "color"            , NA    , NA                                    , NA,
  "h5"              , "heading-5"    , NA           , "heading"   , "page" , NA                     , NA                         , NA                    , NA               , "h5"              , "color"            , NA    , NA                                    , NA,
  "h6"              , "heading-6"    , NA           , "heading"   , "page" , NA                     , NA                         , NA                    , NA               , "h6"              , "color"            , NA    , NA                                    , NA,

  # --- prose: what the editor theme colours in markdown, and bootstrap has no variable for --------------------------------------------------------------------------------------------------------------------------------------------
  "bold"            , "gold"         , "emphasis"   , "prose"     , "page" , NA                     , NA                         , NA                    , NA               , "strong, b"       , "color"            , NA    , NA                                    , NA,
  "quote-rule"      , "gold"         , NA           , "prose"     , NA     , NA                     , NA                         , NA                    , NA               , "blockquote"      , "border-left-color", NA    , NA                                    , NA,
  "quote-text"      , "quote"        , NA           , "prose"     , "page" , NA                     , NA                         , NA                    , NA               , "blockquote"      , "color"            , NA    , "font-style: italic"                  , NA,
  "inline-code-pill", "inline-code"  , NA           , "prose"     , NA     , NA                     , NA                         , "$code-bg"            , NA               , ":not(pre) > code", "background-color" , 0.2   , "padding: 3px 5px; border-radius: 5px", "the same orange as the ink on it, at a fifth: a fill on a dark page reads as a TINT OF THE PAGE, not as a colour of its own. The SASS half is not a duplicate: Quarto paints `p code:not(.sourceCode)` at (0,1,2), which outranks the rule beside it",
  "code-ground"     , "code-page"    , NA           , "prose"     , NA     , NA                     , NA                         , "$code-block-bg"      , NA               , "pre"             , "background-color" , NA    , NA                                    , "the SASS half is what reaches a HIGHLIGHTED block: Quarto makes `pre.sourceCode` transparent and paints `div.sourceCode` instead, so the rule beside it only ever reached an OUTPUT block",

  # --- the annotation classes: the custom properties inst/prose/annotations.scss reads -------------------------------------------------------------------------------------------------------------------------------------------------
  "an-enjeu"        , "enjeu"        , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--enjeu"        , NA                , NA                 , NA    , NA                                    , NA,
  "an-resultat"     , "gold"         , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--resultat"     , NA                , NA                 , NA    , NA                                    , "the prose gold again: a result IS the emphasis, so it is one colour painted twice, not two colours that happen to agree",
  "an-reflexivite"  , "reflexivite"  , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--reflexivite"  , NA                , NA                 , NA    , NA                                    , NA,
  "an-problematique", "problematique", NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--problematique", NA                , NA                 , NA    , NA                                    , NA,
  "an-structure"    , "structure"    , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--structure"    , NA                , NA                 , NA    , NA                                    , NA,
  "an-reference"    , "reference"    , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--reference"    , NA                , NA                 , NA    , NA                                    , NA,
  "an-concept"      , "concept"      , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--concept"      , NA                , NA                 , NA    , NA                                    , NA,
  "an-terrain"      , "terrain"      , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--terrain"      , NA                , NA                 , NA    , NA                                    , NA,
  "an-pertinent"    , "pertinent"    , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--pertinent"    , NA                , NA                 , NA    , NA                                    , NA,
  "an-preciser"     , "preciser"     , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--preciser"     , NA                , NA                 , NA    , NA                                    , NA,
  "an-non"          , "non"          , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--non"          , NA                , NA                 , NA    , NA                                    , NA,
  "an-comment-bg"   , "note"         , NA           , "annotation", NA     , NA                     , NA                         , NA                    , "--comment-bg"   , NA                , NA                 , NA    , NA                                    , NA,
  "an-comment-text" , "note-ink"     , NA           , "annotation", "note" , NA                     , NA                         , NA                    , "--comment-text" , NA                , NA                 , NA    , NA                                    , NA,

  # --- the figure-legend hues: same channel as the annotations, a different vocabulary --------------------------------------------------------------------------------------
  "an-fig-rouge"    , "fig-rouge"    , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--fig-rouge"    , NA                , NA                 , NA    , NA                                    , NA,
  "an-fig-violet"   , "fig-violet"   , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--fig-violet"   , NA                , NA                 , NA    , NA                                    , NA,
  "an-fig-orange"   , "fig-orange"   , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--fig-orange"   , NA                , NA                 , NA    , NA                                    , NA,
  "an-fig-bleu"     , "fig-bleu"     , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--fig-bleu"     , NA                , NA                 , NA    , NA                                    , NA,
  "an-fig-vert"     , "fig-vert"     , NA           , "annotation", "page" , NA                     , NA                         , NA                    , "--fig-vert"     , NA                , NA                 , NA    , NA                                    , NA,

  # --- the slides: what inst/reveal/reveal.scss paints the presentation vocabulary with (cards, chips, tables) ------------------------------------------------
  "slide-muted"     , "ink"          , NA           , "slide"     , "page" , NA                     , NA                         , NA                    , "--tx-slide-muted", NA                , NA                 , 0.72  , NA                                    , "the quiet lines: a part line, a source, a field, the band under a title",
  "slide-quote-card", "quote-card"   , NA           , "slide"     , NA     , NA                     , NA                         , NA                    , "--tx-slide-quote-card", NA                , NA                 , NA    , NA                                    , NA,
  "slide-logo-ground", "logo-ground"  , NA           , "slide"     , NA     , NA                     , NA                         , NA                    , "--tx-slide-logo-ground", NA                , NA                 , NA    , NA                                    , NA,
  "slide-accent"    , "ube-claret"   , NA           , "slide"     , "page" , NA                     , NA                         , NA                    , "--tx-slide-accent", NA                , NA                 , NA    , NA                                    , "a deck's main colour, which every slide surface derives from (reveal.scss); a deck sets its own with `presentation.couleur`",
  "slide-logo-mark" , "ube-claret"   , NA           , "slide"     , "page" , NA                     , NA                         , NA                    , "--tx-logo-marque", NA                , NA                 , NA    , NA                                    , "the claret of the inline SVG logo; its grey follows the ink",
  "slide-fig-serie" , "fig-serie-deck", NA           , "slide"     , "page" , NA                     , NA                         , NA                    , "--tx-fig-serie" , NA                , NA                 , NA    , NA                                    , "a deck's single series: its main colour at the LIGHT value, in both modes. Declared after the figure roles, so it wins in the deck; a deck naming its colour overrides it from diapos.lua",
  "slide-avance"  , "fig-vert"   , NA           , "slide"     , "page" , NA                     , NA                         , NA                    , "--tx-slide-avance", NA                , NA                 , NA    , NA                                    , "the speaker view: ahead of the plan by more than its margin (txtheme-presenter.html)",
  "slide-heure"   , "fig-bleu"   , NA           , "slide"     , "page" , NA                     , NA                         , NA                    , "--tx-slide-heure", NA                , NA                 , NA    , NA                                    , "the speaker view: within the margin of the plan, ahead or behind",
  "slide-retard"  , "fig-rouge"  , NA           , "slide"     , "page" , NA                     , NA                         , NA                    , "--tx-slide-retard", NA                , NA                 , NA    , NA                                    , "the speaker view: behind the plan by more than its margin",

  # --- the figures: the roles a chart is painted with, one custom property each (R/figures.R rewrites a chart's literals into them) ---------------------------------------
  # Every row's LIGHT hex is the literal R draws with, so no two rows may share one (R/zzz-checks.R). The `figure` stage reaches the page pair, the deck and pkgdown.
  "figure-encre"     , "ink"          , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-encre"      , NA                , NA                 , NA    , NA                                    , "text, axes, the points of an interval plot",
  "figure-grille"    , "fig-grille"   , NA           , "figure"    , NA     , NA                     , NA                         , NA                    , "--tx-fig-grille"     , NA                , NA                 , NA    , NA                                    , NA,
  "figure-fond"      , "page"         , NA           , "figure"    , NA     , NA                     , NA                         , NA                    , "--tx-fig-fond"       , NA                , NA                 , NA    , NA                                    , "the ground itself: the gap between two stacked segments, a halo",
  "figure-neutre"    , "fig-neutre"   , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-neutre"     , NA                , NA                 , NA    , NA                                    , "the others, a total, a reference",
  "figure-serie"     , "fig-serie"    , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-serie"      , NA                , NA                 , NA    , NA                                    , "a single series; a deck redeclares it (slot slide-fig-serie, and diapos.lua for a named colour)",
  "figure-bleu"      , "fig-q-bleu"   , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-bleu"       , NA                , NA                 , NA    , NA                                    , "the four qualitative hues, in this order",
  "figure-orange"    , "fig-q-orange" , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-orange"     , NA                , NA                 , NA    , NA                                    , NA,
  "figure-violet"    , "fig-q-violet" , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-violet"     , NA                , NA                 , NA    , NA                                    , NA,
  "figure-vert"      , "fig-q-vert"   , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-vert"       , NA                , NA                 , NA    , NA                                    , NA,
  "figure-div-m4"    , "fig-div-m4"   , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-div-m4"     , NA                , NA                 , NA    , NA                                    , "the diverging scale: m below, p above, as tabxplor's classes",
  "figure-div-m3"    , "fig-div-m3"   , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-div-m3"     , NA                , NA                 , NA    , NA                                    , NA,
  "figure-div-m2"    , "fig-div-m2"   , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-div-m2"     , NA                , NA                 , NA    , NA                                    , NA,
  "figure-div-m1"    , "fig-div-m1"   , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-div-m1"     , NA                , NA                 , NA    , NA                                    , NA,
  "figure-div-0"     , "fig-div-0"    , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-div-0"      , NA                , NA                 , NA    , NA                                    , NA,
  "figure-div-p1"    , "fig-div-p1"   , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-div-p1"     , NA                , NA                 , NA    , NA                                    , NA,
  "figure-div-p2"    , "fig-div-p2"   , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-div-p2"     , NA                , NA                 , NA    , NA                                    , NA,
  "figure-div-p3"    , "fig-div-p3"   , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-div-p3"     , NA                , NA                 , NA    , NA                                    , NA,
  "figure-div-p4"    , "fig-div-p4"   , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-div-p4"     , NA                , NA                 , NA    , NA                                    , NA,
  "figure-seq-1"     , "fig-seq-1"    , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-seq-1"      , NA                , NA                 , NA    , NA                                    , NA,
  "figure-seq-2"     , "fig-seq-2"    , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-seq-2"      , NA                , NA                 , NA    , NA                                    , NA,
  "figure-seq-3"     , "fig-seq-3"    , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-seq-3"      , NA                , NA                 , NA    , NA                                    , NA,
  "figure-seq-4"     , "fig-seq-4"    , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-seq-4"      , NA                , NA                 , NA    , NA                                    , NA,
  "figure-seq-5"     , "fig-seq-5"    , NA           , "figure"    , "page" , NA                     , NA                         , NA                    , "--tx-fig-seq-5"      , NA                , NA                 , NA    , NA                                    , NA
))


# === SECTION: the deck presets ====================================================================
# A deck's main colour, by name (`presentation: couleur: or`): diapos.lua reads them from the
# generated _extensions/txtheme/presets.lua. Each cell is a colour of TX_PALETTE, taken in the mode
# it serves; `titre_sombre`, when given, replaces the dark slide title reveal.scss derives from the
# accent.
# preset        the name a deck writes
# clair/sombre  the main colour on a light / a dark slide
TX_PRESETS <- tx_grid(tx_tribble(
  ~preset, ~clair      , ~sombre     , ~titre_sombre, ~why,
  "ube"  , "ube-claret", "ube-claret", NA           , "the default, what the slot slide-accent already gives: the UBE claret, lifted on a dark slide, whose titles take a pale rose of the same hue",
  "or"   , "accent"    , "gold"      , "heading-1"  , "txtheme's pages: the blue accent on white, the gold on a dark slide under pale-yellow titles"
))

# === SECTION: the brand roles =====================================================================
# One row per key in a Quarto `_brand.yml` -- a fourth vocabulary, and so a fourth grid: `primary`
# belongs to the brand spec exactly as `--bs-link-color` belongs to bootstrap. Everything a brand
# file says beyond this is the palette itself, which is TX_PALETTE written out.
# key     the brand.yml colour role
# colour  a foreign key into TX_PALETTE
# why     filled where the pairing is a choice rather than a synonym
TX_BRAND <- tx_grid(tx_tribble(
  ~key,         ~colour,         ~why,
  "background", "page",          NA,
  "foreground", "ink",           NA,
  "primary",    "accent",        "the blue is the page's one accent, and webexercises reads --highlight from it",
  "secondary",  "quote",         NA,
  "success",    "pertinent",     "the semantic four come from the annotation palette, which is where this vocabulary already exists",
  "info",       "problematique", NA,
  "warning",    "preciser",      NA,
  "danger",     "non",           NA
))


# === SECTION: the annotation class names ==========================================================
# One row per annotation class a pandoc span names, `[passage]{.court}` -- a fifth vocabulary, the
# one the prose WRITES, and so the one every reader of a span (txtheme's own CSS, mdbooks' Word and
# slides, formations_stat's hook, pandoc-span-highlight in the editor) must accept in all its
# spellings. A class unknown to a reader breaks nothing: it renders with no colour, in silence, which
# is why this table is emitted (annotations.json) and every repo's tests read it back.
# long        the historical name: the custom property (`--problematique`), the Word style, the
#             editor's TextMate scope. Accepted for ever.
# court       the name new text writes. Short because the editor hides the markup but still wraps
#             lines counting it. Equal to `long` where the long name is already short.
# alias       other names read as this class, space-separated; NA for none
# rend_comme  for a `stat-*` class: the class whose look it borrows; NA for a class of its own
TX_ANNOTATIONS <- tx_grid(tx_tribble(
  ~long           , ~court      , ~alias        , ~rend_comme,
  "problematique" , "prob"      , NA            , NA         ,
  "resultat"      , "res"       , NA            , NA         ,
  "structure"     , "struct"    , NA            , NA         ,
  "reference"     , "ref"       , NA            , NA         ,
  "concept"       , "concept"   , NA            , NA         ,
  "terrain"       , "terr"      , NA            , NA         ,
  "reflexivite"   , "refl"      , NA            , NA         ,
  "enjeu"         , "enjeu"     , NA            , NA         ,
  "pertinent"     , "pert"      , "bien good"   , NA         ,
  "preciser"      , "prec"      , NA            , NA         ,
  "non"           , "non"       , "erreur error", NA         ,
  "comment"       , "com"       , NA            , NA         ,
  "stat-pertinent", "stat-pert" , NA            , "pertinent",
  "stat-preciser" , "stat-prec" , NA            , "preciser" ,
  "stat-non"      , "stat-non"  , NA            , "non"
))

# === SECTION: the syntax tokens ===================================================================
# One row per skylighting token, all 31 exactly once -- the vocabulary pkgdown's `.scss` styles and
# pandoc's `.theme` files share, one as two-letter classes, the other as names. That shared
# vocabulary is why ONE grid generates both, mechanically and without judgement.
#
# token     pandoc's name, the key in a `.theme` file's `text-styles`
# class     pkgdown's two-letter class. NA for Normal, which is `pre code` itself.
# colour    a foreign key into TX_PALETTE
# style     the extra declaration, in CSS. The `.theme` and editor writers read bold / italic / underline back out of it.
# tm_scope  the TextMate scope for the editor block. NA where the editor has no token scope for it.
# ace       the RStudio (Ace) selector list the same token paints in the `.rstheme`. NA where RStudio's R mode
#           emits nothing that means it. The classes are those of RStudio's r_highlight_rules.js: a token type
#           `a.b.c` becomes the classes `.ace_a.ace_b.ace_c`, so a selector here is a SUBSET of those classes and
#           its specificity is what decides between two rows that match the same span.
# why       filled only where the mapping is a judgement rather than a translation
TX_TOKENS <- tx_grid(tx_tribble(
  ~token,           ~class, ~colour,       ~style,                       ~tm_scope,                     ~ace,                                                                                              ~why,
  "Normal",         NA,     "ink",         NA,                           NA,                            ".ace_identifier, .ace_support.ace_class",                                                         "an editor's own foreground is a workbench colour, not a token scope, so this row reaches the .scss and the .theme but not the editor block. In RStudio an R name is an `identifier` -- never a `variable`, which is why a converted .tmTheme leaves names uncoloured -- and the package in `pkg::` is `support.class`: the page leaves both bare, so they take the ink here too",
  "Alert",          "al",   "keyword",     "font-weight: bold",          "invalid.illegal",             ".ace_comment.ace_keyword.ace_operator",                                                           "skylighting's Alert is a TODO / FIXME inside a comment; RStudio tags the same word `comment.keyword.operator`",
  "Annotation",     "an",   "comment",     NA,                           "comment",                     NA,                                                                                                NA,
  "Attribute",      "at",   "inline-code", "font-style: italic",         "variable.parameter",          NA,                                                                                                "an R ARGUMENT NAME, and the one token the two highlighters disagree on. Pandoc tags `pct =` as Attribute, so Quarto colours it for free; downlit leaves it as BARE TEXT -- only the `=` beside it is tagged -- and no CSS selector reaches a bare text node. That gap is what inst/pkgdown/BS5/assets/txtheme-at.js closes, so one colour serves both toolchains. RStudio has NO token for it at all (`pct` is an `identifier` like any name), so `ace` stays NA: an argument name is orange on a page and plain ink in RStudio, and no theme can change that",
  "BaseN",          "bn",   "constant",    NA,                           "constant.numeric",            NA,                                                                                                NA,
  "BuiltIn",        "bu",   "accent",      NA,                           "support.function",            NA,                                                                                                NA,
  "Char",           "ch",   "string",      NA,                           "string.quoted.single",        NA,                                                                                                NA,
  "Comment",        "co",   "comment",     "font-style: italic",         "comment",                     ".ace_comment",                                                                                    NA,
  "CommentVar",     "cv",   "comment",     NA,                           "comment",                     NA,                                                                                                NA,
  "Constant",       "cn",   "constant",    NA,                           "constant.language",           ".ace_constant.ace_language",                                                                      NA,
  "ControlFlow",    "cf",   "keyword",     NA,                           "keyword.control",             NA,                                                                                                NA,
  "DataType",       "dt",   "datatype",    "font-style: italic",         "entity.name.type",            NA,                                                                                                NA,
  "DecVal",         "dv",   "constant",    NA,                           "constant.numeric",            ".ace_constant.ace_numeric",                                                                       NA,
  "Documentation",  "do",   "comment",     NA,                           "comment.block.documentation", NA,                                                                                                NA,
  "Error",          "er",   "keyword",     "text-decoration: underline", "invalid",                     ".ace_invalid",                                                                                    NA,
  "Extension",      "ex",   "accent",      NA,                           "support.function",            NA,                                                                                                NA,
  "Float",          "fl",   "constant",    NA,                           "constant.numeric",            NA,                                                                                                NA,
  "Function",       "fu",   "accent",      NA,                           "entity.name.function",        ".ace_support.ace_function",                                                                       "a call is `identifier.support.function` only under RStudio's `highlight_r_function_calls` preference -- the students' prefs script turns it on; without it, a call is a plain identifier and takes the ink",
  "Import",         "im",   "keyword",     NA,                           "keyword.control.import",      NA,                                                                                                NA,
  "Information",    "in",   "inline-code", NA,                           "constant.other.placeholder",  NA,                                                                                                NA,
  "Keyword",        "kw",   "keyword",     NA,                           "keyword",                     ".ace_keyword",                                                                                    "RStudio also tags `library(`, `source(`, `stop(`, `return(` and a few others as keywords, where pandoc calls them functions: those words are pink in RStudio and blue on a page, and a selector cannot tell `library` from `function`. It also paints the console prompt and the echoed command, which is RStudio's convention",
  "Operator",       "op",   "punctuation", NA,                           "punctuation",                 ".ace_punctuation, .ace_punctuation.ace_keyword.ace_operator, .ace_paren.ace_keyword.ace_operator", "downlit tags `(`, `,`, `$` AND `<-` all as `.op` -- 317 of them on one vignette page, the commonest class by far. In the editor the brackets are punctuation grey and only `<-` is pink; pink for all of them makes every bracket shout, so `.op` takes the grey and pink is left to keywords. The one place the port is DELIBERATELY not the editor. In RStudio the same grey goes to commas (`punctuation.keyword.operator` under function-call highlighting, which out-specifies the operator pink by one class) and to brackets when rainbow parentheses are off",
  "Other",          "ot",   "keyword",     NA,                           "support.other",               NA,                                                                                                "in R, skylighting tags `<-` and the `=` of `c(a = 1)` as Other -- an OPERATOR. It took the Function blue, which gave the assignment arrow the colour of a call; the keyword pink is what the editor gives it, and what RStudio gives every operator",
  "Preprocessor",   "pp",   "keyword",     NA,                           "meta.preprocessor",           NA,                                                                                                NA,
  "RegionMarker",   "re",   "comment",     NA,                           "comment",                     NA,                                                                                                NA,
  "SpecialChar",    "sc",   "keyword",     NA,                           "constant.character.escape",   ".ace_keyword.ace_operator",                                                                       "in R, skylighting tags `|>`, `::`, `$`, `==`, `+`, `~` and `%in%` as SpecialChar -- the operators. It took the constant lavender, the colour of `TRUE` and of a number, which told a reader that a pipe is a value; the keyword pink is the editor's `keyword.operator` and RStudio's one operator token (`keyword.operator`, `.infix` for `%...%`). The same token also marks an escape inside a string (`\\n`), which turns pink with it",
  "SpecialString",  "ss",   "string",      NA,                           "string.regexp",               NA,                                                                                                NA,
  "String",         "st",   "string",      NA,                           "string",                      ".ace_string",                                                                                     NA,
  "Variable",       "va",   "ink",         NA,                           "variable",                    NA,                                                                                                NA,
  "VerbatimString", "vs",   "string",      NA,                           "string.quoted.other",         NA,                                                                                                NA,
  "Warning",        "wa",   "keyword",     NA,                           "invalid.deprecated",          NA,                                                                                                NA
))


# === SECTION: RStudio's own surfaces ==============================================================
# One row per declaration of the RStudio theme that is NOT a syntax token -- the editor's ground and
# ink, its markers, the rainbow parentheses, the completion popup and the terminal. A fifth
# vocabulary (Ace's classes and RStudio's), so a fifth grid; the tokens themselves are TX_TOKENS'
# `ace` column, which is what makes a word the same colour on a page and in RStudio by construction.
# slot      the key, unique
# selector  a CSS selector, written as it stands. Several rows may share one: they fold into one rule.
# prop      the CSS property the row sets
# colour    a foreign key into TX_PALETTE
# alpha     the colour at this opacity instead of opaque; rendered rgba(r,g,b,a)
# value     where the colour sits inside a longer value: `{c}` is replaced by it. NA means the value IS the colour.
# style     the extra declarations no palette can express, appended to the rule
# why       filled only where the row is not self-evident
#
# WARNING: only classes RStudio promises to keep. Posit guarantees `ace_*` and `rstheme_*`, and the
#   terminal's `terminal` / `xterm*`; a theme that leaned on `.rstudio-themes-flat` broke with
#   2022.02. R/zzz-checks.R refuses any other class, bar the four every bundled theme still uses
#   (see RSTUDIO_CLASSES).
TX_ACE <- tx_grid(tx_tribble(
  ~slot                      , ~selector                                                                                                                                                                                       , ~prop             , ~colour      , ~alpha, ~value                                                           , ~style                                       , ~why,
  "editor-ground"            , ".ace_editor, .ace_editor_theme"                                                                                                                                                                , "background-color", "code-page"  , NA    , NA                                                               , NA                                           , "the page's own code ground, so a script in RStudio sits on what a code block sits on. WARNING: it must match with NO ancestor -- RStudio reads the ground and the ink of its whole interface off a bare `div.ace_editor` it plants under <body>, and a scoped rule leaves the panes on the default grey",
  "editor-ink"               , ".ace_editor, .ace_editor_theme"                                                                                                                                                                , "color"           , "ink"        , NA    , NA                                                               , NA                                           , NA,
  "gutter-ground"            , ".ace_gutter"                                                                                                                                                                                   , "background-color", "code-page"  , NA    , NA                                                               , NA                                           , NA,
  "gutter-ink"               , ".ace_gutter"                                                                                                                                                                                   , "color"           , "comment"    , NA    , NA                                                               , NA                                           , "the page's line-number colour (the `.theme`'s line-number-color)",
  "print-margin"             , ".ace_print-margin"                                                                                                                                                                             , "background"      , "border"     , NA    , NA                                                               , "width: 1px;"                                , NA,
  "cursor"                   , ".ace_cursor"                                                                                                                                                                                   , "color"           , "datatype"   , NA    , NA                                                               , NA                                           , "starless-monokai's editorCursor.foreground",
  "selection"                , ".ace_marker-layer .ace_selection"                                                                                                                                                              , "background"      , "accent"     , 0.3   , NA                                                               , NA                                           , "a starless theme sets no selection, so VS Code's muted blue shows through; the accent at 0.3 is that blue in our palette",
  "selection-start"          , ".ace_selection.ace_start"                                                                                                                                                                      , "box-shadow"      , "code-page"  , NA    , "0 0 3px 0px {c}"                                                , "border-radius: 2px;"                        , NA,
  "active-line"              , ".ace_marker-layer .ace_active-line"                                                                                                                                                            , "background"      , "datatype"   , 0.12  , NA                                                               , NA                                           , "starless-monokai's editor.lineHighlightBackground, #78dce81f",
  "selected-word"            , ".ace_marker-layer .ace_selected-word"                                                                                                                                                          , "border"          , "punctuation", NA    , "1px solid {c}"                                                  , NA                                           , NA,
  "bracket-match"            , ".ace_bracket"                                                                                                                                                                                  , "background-color", "punctuation", 0.45  , NA                                                               , "margin: 0 !important; border: 0 !important;", "a fill rather than a frame, as every bundled RStudio theme does: a frame shifts the bracket by a pixel",
  "step"                     , ".ace_marker-layer .ace_step"                                                                                                                                                                   , "background"      , "gold"       , 0.3   , NA                                                               , NA                                           , NA,
  "invisible"                , ".ace_invisible"                                                                                                                                                                                , "color"           , "border"     , NA    , NA                                                               , NA                                           , NA,
  "indent-guide"             , ".ace_indent-guide"                                                                                                                                                                             , "background"      , "border"     , NA    , "linear-gradient(to left, {c} 1px, transparent 1px, transparent)", NA                                           , "a one-pixel rule drawn by a gradient, the form RStudio's own rainbow guides take, instead of the base64 image the bundled themes carry",
  "fold-ground"              , ".ace_fold"                                                                                                                                                                                     , "background-color", "accent"     , NA    , NA                                                               , NA                                           , NA,
  "fold-border"              , ".ace_fold"                                                                                                                                                                                     , "border-color"    , "ink"        , NA    , NA                                                               , NA                                           , NA,
  "find-line"                , ".ace_marker-layer .ace_find_line"                                                                                                                                                              , "background-color", "panel"      , NA    , NA                                                               , "position: absolute; z-index: -1;"           , NA,
  "foreign-line"             , ".ace_marker-layer .ace_foreign_line"                                                                                                                                                           , "background-color", "panel"      , NA    , NA                                                               , "position: absolute; z-index: -1;"           , NA,
  "debug-line"               , ".ace_marker-layer .ace_active_debug_line"                                                                                                                                                      , "background-color", "gold"       , 0.25  , NA                                                               , "position: absolute; z-index: -1;"           , NA,
  "console-error"            , ".ace_console_error"                                                                                                                                                                            , "background-color", "keyword"    , 0.12  , NA                                                               , NA                                           , "the block behind an error in the console. The TEXT of an error, a warning or a message is RStudio's own (VirtualConsole.css, obfuscated classes): no theme reaches it",
  "no-colour"                , ".nocolor.ace_editor .ace_line span"                                                                                                                                                            , "color"           , "keyword"    , NA    , "{c} !important"                                                 , NA                                           , "what the console echoes when syntax colouring is off -- the keyword colour, which is the convention of every bundled theme and matches the prompt",
  "md-heading"               , ".ace_heading, .ace_markup.ace_heading"                                                                                                                                                         , "color"           , "heading-1"  , NA    , NA                                                               , NA                                           , "a markdown heading in a .qmd, in the page's own heading colour",
  "yaml-key"                 , ".ace_meta.ace_tag"                                                                                                                                                                             , "color"           , "keyword"    , NA    , NA                                                               , NA                                           , "a YAML key, which starless-monokai paints as a tag",
  "completion-ground"        , ".rstudio-themes-dark-menus .ace_editor.ace_autocomplete"                                                                                                                                       , "background"      , "panel"      , NA    , NA                                                               , NA                                           , "the completion popup: the page's raised surface, as the popups of bundled themes are",
  "completion-border"        , ".rstudio-themes-dark-menus .ace_editor.ace_autocomplete"                                                                                                                                       , "border"          , "border"     , NA    , "solid 1px {c} !important"                                       , NA                                           , NA,
  "completion-ink"           , ".rstudio-themes-dark-menus .ace_editor.ace_autocomplete"                                                                                                                                       , "color"           , "ink"        , NA    , NA                                                               , NA                                           , NA,
  "completion-active"        , ".rstudio-themes-dark-menus .ace_editor.ace_autocomplete .ace_marker-layer .ace_active-line, .rstudio-themes-dark-menus .ace_editor.ace_autocomplete .ace_marker-layer .ace_line-hover"         , "background"      , "datatype"   , 0.2   , NA                                                               , "border: none;"                              , NA,
  "paren-0"                  , "body .ace_paren.ace_paren_color_0"                                                                                                                                                             , "color"           , "accent"     , NA    , NA                                                               , NA                                           , "RStudio's rainbow parentheses, on starless-monokai's six bracket-pair colours in their order, and the prose gold for the seventh. WARNING: the selector is (0,2,1) on purpose. RStudio's own defaults are `.editor_dark .ace_paren_color_N` (0,2,0); a bare `.ace_paren_color_N` loses to them and the theme's colours never show",
  "paren-1"                  , "body .ace_paren.ace_paren_color_1"                                                                                                                                                             , "color"           , "keyword"    , NA    , NA                                                               , NA                                           , NA,
  "paren-2"                  , "body .ace_paren.ace_paren_color_2"                                                                                                                                                             , "color"           , "string"     , NA    , NA                                                               , NA                                           , NA,
  "paren-3"                  , "body .ace_paren.ace_paren_color_3"                                                                                                                                                             , "color"           , "constant"   , NA    , NA                                                               , NA                                           , NA,
  "paren-4"                  , "body .ace_paren.ace_paren_color_4"                                                                                                                                                             , "color"           , "datatype"   , NA    , NA                                                               , NA                                           , NA,
  "paren-5"                  , "body .ace_paren.ace_paren_color_5"                                                                                                                                                             , "color"           , "inline-code", NA    , NA                                                               , NA                                           , NA,
  "paren-6"                  , "body .ace_paren.ace_paren_color_6"                                                                                                                                                             , "color"           , "gold"       , NA    , NA                                                               , NA                                           , NA,
  "terminal-ground"          , ".terminal"                                                                                                                                                                                     , "background-color", "code-page"  , NA    , NA                                                               , NA                                           , NA,
  "terminal-ink"             , ".terminal"                                                                                                                                                                                     , "color"           , "ink"        , NA    , NA                                                               , NA                                           , NA,
  "terminal-viewport"        , ".terminal .xterm-viewport"                                                                                                                                                                     , "background-color", "code-page"  , NA    , NA                                                               , "overflow-y: scroll;"                        , NA,
  "terminal-selection"       , ".terminal .xterm-selection div"                                                                                                                                                                , "background-color", "accent"     , 0.3   , NA                                                               , "position: absolute;"                        , NA,
  "terminal-cursor-block"    , ".terminal.xterm-cursor-style-block.focus:not(.xterm-cursor-blink-on) .terminal-cursor"                                                                                                         , "background-color", "datatype"   , NA    , NA                                                               , NA                                           , NA,
  "terminal-cursor-block-ink", ".terminal.xterm-cursor-style-block.focus:not(.xterm-cursor-blink-on) .terminal-cursor"                                                                                                         , "color"           , "code-page"  , NA    , NA                                                               , NA                                           , NA,
  "terminal-cursor-bar"      , ".terminal.focus.xterm-cursor-style-bar:not(.xterm-cursor-blink-on) .terminal-cursor::before, .terminal.focus.xterm-cursor-style-underline:not(.xterm-cursor-blink-on) .terminal-cursor::before", "background-color", "datatype"   , NA    , NA                                                               , "content: ''; position: absolute;"           , NA,
  "terminal-cursor-idle"     , ".terminal:not(.focus) .terminal-cursor"                                                                                                                                                        , "outline"         , "datatype"   , NA    , "1px solid {c}"                                                  , "outline-offset: -1px;"                      , NA,
  "xterm-invert-ink"         , ".xtermInvertColor"                                                                                                                                                                             , "color"           , "code-page"  , NA    , NA                                                               , NA                                           , NA,
  "xterm-invert-ground"      , ".xtermInvertBgColor"                                                                                                                                                                           , "background-color", "ink"        , NA    , NA                                                               , NA                                           , NA
))

# The terminal's sixteen ANSI colours, from the palette: the eight hues, then their bright twins.
# Colours 16 to 255 are the fixed xterm cube and grey ramp, a standard rather than a decision, so the
# emitter computes them and they are no row here.
TX_ANSI <- tx_grid(tx_tribble(
  ~index, ~colour,
     0L, "border",
     1L, "keyword",
     2L, "string",
     3L, "gold",
     4L, "accent",
     5L, "constant",
     6L, "datatype",
     7L, "ink",
     8L, "comment",
     9L, "keyword",
    10L, "string",
    11L, "gold",
    12L, "accent-hover",
    13L, "constant",
    14L, "datatype",
    15L, "emphasis"
), key = 1L)


# === SECTION: what bootstrap 5.3 actually offers ==================================================
# The 52 custom properties bootstrap emits inside `[data-bs-theme="dark"]`, captured from the
# compiled bootstrap 5.3.8 that bslib 0.11.0 ships. A `bs_var` outside this list is a typo that would
# fail SILENTLY -- nothing errors, the colour simply never arrives -- so .onLoad() refuses it.
# WARNING: re-capture this WITH ITS VERSION when bslib moves, and never edit it by hand: the capture
#   is the whole point.
# The colour ROLES Quarto's brand spec knows. A `color.palette` entry whose NAME is one of these is
# silently promoted to that role, in BOTH modes -- verified on Quarto 1.10.18, where a palette key
# `link` put the dark accent blue on the light page. .onLoad() refuses such a name outright, since
# nothing about the failure is visible: the render succeeds and the wrong colour just appears.
BRAND_ROLES <- c("foreground", "background", "primary", "secondary", "tertiary",
                 "success", "info", "warning", "danger", "light", "dark", "link", "black", "white")

BS_VERSION <- "5.3.8"
BS_DARK_VARS <- c(
  "--bs-body-color", "--bs-body-color-rgb", "--bs-body-bg", "--bs-body-bg-rgb",
  "--bs-emphasis-color", "--bs-emphasis-color-rgb",
  "--bs-secondary-color", "--bs-secondary-color-rgb", "--bs-secondary-bg", "--bs-secondary-bg-rgb",
  "--bs-tertiary-color", "--bs-tertiary-color-rgb", "--bs-tertiary-bg", "--bs-tertiary-bg-rgb",
  "--bs-primary-text-emphasis", "--bs-secondary-text-emphasis", "--bs-success-text-emphasis",
  "--bs-info-text-emphasis", "--bs-warning-text-emphasis", "--bs-danger-text-emphasis",
  "--bs-light-text-emphasis", "--bs-dark-text-emphasis",
  "--bs-primary-bg-subtle", "--bs-secondary-bg-subtle", "--bs-success-bg-subtle",
  "--bs-info-bg-subtle", "--bs-warning-bg-subtle", "--bs-danger-bg-subtle",
  "--bs-light-bg-subtle", "--bs-dark-bg-subtle",
  "--bs-primary-border-subtle", "--bs-secondary-border-subtle", "--bs-success-border-subtle",
  "--bs-info-border-subtle", "--bs-warning-border-subtle", "--bs-danger-border-subtle",
  "--bs-light-border-subtle", "--bs-dark-border-subtle",
  "--bs-heading-color",
  "--bs-link-color", "--bs-link-hover-color", "--bs-link-color-rgb", "--bs-link-hover-color-rgb",
  "--bs-code-color", "--bs-highlight-color", "--bs-highlight-bg",
  "--bs-border-color", "--bs-border-color-translucent",
  "--bs-form-valid-color", "--bs-form-valid-border-color",
  "--bs-form-invalid-color", "--bs-form-invalid-border-color")
