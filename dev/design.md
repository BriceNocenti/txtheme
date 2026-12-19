# One theme for pkgdown, Quarto and the editor

The design record. Every claim marked ✓ was verified on this machine; how, and with what versions, is in Appendix A. Present tense throughout: this describes what txtheme is, not how it got there.

## 1. What this is for

Four things display the same author's work, and each was themed in a different language:

- the **tabxplor pkgdown site** — bslib variables, pkgdown highlight styles, `tab_css()`;
- the **statistics courses** (`~/github/formations_stat`) — `webexercises::webexercises_default2()`, i.e. `bookdown::html_document2` plus a hand-written 769-line `style.css` and a pandoc `highlight:` name;
- the **bookdown books** (`~/github/formations_stat/books/…`) — the same again, per book;
- **Positron**, where the author writes and where the students read code — the *Starless Monokai Atom* theme.

The friction was never that any one of them is hard. It is that **a colour decision had to be re-made in four places**, in four notations, and that a new output format meant starting again. txtheme is the framework where a colour is decided **once** and every consumer is a few lines of YAML.

Two non-goals, stated up front because they keep the design small:

- **not a design system.** No components, no utility classes, no grid. A palette, a code theme, and a handful of prose rules.
- **not a tabxplor feature.** Table colours already have a single source of truth (`tab_css()`); see §9.

## 2. What each consumer can actually read

The design is entirely determined by this table, so it is the first thing to check when a version changes.

| consumer                  | page chrome                            | code colours                                 |
|---------------------------|----------------------------------------|----------------------------------------------|
| pkgdown 2.2               | a **rules layer** of `--bs-*` properties ✓ | `theme:` / `theme-dark:`, 35 bundled `.scss` |
| Quarto 1.10               | Sass variables, and `brand:` ✓         | `syntax-highlighting: {light, dark}` ✓        |
| bookdown `html_document2` | `theme:` (bootswatch) or raw `css:`    | pandoc `highlight:` — a name **or a `.theme` path** ✓ |
| Positron / VS Code        | theme JSON                             | the same JSON                                |
| RStudio                   | a `.rstheme`: plain CSS on Ace classes | the same file                                |
| tabxplor tables           | —                                      | —                                            |

| consumer                  | extra CSS                                     | light/dark                                  |
|---------------------------|-----------------------------------------------|---------------------------------------------|
| pkgdown 2.2               | `pkgdown/extra.scss`, `template: package:` ✓  | `light-switch: true` → `data-bs-theme`      |
| Quarto 1.10               | `theme: [brand, extra.scss]`, or an extension | built in → two stylesheets, swapped ✓       |
| bookdown `html_document2` | `css:`                                        | **none**                                    |
| Positron / VS Code        | —                                             | editor setting                              |
| RStudio                   | —                                             | one theme per file, `rs-theme-is-dark`      |
| tabxplor tables           | `tab_css()`                                   | **already follows both** ✓                  |

Four consequences drive everything below.

1. **pkgdown does not need a brand file, and does not get one.** `template: package:` adds the package's `inst/pkgdown/BS5/extra.scss` with `bslib::bs_add_rules()` — a *rules* layer, landing at the very end of the compiled CSS ✓. A Sass *variable* set there is inert, but a Bootstrap 5.3 **custom property** is not, and all eight chrome targets have `--bs-*` twins. So the package delivers the whole chrome from CSS alone: no `bslib:` block, no `brand.yml` dependency, one line of consumer YAML.

2. **⚠ The `-rgb` twins are not decoration.** Bootstrap derives `--bs-secondary-color` / `--bs-tertiary-color` as `rgba()` of the **literal** body-colour channels, and `pkgdown.scss` reads `var(--bs-body-color-rgb)` in eleven places ✓. Setting the hex alone leaves the sidebar, the footer and the mermaid chrome on Bootstrap's stock cool grey — visibly, subtly wrong. Links are worse: `a { color: rgba(var(--bs-link-color-rgb), …) }` reads **only** the twin, so the hex alone does nothing at all. The generator emits each twin beside its hex, and the two derived `rgba()` rules explicitly.

3. **pkgdown's `.scss` styles and pandoc's `.theme` files are the same vocabulary.** Both enumerate skylighting's 31 token types — pkgdown as two-letter classes (`co`, `st`, `fu`, …), pandoc as names (`Comment`, `String`, `Function`, …) ✓. One grid therefore generates both, mechanically and without judgement.

4. **bookdown has no dark mode, but it can have the code theme.** `rmarkdown`'s `highlight:` takes a path to a `.theme` file ✓, so a course page gets the 31 colours today, without moving to Quarto. What it cannot have is a switch, which is why moving the courses is still worth doing (§8).

## 3. The four layers

| layer          | what it decides                     | single source                    | consumed as                          |
|----------------|-------------------------------------|----------------------------------|--------------------------------------|
| **A. palette** | background, text, links, borders    | `TX_PALETTE` + `TX_SLOTS`        | `--bs-*` (pkgdown); `$vars` (Quarto) |
| **B. code**    | the 31 syntax tokens                | `TX_TOKENS`                      | `.scss`; `.theme`; `textMateRules`   |
| **C. prose**   | bold, quotes, inline code, notes    | `TX_SLOTS` + `inst/prose/`       | the same `.scss` layers              |
| **D. tables**  | tabxplor cells                      | `tab_css()`, inside tabxplor     | automatic in both ✓                  |

Layer D is the proof that this works: `tab_css(theme = "auto")` writes its cascade against `[data-bs-theme=dark]` **and** `body.quarto-dark`, so a tabxplor table already follows the reader on a pkgdown site and in a Quarto document, with no theme code of ours involved ✓. txtheme's job is to make layers A–C behave the same way.

## 4. Architecture

```text
                    R/aaa-palette.R
   TX_PALETTE · TX_SLOTS · TX_TOKENS · TX_BRAND · TX_ACE (+ TX_ANSI)
              (one grid per namespace, one fact per row)
                           │
                  R/build-theme.R        ← the ONE generator, run by hand
                           │
   ┌───────────┬───────────┼────────────┬─────────────┬────────────┐
   ▼           ▼           ▼            ▼             ▼            ▼
extra.scss  annotations  txtheme-dark  txtheme-dark  _brand.yml  token-
(pkgdown)   .css (opt-in) .scss (pkgdown/  .scss+.theme  (Quarto)  colors.json
                           bookdown)     (Quarto)                 (editor)
                                                                  + txtheme.rstheme
                                                                    (RStudio)
```

Read it as one rule: **nothing downstream is edited by hand**, and a file's first line says which side of that line it is on. The only hand-written artefacts are `inst/prose/annotations.scss` (typography no palette can express), the `.at` JS shim, the `in-header.html` override and `_extension.yml`.

`build_theme(check = TRUE)` rebuilds every output in memory and diffs it against disk; the test suite asserts it is clean. Two rules make that possible: **no dates in any banner**, and sorted keys in the JSON and the YAML.

## 5. Where it lives

One repository, `BriceNocenti/txtheme`, that is both an R package and a Quarto extension — because the two mechanisms that make this frictionless are already provided by the two toolchains. pkgdown reads a theme from an R package (`pkgdown:::bs_theme_rules()` looks for `inst/pkgdown/BS5/extra.scss` in the package named by `template: package:` ✓); Quarto installs an extension from a GitHub repository (`quarto add BriceNocenti/txtheme` copies `_extensions/txtheme/`). The R package sits at the root, `_extensions/` beside it and `.Rbuildignore`d.

The alternatives were weighed and rejected. Inside tabxplor: it is a CRAN package about cross-tables, personal branding is out of its scope, and it would tie a theme's release cycle to a statistics package's. Inside the webexercises fork: that fork tracks an upstream, and the more it carries that upstream does not, the harder every rebase gets. No package at all, files copied per project: that is exactly the 769-line `style.css`, four times over.

`R/capture.R` sits here for the same reason (§10): the three conventions a page can use to say which mode it is in are this package's business, so the one file that must know all three belongs beside them.

### 5.1 And the editor extension — separate, and one-directional

Only the **palette** is shared with the editor; not code. The editor consumes it as `editor.tokenColorCustomizations` JSON, pkgdown as scss, Quarto as a `.theme` file and a brand file — one small data table plus generators, which a single repository gives you and which a generator writing a second repository gives you just as well.

Three costs would be paid forever for merging: two exclusion lists that every new directory must be added to (`.Rbuildignore` hiding `package.json` and `syntaxes/`, `.vscodeignore` hiding `R/` and `inst/`), one version number over three cadences, and the fact that the existing extension is not a theme — `pandoc-span-highlight` injects a TextMate grammar and contributes a render-to-PowerPoint command, of which colour is the smallest part.

⚠ **And the argument that would have justified merging does not hold: VS Code settings have no include mechanism.** `editor.tokenColorCustomizations` must sit inline in `settings.json`, so the editor side is a paste (or a synced profile) whatever the repository layout is. One repository would not make it automatic.

So: they stay separate and the flow is one-directional. txtheme owns the palette and *generates* the editor block; `pandoc-span-highlight` keeps the grammar and the command, and owns no colour. Revisit only if the editor side ever becomes a **published, colour-only** theme of its own — that is, if txtheme stops overriding *Starless Monokai Atom* and replaces it. Then the palette and the theme are the same artefact, and one repository is the natural home.

### 5.2 RStudio — a generated `.rstheme`

The students write R in RStudio, not in Positron, so the code colours they read on a course page have to be the ones their editor paints. The theme is one more output of the same grids: `TX_TOKENS` gains an `ace` column (the Ace selector a skylighting token translates to, as `tm_scope` translates it for TextMate), and `TX_ACE` holds what has no token twin — the editor's ground and markers, the rainbow parentheses, the completion popup, the terminal. A word is therefore the same colour on a page and in RStudio **by construction**; that it is also what RStudio *paints* is checked against a live RStudio by `formations_stat/dev/tools/verifier_rstudio.R`.

Why this shape, and not the obvious ones:

- **Plain CSS, never a `.tmTheme`.** RStudio converts a tmTheme to a `.rstheme` at import, which needs the `xml2` package on the student's machine, and the conversion loses the R names: RStudio tags them `identifier`, which no tmTheme `variable` scope reaches. A `.scss` rstheme needs `sass`. Plain CSS is read as it stands by every RStudio since 1.2.
- **The two header lines come first.** RStudio reads `rs-theme-name` and `rs-theme-is-dark` by regex. ⚠ Without the second, a dark theme is taken for a **light** one — dark editor, light panes and menus — with only a line in RStudio's log.
- **Only the classes RStudio promises to keep.** Posit guarantees `ace_*`, `rstheme_*` and the terminal's `terminal` / `xterm*`; `.rstudio-themes-flat` vanished in 2022.02 and broke every theme that leaned on it. `.onLoad()` refuses any other class, bar the three every bundled theme still carries (`RSTUDIO_CLASSES`).
- ⚠ **The editor ground must be an unscoped `.ace_editor` rule.** RStudio samples the ground and the ink of its whole interface off a bare `div.ace_editor` it plants under `<body>`.
- ⚠ **A rainbow parenthesis is `body .ace_paren.ace_paren_color_N`.** RStudio's own defaults are `.editor_dark .ace_paren_color_N`; a bare class loses to them and the theme's colours never show.

Three things no theme can reach, and which a course must therefore never promise: an **argument name** (RStudio has no token for it — `pct` is an `identifier` like any name, so it stays the ink while a page paints it orange); **`library(`, `source(`, `stop(`** and a few others, which RStudio calls keywords (pink) where pandoc calls them functions (blue); and the **text colour of an error, a warning or a message** in the console, fixed by RStudio under obfuscated classes. RStudio also colours every operator alike (`keyword.operator`), which is one reason the page's operators went pink too (§7.1).

## 6. What you write, per project

See the README. It is three lines for pkgdown, one for Quarto, and one for bookdown, which is the whole point of the framework.

## 7. The generator

`build_theme(path, check, quiet)` — validate, then write. Its stages, and what each output is for:

| output                                            | consumer                                                |
|---------------------------------------------------|---------------------------------------------------------|
| `inst/pkgdown/BS5/extra.scss`                     | pkgdown: chrome + ladder + prose + code, one file       |
| `inst/pkgdown/BS5/assets/txtheme-annotations.css` | pkgdown, **opt-in** — see the warning below             |
| `inst/highlight/txtheme-dark.scss`                | a site naming the style instead of taking the package   |
| `inst/highlight/txtheme-dark.theme`               | rmarkdown / bookdown, as a `highlight:` path            |
| `inst/brand/_brand.yml`                           | Quarto, auto-discovered at a project root               |
| `inst/brand/_brand-dark.yml`                      | anything that cannot take `{light:, dark:}` — see below |
| `inst/editor/token-colors.json`                   | the editor: a ready `textMateRules` block to paste      |
| `inst/rstudio/txtheme.rstheme`                    | RStudio, through `rstudioapi::addTheme()` (§5.2)        |
| `_extensions/txtheme/*.scss`, `*.theme`           | Quarto, through `quarto add`                            |

**The validate stage is where readability is measured**, not recorded: `build_theme()` prints one APCA `|Lc|` per slot, against the ground that slot is read on. A slot knows its ground; a colour does not — which is why there is no `apca` column in `TX_PALETTE` and no `oklch` cell that is not also re-derived from its hex at load.

⚠ **The annotation stylesheet cannot be a global site asset.** `pkgdown.scss` styles `pre code .error, pre code .warning`, and a built reference page really does emit `<span class="warning">` for an example's warning. The annotation sheet's `.non, .error {text-decoration: underline double !important}` would decorate every warned or errored example on the live site. It is an opt-in link (`template: params: txtheme: {annotations: true}`), never baked into `extra.scss`.

⚠ **A Quarto `color.palette` name shares a namespace with the brand roles.** An entry named after a role (`link`, `primary`, `danger`, …) is promoted to that role, in **both** modes and with no message ✓ — a palette key `link` put the dark accent blue on the light page at Lc 30. That is why the blue is called `accent`, and why `.onLoad()` refuses any such name. A role that names only one mode, by contrast, is correctly ignored in the other ✓.

### 7.1 The token mapping, and its three judgement calls

`TX_TOKENS` is the mapping between skylighting's 31 types, pkgdown's two-letter classes, TextMate scopes and RStudio's Ace classes. Three rows are decisions rather than translations, and each carries its reasoning in the grid's `why` cell:

⚠ **An R operator is pink, in code only.** In R, skylighting tags `<-` as Other and `|>`, `::`, `$`, `==` as SpecialChar. Other used to take the Function blue and SpecialChar the constant lavender, so the assignment arrow had the colour of a call and the pipe the colour of `TRUE` — against the course's rule that one colour means one sort of word. Both take the keyword pink now, which is the editor's `keyword.operator` and RStudio's one operator token. Both are code tokens, so the change reaches `code span.*` and never prose; an escape inside a string (`\n`, also SpecialChar) turns pink with them.

⚠ **`.op` takes the punctuation grey.** downlit tags `(`, `,`, `$` **and** `<-` all as `.op` — 317 of them on one vignette page, the commonest class by far. In the editor the brackets are punctuation grey and only `<-` is pink; pink for all of them makes every bracket shout. It is the one place the port is *deliberately* not the editor.

⚠ **An R argument name is tagged by one highlighter and not the other.** Pandoc marks `pct =` as Attribute (`<span class="at">pct =</span>`), so Quarto colours it from the `.theme` file for free; **downlit leaves the name as bare text** — only the `=` beside it is tagged — and no CSS selector can reach a bare text node. pkgdown therefore gets a fifteen-line DOM shim (`inst/pkgdown/BS5/assets/txtheme-at.js`), shipped by the package and pulled in by its own `in-header.html`, so consumer YAML stays untouched. Two things make it exact rather than a heuristic: it works on the parsed DOM, so it can never touch a string or a comment, and downlit emits each operator as one span, so `==`, `<=`, `!=` and `<-` never match. A pandoc block is immune by construction — there the `=` lives *inside* the `at` span, so the loop finds nothing to do.

pkgdown searches the site's own `pkgdown/templates/` before the package's ✓, so a consumer can always shadow the override back; the package's copy keeps pkgdown's own `{{#includes}}{{{in_header}}}{{/includes}}` line so that `template: includes:` keeps working.

The other deliberate departures from the editor theme, all from the author's own `settings.json`, are `why` cells in `TX_PALETTE`: base text `#CDCBBC` instead of `#fcfcfa` (a near-white makes the text louder than the colours it sits among), gold `#e6ae02` bold, a `#B7B5AC` italic block quote with a gold rule, `#fc9867` inline code, and `#1f1f1f` as the code ground (VS Code's own, which is what a *starless* theme inherits in the editor).

⚠ Comments are **lighter** than the editor's. Measured on the three dark grounds a page can show (`#1f1f1f` / `#21252b` / `#282c34`), the theme's own `#727072` gives 3.4 / 3.1 / 2.9 to 1 — under WCAG AA everywhere, and a page is read at a smaller size than an editor. `#8b8a8d` gives 4.8 / 4.5 / 4.1. It lands close to the punctuation grey, and that is fine: comments stay *italic*, so the style carries the distinction the luminance no longer can.

### 7.2 The palette, decided

The dark half is **one hue**. Everything warm on the page sits at OKLCH hue ~100, which is not a coincidence to be admired but the thing that makes a chroma cap possible later: the page can be desaturated as a whole and stays coherent, because there is only one hue to desaturate.

| role | value | OKLCH |
|---|---|---|
| body ink | `#CDCBBC` | 0.840 · 0.020 · 101 |
| **headings, h1 → h6** | `warm-95-10` | L 0.95 → **0.84**, C 0.10 0.09 0.08 0.08 0.08 0.08, h 100 |
| | `#FEF1A1 #F5E9A3 #ECE2A4 #E5DB9D #DED396 #D6CC8F` | |
| the note (`.comment`) | `#c6bf93` | 0.799 · 0.059 · 100 |
| bold / `.resultat` | `#e6ae02` | 0.781 · 0.160 · 85 |
| inline code | `#fc9867` | 0.774 · 0.136 · 46 |
| page | `#21252b` | 0.263 |

Three decisions are worth keeping, because each was arrived at against an alternative that looked right and measured wrong:

- **h6 is floored on the ink.** Its L is 0.840 — the body text's own lightness — and nothing goes below. The search started because the previous heading green was *darker* than the prose it led; stating the floor is what stops that returning.
- **A rung of lightness buys about 0.02 of chroma.** At hue 100 the sRGB ceiling is 0.086 at L 0.96, 0.107 at 0.95, 0.128 at 0.94. `warm-95-10` asks for exactly what its top rung can hold; one rung higher and the 0.10 would have been silently clipped, which is what makes a ladder's first step disappear.
- **The chroma is what separates a heading from a bold run**, not the hue. The closest rung to the gold is h6 at 0.093 in OKLab — comfortable, but a third of the clearance a green ladder had. The gap is −0.08 of chroma against +0.04 of lightness and 15° of hue. ⚠ A global chroma cap therefore erodes exactly that: at a cap of 0.08 the two close to 0.045, near the 0.036 that counts as a collision. The cap and the warm family pull against each other, and the lever that survives a cap is lightness.

The six hexes are never hand-typed: each row's `spec` cell states `oklch 0.950 0.10 100`, and `.onLoad()` rebuilds the hex from it and refuses a mismatch. A hex that no longer matches its own construction is a silent drift; here it is an install failure.

The annotation classes keep their published colours and lose their boxes: on a rendered page a chip per annotated phrase turns prose into a mosaic, so an annotation is its text colour and nothing else. `.comment` alone keeps a fill, because it has to read as something added in the margin. The palette is mode-independent by construction — every one sits at medium OKLCH lightness with chroma capped, chosen to clear both `#FFFFFF` and a dark ground — which is why that stylesheet needs no light/dark cascade at all.

### 7.3 The light half

**Light is a mode argument, not a second writer**, and the light half proved it: filling `TX_PALETTE`'s `light` column was the whole of it. `extra.scss` grew an unprefixed cascade, a second `.scss` / `.theme` pair appeared for Quarto, the brand file grew a `light:` line per role — and no emitter changed. Three things did have to be decided, and none of them is a mirror image:

- **The chrome is the base light page**, near-white on a warm near-black (`#FFFFFF` / `#34332C`), because a course page is read as bookdown and pkgdown set one. The heading ladder mirrors the dark one but *shallowly* — L 0.240 to 0.320, ceilinged on the ink instead of floored on it — and it is nearly monochrome by necessity: at that lightness the warm hue holds 0.05 of chroma at most. The size carries the hierarchy; the warmth only says whose page it is.
- **The code colours are anchored on CHROMA, and lightness follows the hue.** A flat lightness cannot work: at L 0.52 the green and the cyan are already at the sRGB ceiling while the pink has room to spare, so the palette flattens exactly where it should not. Every hand-made light palette has the other shape — Flexoki 600 spans L 0.45–0.63, Atom One Light 0.52–0.71 — and this is that shape, derived: each hue is asked for C 0.145 and takes the first lightness that can hold it. `dev/solve_light_tokens.R` is the search, kept runnable. Its one real cost is the cyan, which can only hold that chroma high up and so comes out bright (APCA 40 against the code ground, where the other five sit at 63–84); it was read on the page and kept, `DataType` being a rare token in R and set in italics.
- **Two things deliberately do NOT flip.** `strong` is black on white and gold on a dark page — bold is loud enough as bold on white, and is not on a dark ground, which is what `TX_SLOTS`' `colour_light` column exists for. And the gold itself stays one colour in both modes: a yellow darkened for a light page goes muddy, and this one had already been read on white. So the blockquote rule and the `resultat` annotation keep it, and only `strong` changes side.

The one thing a light half could quietly skip is measurement, so it does not: `.tx_check_mode()` runs the same re-derivation per mode, and a light hex with no coordinate beside it fails the install.

## 8. The courses, migrated

**`~/github/formations_stat` is on Quarto** (its phase 1b), and the framework did not distinguish a document from a book: `format: txtheme-html` is what a séance writes and what the book writes, and the chapter renders alone. What that took, on this side:

1. **The light half** (§7.3), because a page with a switch needs one.
2. **The prose layer** — `inst/prose/prose.scss`, the ~40 live declarations of a 655-line hand-written sheet (Appendix B was the inventory). It ships as plain CSS to both consumers, unconditionally in Quarto and opt-in on pkgdown, because a heading family and a paragraph rhythm are a *course*'s voice.
3. **The typeface, delivered.** `style.css` pulled DejaVu from `raw.githubusercontent.com` at page load — a third party in the render path, and nothing at all offline. The five faces are now subset (3.3 MB of TrueType → 112 kB of woff2, `dev/subset_fonts.sh`) and base64'd into the prose stylesheet, so there is no path for pkgdown, Quarto's extension copier and pandoc's `embed-resources` to each resolve differently.
4. **`--highlight`**, declared here at last (§9.1) — the accent of the exercise chrome, and the second slot to change side with the mode.
5. **The annotation classes reach Quarto**, which they never did: the extension shipped only the theme.
6. **The code ground, as a Sass variable** (§8.1) — the rule layer reached the output blocks only.
7. **The light/dark switch, put where it can be used** (§8.2), and the heading rhythm that makes a six-level séance legible: an air ladder before `h1`–`h6`, and `opacity: 1` back on `h3`–`h6`, which Quarto dims to 0.9 — that is, it dilutes exactly the rungs §7.2's chroma ceiling had the least room for.

What tabxplor's tables needed was nothing — layer D ✓. What webexercises needed is §9.1, and it is applied.

### 8.1 The code ground, which a rules layer could not reach

`pre { background-color: <code-page> }` was written, correct, and reached almost nothing. **Quarto paints a highlighted block on `div.sourceCode` and makes `pre.sourceCode` transparent** (`_bootstrap-rules.scss`), so a bare `pre` rule at (0,0,1) only ever coloured an *output* block; and inline code is painted on `p code:not(.sourceCode)` at (0,1,2), which outranks `:not(pre) > code`. Both values are `$gray-200` at 65 %, **the same literal in the light and the dark bundle**, so every code block a course shows sat pale grey on a dark page.

The fix is declarative and belongs in `scss:defaults`: `$code-block-bg` and `$code-bg` (plus `$code-padding`), which Quarto derives its own rules from. Two consequences for the generator:

- **a slot may paint in a rule *and* name a Sass variable.** `emit_quarto_scss()` used to emit `sass_var` for the `chrome` stage only; it now emits it for every slot that has one, so `code-ground` and `inline-code-pill` state their colour twice — once as the rule that covers a plain `<pre>`, once as the variable that covers the whole highlighted-block machinery. The two cannot disagree: they are one cell of `TX_PALETTE`.
- **`sass_var` is not one of the three painters.** `R/zzz-checks.R` requires exactly one of `bs_var` / `css_var` / `selector` per slot, and a Sass variable is none of them — it says *how the value reaches the compiler*, not *what it paints*.

### 8.2 The light/dark switch, moved rather than rebuilt

Quarto's switch is created by its own after-body script and **appended to `<body>`** at `position: absolute; top: 1em; right: 1em` — so it scrolls out of view past the first screen and sits at the window's edge, nowhere near a centred reading column. It is 16 px, and its two glyphs are `background-image` SVGs whose `fill` is baked in at compile time, which is why they can only ever be grey.

`_extensions/txtheme/txtheme-toggle.html`, an `include-after-body`, **moves that same element** to the head of `#quarto-margin-sidebar` — a column Quarto already gives `position: sticky` — and swaps its `top-right` class for `txtheme-toggle`. Three things make that the small change it looks like:

- **the node is Quarto's**, so the click handler, the `alternate` class and the whole stylesheet-swapping machinery stay Quarto's; only the parent changes.
- **`top-right` has to go.** Quarto styles it at (0,3,2), which beats every rule a `css:` layer can write. Dropping the class is what makes the switch styleable at all.
- **the script runs on `DOMContentLoaded` *and* on `load`, and is idempotent.** Quarto creates the switch in its own `DOMContentLoaded` handler and nothing orders the two; `load` is the pass that cannot be too early.

The glyphs become **masks** — `mask-image` plus `background-color: currentColor` — so one pair of shapes serves both modes and the fill is `var(--highlight)`: the accent blue on white, the gold on a dark page. A second `position: sticky`, inside the sidebar, is not redundant: that column is `overflow-y: auto`, so a long table of contents scrolls within it and would carry the switch away.

### 8.3 One file, two products: a session page and the book

A course session is written once and rendered two ways without editing it: **alone**, as the self-contained `.html` a class receives, and **inside a Quarto book** that gathers the sessions (a chapter file that is a symlink to the session: a one-line `{{< include session.qmd >}}` renders too, but Quarto reads a chapter's title in the chapter file without expanding the include, and the sidebar then names the chapters by their file names). The format carries half of what that takes, the course convention the other half. Measured on formations_stat's M2S1 session 1, Quarto 1.10:

- **`livre: true`** in the book's `_quarto.yml` (`metadata:`) is the one switch. `renvoi.lua` reads it to write a cross-reference to another session as « (séance 1) » on a page and as a live `@sec-…` link in the book.
- **External links open in a new tab, by a filter** (`liens.lua`): every `http(s)://` Link gets `target="_blank" rel="noopener"`. Quarto's `link-external-newwindow` cannot do it here: its script calls a link external when its host differs from the page's, and a session opened offline (`file://`) has no host, so every link reads as internal.
- **Quarto's conditional divs read the same key**: `::: {.content-hidden when-meta="livre"}` for what only a page needs (opening the RStudio project, installing packages), `::: {.content-visible when-meta="livre"}` for the reverse. No filter of ours is involved.
- **The session header says `pagetitle:`, never `title:`.** An included file's YAML is merged into the chapter and **wins over the chapter file's own**: a `title` becomes a chapter heading, and the session's H1 a second chapter. `pagetitle` only sets the tab and `document.title` (the key under which webexercises stores answers).
- **One H1, first in the body**, is the chapter in the book and, with `number-offset: [n-1]`, the numbered session « n » on a page. The book ignores the included `number-offset` and numbers chapters in its own order.
- **A course presentation is a file of its own**, never the head of session 1: pasted into the LMS above session 1, it is the book's index.

formations_stat pins the header rule in `tests/testthat/test-quarto.R`; the convention is written in its `CLAUDE.md` (« Une séance, deux éditions ») and in the `concevoir-seance` skill.

**The author goes under that H1, by a filter** (`auteur.lua`). With no `title`, Quarto still writes `#title-block-header` for `author:` alone — and the template writes it *before* the body, so the name (and webexercises' reset button, which anchored there) sat above the page's title. On a page with no `title` and no `livre: true`, the filter writes a `.txtheme-byline` div right after the first H1 and empties `author`, `authors` and `by-author`: the template then writes no title block (`$if(title)$ … $elseif(by-author)$ …`). `author-meta` keeps `<meta name="author">`. It runs in the default slot, after Quarto's normalisation: measured on 1.10, at `pre-ast` the project's `author:` comes back and `by-author` is rebuilt from it. The line is written even with no author, because webexercises puts its reset button in it.

### 8.4 The table of contents: a band when it must, open when it can

A course page is read beside jamovi or RStudio, on half a screen. Quarto's margin column takes 215 px there (35 + 145 + 35), and under 768 px it hides the column — table and exercise count with it. `_extensions/txtheme/txtheme-toc.html` (script and style together: the rules concern Quarto's columns only, and have no place in the stylesheet pkgdown also gets) replaces Quarto's grid with two of its own, chosen by the window's width alone, nothing stored:

- **Narrow (< 1225 px)** — the text at its widest and the open contents do not fit side by side. The contents fold into a band stuck to the window's right edge, folded at every opening; the text, centred in what is left, keeps its full width as long as that fits. Opening makes a fixed drawer over the text, on a veil; Escape, the veil and a link followed in the drawer close it.
- **Wide (≥ 1225 px)** — they fit: the contents are always open beside the text, at the drawer's own width (20rem), the two centred as one group, and there is no button to fold them — folding would free nothing the text could use. Widening the window closes a drawer left open, so it does not come back open on narrowing.
- **The threshold is the wide grid's sum plus the scrollbar**: 1em + 0.5em + (850px − 3em) + 1.5em + 20rem + 1em = 1207 px on the 17 px base, plus 17 px because a media query measures the window with its vertical scrollbar and the grid lays out without it (measured: the text lost 14 px at 1208). ⚠ A media query cannot read the 17 px base either, so the number is written out twice, in the `@media` and in the script. Both grids restate Quarto 1.10's `page-columns` templates with every line name kept.
- **The band is the column itself, restyled** — never a second element. Whatever the column holds is in the band with no cooperation from its owner: the switch (§8.2, placed in the band's head), and webexercises' count, on one line centred in the band, read bottom to top like a French book spine (`vertical-rl` turned half a turn), the exercise count at the bottom and the bonus above it. The whole band opens the drawer, except the switch. It is a pill tinted with `--highlight` mixed into `--bs-body-bg`, so one rule serves both modes, and the open contents keep that tint.
- **The class is put on `<body>` before a line is painted** — hence `include-before-body`, like the scheme script: a page laid out one way and then the other would jump. A page with a navbar (`.nav-fixed`, set by the template) is left alone; a book has its own regime (below); a page without the column drops the class.
- **Two of Quarto's rules have to be beaten, and neither says so.** It pins the column at `z-index: 1` with two identifiers (`#quarto-content.page-columns #quarto-margin-sidebar`): a drawer selector with one identifier loses, and the veil lies over the drawer. And under 768 px it hides `nav[role=doc-toc]` itself, not only the column: the drawer opened empty.
- **A book has ONE column of contents, the book's** (`body.nav-sidebar`): the page's `nav#TOC` is moved — never copied — under the chapter being read in the sidebar, its first level only (shown even where Quarto writes it `class="collapse"`, as for an appendix), and the margin column is hidden from the first paint (`body.txtheme-book`). Its tracks go with it: Quarto's `floating` grid would keep up to 250 px blank on the right and cap the text 50 px under a page's measure, so from 768 px the book has two grids of its own, on Quarto's breakpoints (the sidebar appears at 992 px). The sidebar is one fixed 250 px track, so every pixel above it goes to the text, which reaches a page's measure (850px − 3em, at ≈ 1150 px) before the two outer `1fr` get anything; beyond, sidebar and text are centred as one group. The reader sees the chapters when nothing is open and the sections of the one they are in, never two tables side by side; webexercises puts its count under that column, as « Exercices section *n* ». **The section being read is marked by this script, not by Quarto** (`follow()`): Quarto's scroll-spy marks the deepest heading reached, a level the column hides, and lives in `quarto.js`, a `type="module"` script that Chrome, Edge and Firefox refuse under `file://` — a book opened from disk kept its first entry marked for the whole chapter. `follow()` marks the column's own level by Quarto's rule (the last heading less than 200 px under the window's top; the last entry at the page's end), with Quarto's `active` class and style, and again on `quarto-sectionChanged`, when `quarto.js` runs and moves its own mark. The book's switch (§8.2) takes the sun and moon of a page, on a line of its own under the book's title (`txtheme-toggle.html`), with rules scoped by `#quarto-sidebar`: Quarto paints its own glyph there at (0,3,1).
- **The drawer moves by a View Transition** on the band (`view-transition-name: txtheme-toc`), ~260 ms: the same box widens leftwards into the drawer, and the snapshots are clipped, not scaled (`object-fit: none`), so the content is revealed rather than a thin picture of the band stretched. Without the API, or under `prefers-reduced-motion`, the change is instant, with a plain fade.

### 8.5 A presentation: `format: txtheme-revealjs`

A second format, for slides: first a correction projected to the class (formations_stat's skill `correction-collective`), later the lectures. 16:9 at 1920×1080, `center: false`, no transition, slide numbers; the annotations and `liens.lua` come along, the page's typography, toc and toggle do not.

- **One theme, two modes, as custom properties.** reveal.js compiles ONE theme, so Quarto's light/dark pair of stylesheets has no equivalent. `txtheme-reveal.scss` (generated, `emit_reveal_scss()`) gives the light half as Sass variables, for whatever Quarto derives at compile time, then declares both halves as custom properties: light on `:root`, dark under the same hooks every txtheme sheet reads (`TX_DARK_HOOKS`). reveal.js already paints through `--r-*` (background, text, headings, links), so the switch is a redefinition of those; `--tx-*` carry what reveal.js has no property for, and `inst/reveal/reveal.scss`, hand-written and colourless, says where they go. Ours come after reveal's own `:root` block in the compiled sheet, so they win at equal specificity. ⚠ The faces and the hand-written rules are a separate `css:` (`txtheme-reveal.css`, `emit_reveal_css()`): Quarto parses a compiled theme again to export its colour variables, and stops on the switch's quoted `url("data:...")` — a stack trace and a stray `_quarto_internal_scss_error.scss`, though the render goes on.
- **The mode is decided in the head** (`txtheme-reveal.html`, `include-in-header`), under the page's key `txtheme.scheme`, else `prefers-color-scheme`, and written as `data-theme` on `<html>`. ⚠ Quarto stamps a presentation's `<body>` `quarto-light` whatever the mode, and tabxplor's stylesheet reads `body.quarto-light` before `[data-theme]`: the script sets `quarto-dark`/`quarto-light` on the body too, or every table stays black on a dark slide. `screenshot()` reads `data-theme` first for the same reason.
- **The switch** is a page's own — same glyphs, size (1.6rem) and colour (`--highlight`: the accent blue on white, the gold on a dark ground) — fixed at the top right, outside the scaled slide; reveal.js keeps the bottom right (controls, number), and the bottom left is left to the page (webexercises' answers switch, which needs `menu: false` in the document).
- **Bold inside a table keeps its ink**, as on a page (`prose.scss`): `.reveal strong` paints bold in `--tx-bold`, the gold of the dark mode, and a tabxplor foot's "Champ :" read as a result. The override is txtheme's own bold rule, scoped back out of tables — the one kind of `.tabxplor-tab` selector §9 allows.
- **`screenshot()` and reveal.js**: a capture beyond the viewport resizes it, and reveal.js answers a resize by going back to its first slide — so `captureBeyondViewport` is used only when the box leaves the window. And reveal.js is ready some time after `load`: navigate with `"wait:1500", "js:Reveal.slide(n)"`.

- **The slide vocabulary.** Classes any deck may write, and that mdbooks-presentation's filter emits from its grammar (`inst/reveal/reveal.scss` styles them, from the design plate the teacher chose on 2026-11-08):
  + `section.tx-struct`: a content slide, laid out as a column: the part chip `.tx-fil` (its number in an accent pill), the `h2` over a full-width accent rule (`.tx-tete` / `.tx-suite` keep a long title whole on either side of its colon; a slide titled by its part, `.tx-titre-partie`, shows the part's number in a `.tx-pastille` and no chip), the body `.tx-corps`, the foot `.tx-pied`. One card in the body is centred; several are spread with equal gaps (`:has()`). The statement runs the card's width; the bullets and a quotation stop at `--tx-slide-measure`, 40em by default (about 84 characters; a deck sets its own with `presentation: mesure: 36`, written by `diapos.lua`), indented under their statement: a wider measure makes fewer lines, so `fit` picks a larger size for the back of the room, and the line still stops short of the edge for the front rows (the width plate, 2026-11-08). `.tx-ponctuelle` marks a one-off slide (mdbooks' `###`). `section.tx-colonnes` (mdbooks' `{colonnes=2}`) lays the body out as a grid of two columns: the cards two by two in reading order, a row's cards sharing its height so two mirrored cards read as a pair, and a card left alone on its row (the last odd one, or one a table or a quotation follows), a table, a quotation or a figure across both; a bullet then runs its card's width.
  + `.tx-src`: a statement's or a bullet's source, as mdbooks wraps it (without its parentheses, which the style replaces; a « dans », a « (traduction personnelle) », the closing punctuation): a block under the line's text, small and muted, so the eye stays on the line; a block, since inline a one-line source that wrapped floated a full line below the text while a longer one did not. Inside a quotation's `.src` it keeps the `.src`'s size.
  + `.tx-carte` (a statement `.tx-marge` and the bullets it heads), `.tx-citation` (its own warm card, `.src` under it, the accent rule drawn inside by an inset shadow: one radius all round, since a thick left border on a rounded box shows straight joins), `.tx-tabcarte` with `.tx-champ` (a table in a rounded card, numbers right-aligned in tabular figures; under it, its foot, one `.tx-pied-ligne` per label, the label `.tx-pied-label` in small capitals), and the structure `tableaux.lua` gives a table (§ 8.6): `table.tx-chiffres` / `table.tx-texte`, the header rows `tr.tx-noms` over `tr.tx-modalites`, a row variable's vertical label `th.tx-vname`, the total row `tr.tx-total` (the last one in `tfoot`) and column `.tx-total-col`, a reference row or column `tr.tx-ref` / `.tx-ref-col` (a regression's base category, a `diff`'s reference: bold alone, as tabxplor marks it, never a total's ground or rules), the modalities' column `.tx-stub` (ruled on its right), the rules `.tx-filet-haut` / `.tx-filet-gauche`, a column's fields in boxes of one width `.tx-seg`, a value's stars in their own left-aligned box `.tx-seg.tx-etoiles`; the header band is `thead th` only, a row header `tbody th` sits on no band. **In a table of numbers, a rule says where a variable changes and nothing else** (the teacher's review of the plate, 2026-11-11): no rule and no zebra inside one crosstab; 2px rules in `--tx-table-rule` (the ink at a little over half) under the header, under a column variable's name, between column variables, between row variables and right of their names, above a total row, left of the total column; the total rows on `--tx-table-total` (the accent's tint in light mode, a neutral step up from the ground in dark mode). Bold in a table is the ink's, never the dark mode's gold, and a row variable's name takes the ink of its modalities. ⚠ reveal.js rules every cell (`.reveal table td { border-bottom: 1px solid }`): `.tx-tabcarte :is(td, th)` takes it back. A table of text keeps a thin rule between its rows. A table the filter did not read keeps thin rules and a zebra, `section.tx-enonce`, `section.tx-partie` (`.tx-partie-num`, `.tx-partie-seance`).
  + **One main colour per deck, every surface derived from it.** `--tx-slide-accent` (slot `slide-accent`: the UBE claret, lifted on a dark slide) paints the title rule, the pills, the bullets and the current element; `reveal.scss` derives the title, cards, contours, chip, zebra, rules and clicked row from it with CSS relative colour (`oklch(from var(--tx-slide-accent) …)`): in light mode the accent's hue at a fixed lightness and a small fraction of its chroma (near-neutral surfaces, the teacher's choice on the plate of 2026-11-08); in dark mode steps of lightness up from the page's ground, the focus and the title (a pale tint of the accent) alone taking its hue. A formula of the accent is no colour literal. ⚠ The dark block names `body` too: a presentation's body carries `quarto-dark`, a dark hook on which the generated sheet declares the slots again. A deck names its colour in `presentation.couleur`: a preset of `TX_PRESETS` (`ube`, the default; `or`, the blue and gold of the pages, with pale-yellow dark titles), emitted to `presets.lua`, or a colour (`"#a10e2f"`, the dark one derived) or `{clair, sombre}`; `diapos.lua` writes it as a `<style>` in the head.
  + Layout applies to the PRESENT slide only (`.present`, `display: flex !important`): forcing it on every section would show the slides reveal.js hides.
- **Progression** is reveal.js's own fragments, dressed: a bullet whose content is a `Div.fragment` keeps its marker, in the same colour as the others, while its text waits (`li:has(> .fragment:not(.visible))`); the current card takes the focus and the current bullet the accent and a heavier look from four `text-shadow` copies of its glyphs (a bolder face would widen the line, rewrap it and move the slide; `-webkit-text-stroke` drew dark arcs inside the curves in Firefox on Windows), in both modes (`:has(.current-fragment)`), and before the first step the bullet shown from the start is the current one; a card still to come keeps its place as a dashed shell, and the bullets of a card whose statement is still to come show nothing, not even their markers. ⚠ Every rounded contour (cards, quotation, table card, pills) is an inset shadow or an outline, never a coloured border: Firefox on Windows draws a rounded border's corners apart and, at a fractional scale, shows two straight lines into each corner. `section.tx-progressive` says the slide has steps.
- **The title slide** is txtheme's `title-slide.html` partial: course, part of the course (`presentation: partie:`, on the session that opens it) and session above the title, a band at the foot (logo, author and email, programme and year), the gradient ground (`data-state="tx-fond-fort"`, a corner of accent; part slides have it too). It reads a `presentation:` map from the front matter and falls back to the authors and the date without one. It prints `presentation-notes-titre` as the title slide's notes, and `presentation-presentateur` as a discreet « avec notes » mark. **The logo** is an SVG inlined by `diapos.lua` (`presentation.logo`: a name of `logos/`, copied by `build_theme()` from `inst/logos/`, or a path to an `.svg`), so that its colours follow the mode: `.tx-logo-encre` and `.tx-logo-filet` take the ink, `.tx-logo-marque` the slot `slide-logo-mark` (the claret, lifted on a dark slide); an `<img>` inherits no custom property. A bitmap logo stays an `<img>`, on a pale pill in dark mode.
- **Three scripts after the body.**
  + `txtheme-reveal-after.html`: `T` toggles the mode through the switch; `fit` sizes a structured slide's body between 0.75 and 1.25 of its base, measured when the slide is shown, with transitions off (`section.tx-mesure`: a fragment's `transition: all` would hand back the old font size), and leaves slides with a webexercises answer grid to webex-projection. A two-column body (a grid) is measured row by row, since side by side cards share a row. `window.txthemeFit` is public for mdbooks' `?mesure`.
  + `txtheme-tables.html`: a click lights a table row (`tx-ligne-active`), a second puts it out, Ctrl or Shift keeps several; never inside `.tx-reveler`.
  + `txtheme-presenter.html`: the speaker view (key `S`). reveal.js's notes plugin writes its page into an `about:blank` window of the deck's own origin; the script wraps `window.open`, swaps that page's stylesheet for txtheme's and moves its blocks into the teacher's layout: the notes in the wide left column, like the slide (the numbered title, the cards, `.tx-n-carte`) with the notes and their levels; on the right, in a flex column of its own, the clock, the gap to the plan and the timer on one line, then the current and next slides, both 16:9; ⚠ the time panel takes what the slides leave and never less than its content (centred in a panel too low for it, the clock was cut in half), the slides narrow instead, and the previews lower reveal.js's `minScale` (0.2, about 400 px for a 1920 px deck) so that a narrow one is not cropped; ◀ ▶, a plan of the slides (by `data-menu-title`), « Noir » (a black screen, said by a banner while it lasts: a paused deck ignores the arrows), « Pause » (the plan's clock frozen until a click or a slide change), ⟳ (the room and the previews back on the view's slide, unpaused), A−/A+, a switch that decouples the room's mode from the view's, and the sun-and-moon switch. ⚠ Every move goes through the current preview, as the plugin's own keys do (`next`, `slide`, `togglePause` by postMessage): the projected window's API, called directly, answers seconds late (a background window is throttled) and the view drifts; the view's title and count follow the preview's events. The arrow keys never scroll the notes. **The gap to the plan**: the timer is the view's own, kept in the deck's window (a reopened view keeps it): leaving the title slide starts it, coming back stops it at zero, « recaler » restarts it at the planned start of the segment in course. mdbooks-presentation writes `data-plan`, `data-plan-debut` and `data-plan-fin` (minutes) on the headings that open the plan's segments (parts, or their timed `## N.N`); each slide carries the last one forward. The gap is read at the segments' boundaries, never per slide: for the furthest segment entered (after 20 s in it), max(entry − planned start, now − planned end), rounded to the minute; blue within 5 min (the teacher's margin), green ahead, red behind (slots `slide-avance`, `slide-heure`, `slide-retard`). A deck without `data-plan` shows the clock and the timer only. The room's step shows in the notes alone: each projected line of a progressive slide carries `data-etape` (mdbooks-presentation's filter), the current step's lines stand out, the coming ones are dimmed, and the notes scroll to the current step (the plugin rewrites the notes at every step: the scroll returns to the top on a new slide only). The notes mark what the room sees (`.tx-projete`: a rule and a card) and show a bullet at every level; their size is kept in `localStorage`; the previews (separate `?receiver` decks, which bind no `T` and show none of the deck's chrome, `.tx-apercu`) are told the mode by `postMessage`. The view carries the deck's stylesheets that declare txtheme's custom properties (copied from the projected window), so that it can take its own mode. ⚠ reveal.js forwards the view's keys to the current PREVIEW, never to the projected window. ⚠ The plugin resets its timer on ANY click in its time panel: our buttons sit in a wrapper that stops the click, the reset link alone passing. ⚠ Its timer writes into the FIRST `.hours-value` of that panel: its `.timer` stays before the hidden pacing block.
- **Print** (`?print-pdf`, the shareable PDF mdbooks-presentation prints with headless Chromium): every slide laid out at once in a `.pdf-page`, one page each (`pdf-max-pages-per-slide: 1`); the title and part grounds go on their own page (`!important`: reveal.js paints each page white inline); no element is "current". ⚠ reveal.js counts a slide's pages from its `scrollHeight` two frames after it sets `reveal-print`: `fit` sizes every slide the moment that class appears (a `MutationObserver`), else a dense slide spills onto untitled pages.
- `slide-number: c/t` by default. The editor block (`inst/editor/token-colors.json`) also gives the two named colours the pandoc-span-highlight extension paints a presentation with (`colorCustomizations`).

### 8.6 Tables written in the table dialect: `tableaux.lua`

A table of numbers reaches a page or a deck as a pipe table that its author reads in the editor: tabxplor's `tab_md()` writes it, a teacher retouches it, an AI pastes it. What a pipe table cannot say, four reading rules say, and `tableaux.lua` (a filter of both formats) builds the real table from them:

- italic names on the header line: the column variables, over the modalities of the first body row (an empty row closes the header);
- an italic first column under an empty header, aligned `--:`: the row variables, one `tbody` per name, the name a vertical label as `tab_html()` writes it;
- a bold row label in a table of numbers (or `Ensemble` / `Total`): the reference row, the last one in the foot; the same in the header for the reference column;
- an entirely empty row or column: a rule on its neighbour, never a gap.

The filter also classes a table `tx-chiffres` or `tx-texte` (a caption `: {.texte}` forces it), its numeric cells `n`, resets widths and inline alignments, and sets French number typography. A label opening on `Total` / `Ensemble` ("Total 2000" for a tab_var's group) is a total; a bold label that names no total is a reference, which only the weight shows; a row variable's name never takes either's dress. A column whose cells hold several fields ("100 % (1 890)", an interval, a regression's base estimate) gets each field in a box as wide as the column's widest in that slot (`tx-seg`, `width: Nch`, right-aligned): Pandoc folded the spaces tabxplor aligned the `.md` with, and equal boxes align whatever the glyphs; an interval in brackets is an aside, grey (tabxplor's `g1`) outside a total. The significance stars tabxplor writes bare after a value's span (`[+1,0]{.p2}***`, a regression's) get their own box after the value's, left-aligned (`tx-etoiles`), so that `***` and no star leave the digits in place; they are never coloured. It is **off unless the front matter says `txtheme-tableaux: true`**: mdbooks-presentation sets it for every deck, and a page of formations_stat keeps its tables as written until it asks (two of its pages have an empty row that would become a rule). A table that misses the expected shape keeps its rows; `.questionnaire` and `.tx-reveler` are skipped.

The dialect is defined in mdbooks' `dev/presentation/tableaux.md` (§ 6, with the measures of its false detections); tabxplor produces it (`tab_md()`), mdbooks' `grammar.py` checks it, this filter reads it: the three keep the same rules, and the tests of each hold one side. A fixture written by tabxplor (`tests/testthat/fixtures/dialecte.md`, from its `dev/dialect_fixture.R`) is read by `test-tableaux.R`: the contract between producer and reader.

### 8.7 Figures: an SVG inlined so that its colours follow the mode

A chart drawn by R is a picture with fixed colours, made for white paper. An SVG inlined in the HTML inherits the page's custom properties, where an `<img>` inherits nothing (it sees `prefers-color-scheme` only, never the switch or the deck's `T`). So a chart is drawn once, in the LIGHT literals of the figure roles, and its SVG rewritten literal by literal into `var(--tx-fig-<role>, #literal)`: the literal stays as the fallback of an `<img>`, of Word and of PowerPoint. The palette and its measures are in `dev/figures.md`, the usage in formations_stat's skill `graphiques`.

- **The roles are a stage of `TX_SLOTS`, `figure`**, one custom property each, and `tx_figure_vars(mode)` writes them in every output: the `:root` of each Quarto sheet, both halves of `txtheme-reveal.scss`, both halves of pkgdown's `extra.scss`. A deck redeclares the single series (`slide-fig-serie`, the claret; `diapos.lua` for a named colour), and the figure block skips what a slide slot redeclares, so each property is declared once per block. ⚠ The rewrite goes from a light literal to ONE role: `R/zzz-checks.R` refuses two figure roles sharing a light hex unless they share the dark one too. The single series' light value is the page accent's light value, kept in both modes by the spec verb `light <colour>`.
- **`R/figures.R`**: `theme_tx(support)` (13 pt on a page, at its natural size; 22 pt on a slide, enlarged to the slide's height), the scales (`scale_fill_tx()`, four qualitative hues; `scale_fill_tx_ordinal()`, diverging or sequential), `tx_fig_colour()`, `tx_save_svg()` (SVG + PNG) and `tx_knitr_figures()` (a chunk's figure through svglite and `fig.process`). One rewrite (`tx_svg_rewrite()`) and one map (`tx_fig_map()`): txtheme's roles, then ggplot's neutrals (black, its greys, white), then `tabxplor::tab_plot_vars()`, tabxplor's plot colours, which `tab_css(theme = "auto")` declares per mode. The root gets the mark `class="tx-fig"`; svglite's clip ids are prefixed by the file's name (two charts of one size share them, and a page would clip one by the other). ⚠ svglite writes no fill on a black text, the SVG default: the rewrite gives its `.svglite text` rule the ink. ⚠ `tx_knitr_figures()` sets ONE device: with two (`c("svglite", "ragg_png")`), knitr records the plot on a PostScript null device that knows no DejaVu Sans.
- **`figures.lua`** (both formats, default entry point: it sees an Image inside Quarto's figure float, measured on 1.10) replaces the Image of a marked `.svg` by the SVG as a `RawInline`, prolog removed, with `role="img"` and an `aria-label` from `fig-alt`, `alt` or the caption. The substitution happens in the AST after pandoc has read the Markdown: pandoc never parses the SVG as HTML. Above `txtheme-figure-max-ko` (500 by default) it takes the PNG beside the SVG, on a white card, or warns. An unmarked `.svg` stays an `<img>`. ⚠ Quarto reserialises an inlined SVG (CDATA dropped, `viewBox` written `viewbox`), which the browser's HTML parser reads back: a test never greps those names.
- **The rules**: `svg.tx-fig` at its natural size, never wider than the column (`prose.scss`); on a slide, `svg.tx-fig` at a fixed height, 12em (`reveal.scss`).
- **Word and PowerPoint** take the PNG (mdbooks: `svg_repli` in `presentation-common.lua`, called for docx and pptx only; `prepare()` copies the PNG beside a cited SVG).
- **pkgdown** has no Lua filter: `inst/pkgdown/BS5/assets/txtheme-figures.js`, loaded by the package's `in-header.html` on every site, fetches each `<img>` SVG and puts the marked ones in the page, where they read the `--tx-fig-*` that `extra.scss` declares under `html[data-bs-theme="dark"]`. It needs a SERVED site (`fetch()` refuses `file:`; there the image stays, light). An article opts in with `txtheme::tx_knitr_figures()` in its setup chunk. ⚠ pkgdown sets `fig.ext = "png"` for its articles, so the hook resets it to `NULL`: svglite wrote the SVG into a `.png` that nothing recognised.
- **The plate**: `dev/planche_figures.R` draws four charts, renders a page and a deck (mdbooks-presentation), captures them in both modes and adds the deck's Word, in `~/Documents/presentation_demo/planche_figures_v2.html`.

### 8.8 Citations: `[@clé]` from Zotero, the bibliography generated

The convention is the library's and mdbooks-presentation's: one BBT key on the quotation's line, `— [@bourdieu-1989-noblesse, p. 201-204]`, never a reference typed by hand, and the bibliography made from what the page cites. A name in a sentence stays a `[Pierre Bourdieu]{.ref}` span.

- **`citations.lua`** (html format, after `renvoi.lua`, default slot: measured on Quarto 1.10, the Cites are still there, `when-meta` content is already resolved, and the cross-references it leaves still resolve). A Cite whose id starts with a Quarto cross-reference prefix (`sec-`, `fig-`, `exr-`…) is left to Quarto; `[@clé#ancre]` cites the work.
- **The works**: `mdbooks-presentation csl <clés>` (Zotero through Better BibTeX, else mdbooks' cache), called only when the page cites something, ~3 s; `$TXTHEME_CSL_CMD` replaces it, the metadata `txtheme-references: f.json` replaces both. An unknown key, or one Zotero cannot check and never cached, stops the render.
- **The positions** are the filter's, by `pandoc.utils.citeproc` on synthetic documents (mdbooks' `presentation-citations.lua` method): `note_num = 2 × section + 2`, a section being any Header of level 1 to 5 (`######` is a block's title), so *Ibid.* never crosses a heading (never 0: citeproc reads it as « not in a note »). Two sequences: every citation, and the visible ones alone, without the folded corrections (`webex-solution`), so the text's first mention is full even when a correction cited the work earlier.
- **The output**: a `Span.reference.citation` (blue, bold) with `data-cites`; a rendered citation ending in a period swallows the one typed after it. The bibliography goes into the page's `::: {#refs}`, else under a `## Bibliographie {.unnumbered}` appended at the end; a book gets one per chapter. The page's metadata never carries `bibliography`, `references` or `csl`: Quarto's citeproc would run after the filters and undo the sections.
- **The style**, `csl/brice-cours.csl`: the citation part is mdbooks' `brice-diapos.csl`, kept identical by `test-filters.R` (the first mention takes Zotero's short title, the rest of the reference in full); the bibliography is its own, « Martin, Olivier ([2005] 2020), *Titre*, Malakoff, A. Colin. », every author in sort order, the pages of a chapter or an article. `#refs .csl-entry` gets a hanging indent (`prose.scss`).
- **Slides** are mdbooks-presentation's (its own filter, `brice-diapos.csl`); `txtheme-revealjs` does not carry `citations.lua`.

### 8.9 Annotation class names: a short one to write, the long one read for ever

The prose writes `[passage]{.terr}`; `[passage]{.terrain}` still reads the same, everywhere, for ever. The editor (pandoc-span-highlight) hides the span markup but still wraps lines counting it, so the name new text writes is short: `.prob`, `.res`, `.struct`, `.ref`, `.terr`, `.refl`, `.pert`, `.prec`, `.com` (`.concept`, `.enjeu`, `.non` unchanged; `.stat-prec`, `.stat-pert`).

- **The table** is `TX_ANNOTATIONS` (`R/aaa-palette.R`): each class by its long name, which stays the custom property (`--terrain`), the Word style and the editor's TextMate scope; its short name; its aliases (`.bien`, `.erreur`…); for a `stat-*` class, the class whose look it borrows. `zzz-checks.R` refuses a spelling given to two classes.
- **It is emitted** as `inst/annotations.json` and `_extensions/txtheme/annotations.json`, for readers in four languages. No reader loads it at run time, so that no render depends on finding another repository: each keeps its own list, and its tests compare that list with this file (formations_stat `test-annotations.R`, mdbooks `test_annotation_classes.py`, pandoc-span-highlight `test/classes.test.js`).
- **Why a test in every repository**: a class a reader does not know breaks nothing. The passage renders with no colour, in silence.
- **`annotations.scss`** names every spelling in each selector, by hand; `test-annotations.R` checks the source and both generated stylesheets against the table.
- **What keeps the long name**: an encadré's `couleur="terrain"` (not prose, and the five fixed encadrés are tested on their exact form), and the `.reference` span `citations.lua` writes into the rendered page.

## 9. What deliberately stays outside

- **tabxplor's table colours.** `tab_css()` is the single source for anything inside a `.tabxplor-tab`, in every medium, and it already follows both toolchains' dark hooks ✓. **Rule: txtheme never writes a selector containing `.tabxplor-tab`**, save one: taking its own bold colour back out of a table (`prose.scss`, `reveal.scss`). If a table looks wrong on a themed page, the fix belongs in tabxplor.
- **`webexercises`.** Exercise widgets, their CSS and their JS. The fork stays a thin fork — with the one exception §9.1 defines.
- **Fonts.** `style.css` currently pulls DejaVu from `raw.githubusercontent.com` at page load — a third party in the render path of every course page. `brand.yml`'s `typography.fonts` takes Google or Bunny fonts, or files bundled in the package; either is better, and the choice is worth making explicitly rather than inheriting.

### 9.1 webexercises, on a page with a switch

A course page carries the switch, so the exercise widgets have to follow it — and they are the one part of the stack written for a light page only. `webex.css` (217 lines) is in good shape for this: **seven of its colours are already `:root` variables**, which the theme can redefine under the dark hooks without touching the file at all.

| variable | light (upstream) | what it colours |
|---|---|---|
| `--correct` / `--incorrect` | `#59935B` / `#983E82` | the border of an answered field |
| `--correct_alpha` / `--incorrect_alpha` | `#c0edc2` / `#edaddd` | its fill — **pastels, made for white** |
| `--correct_text` / `--incorrect_text` | `#00D26A` / `#c60800` | the score line under a check button |
| `--highlight` | `#467AAC` | the check button, and the `.exercise` underline |

⚠ **`--highlight` is declared in `webex.css`, and the courses use it for their own `.exercise` class.** A page with the theme but without webexercises therefore loses that underline's colour silently — it falls back to `currentColor`. The theme must declare `--highlight` itself, from the brand's `primary`.

**Four values are literals, and no redefinition can reach them.** They are what actually breaks on a dark page:

| `webex.css` | literal | breaks as |
|---|---|---|
| `.unchecked .webex-incorrect` / `-correct` | `background-color: white !important` | a white field on a dark page |
| `.webex-select, input.webex-solveme, .unchecked … label` | `background-color: white` | the same, for text inputs |
| `.webex-incorrect, … label.webex-incorrect` | `color: black` | black on a dark-mode fill |
| `.webex-correct, … label.webex-correct` | `color: black` | the same |

**The fix was one-word edits in the fork, not override rules in the theme.** A literal became a variable *with the literal as its fallback* — `background-color: var(--webex-field-bg, white)` — so the file behaves **identically** where no theme is loaded, the theme needs no `!important` war against an `!important` rule, and the change is small enough to offer upstream. That refines §9's rule rather than breaking it: **the fork may turn a literal into a variable that keeps the literal as its fallback; it never gains a colour of its own.**

⚠ **The two `color: black` were the exception, and the answer was to delete them.** They became `color: var(--webex-answer-fg, black)` with `--webex-answer-fg: inherit` under the dark hooks — and `inherit` on a custom property that `:root` never declares is the **guaranteed-invalid value**, so `var()` fell straight through to its fallback and every chosen answer stayed black on a dark page. The rules simply do not set a colour now: both fills are tints of the page in either mode, so the page's own ink is the right ink. *A variable is the fix for a literal that must change; it is not the fix for a declaration that should not exist.*

⚠ **`--highlight` moved the other way.** `webex.css` used to *declare* it in `:root`, which beat a theme's own declaration on source order — an extension's CSS is loaded after the theme bundle. It is now *read* with a fallback, `var(--highlight, #467AAC)`, at each of its five use sites and declared nowhere; a page with a theme gets the theme's, a bare page gets the literal. The theme owes it, and provides it.

⚠ **And it changes side with the mode, like `bold` does.** It is the accent of the *exercise chrome* — box borders, check button, the `.exercise` underline — not the accent of the page's links, and the two want different colours on a dark ground: the blue that carries a link recedes there, where the gold is what the eye already reads as emphasis. So the `highlight` slot is the **second** row with a `colour_light`: `gold` on a dark page, `accent` on white. It is no longer `brand.primary` in both modes, and a brand role is the wrong place to say it — a role has one meaning, and this one has two.

**The dark values are the fork's own, on one OKLCH rung** — which is what kept §9's rule intact after all. The four semantic colours keep their hue and their role and change only their lightness: L 0.52 on white, L 0.68–0.70 on a dark ground, chroma at the sRGB ceiling of the hue in each case. That is §7.2's own discipline, applied in another package: a set of colours reads as a family because one number moves and the rest is gamut.

⚠ **A dark value is never a mix with white.** `--incorrect_text` used to be lifted by `color-mix(in srgb, #c60800 55%, white)`, which raises the lightness *and drops the chroma* — 0.211 to 0.131 — so the retry button read as a washed-out pink rather than as a red. Mixing towards white is a shortcut for lightening that costs exactly the thing that makes a semantic colour legible as itself.

The two fills stay **derived**: `--incorrect_alpha: color-mix(in srgb, var(--incorrect) 22%, transparent)`, because a fill on a dark page reads as a **tint of the page** and not as a colour of its own. No new colour is introduced, and webexercises works on a dark page with no theme at all.

---

## 10. Seeing it — one element, both modes

Everything above decides a colour by arithmetic. `screenshot()` (`R/capture.R`) is the other half: it opens a rendered page in a headless Chromium and writes a PNG of **one element**, once per mode — the browser's "screenshot node", not a picture of a window. A judgement about a verdict colour, a focus ring or a table's width is then made on the page, and §7.2's ladders are checked rather than trusted.

**Why here.** The mode is this package's business — `body.quarto-dark` on a Quarto page, `data-bs-theme` on a pkgdown one, `prefers-color-scheme` under both — so the one file that has to know all three conventions belongs beside them. It serves every consumer: a course page, a pkgdown site, `dev/preview_theme.html`. `chromote` is a `Suggests`; nothing runs unless the function is called, and §4's install-in-seconds arithmetic is untouched.

**`measure_contrast()` (`R/measure.R`) is its measuring twin.** Same session, same mode forcing, same actions; instead of an image it reads the text colour and the ground of the first match **as painted** and hands them to `contrast()` and `apca()`. A computed style is no hex — a band is `color-mix(in oklch, …)`, a nested box a translucent grey over another — so each colour is painted on a 1 × 1 canvas and read back as sRGB, and the ground is composited down the ancestor chain. ⚠ Only `background-color` is seen: an image, a gradient, an inset `box-shadow` or an `opacity` is not.

**`measure_overflow()` (same file) measures a width instead.** It lists the matches of a selector — by default `.tx-scrollbox`, the box tabxplor wraps every html table in — whose content is wider than the box (`scrollWidth - clientWidth`), at a 1400 px window, where the text column is at its widest: a table listed there scrolls for every reader. Quarto keeps no chunk label in the html, so each row is located by its nearest exercise, section or id and the title found there. One mode only: a width does not change with the colours. A selector that matches nothing stops, as in the two others.

**Four things it refuses to do quietly**, because each would return a believable picture of the wrong thing: a selector that matches nothing stops; a selector all of whose matches an ancestor **clips away** stops, naming the clip and how to open it; a page that ends up in the mode that was *not* asked for stops, after one attempt at Quarto's own `quartoToggleColorScheme()`; and a `click:` or a `fill:` action whose selector matches nothing stops rather than doing nothing.

**The mode is stored as well as emulated.** `prefers-color-scheme` is emulated, `txtheme.scheme` wiped, and pkgdown's own key `theme` SET to the mode asked, as a reader's click would: a site may seed it (tabxplor's opens light whatever the system says), and the browser profile outlives a session, so a light shot taken first would otherwise pin the dark one to light.

**Four facts about the browser, all measured on Chromium 151.**

- ⚠ **The page must be driven after `load`, never after `DOMContentLoaded`.** §8.2 already says the switch is created in Quarto's own `DOMContentLoaded` handler and that `load` is the pass that cannot be too early; the same holds for everything a filter's javascript adds. Before `load` those nodes do not exist, and a capture of them is a capture of nothing.
- ⚠ **`chromote::ChromoteSession$screenshot(selector=)` cannot be used, and the reason is worth writing down.** It clamps the clip to the box of `html`, which on a Quarto page is only as tall as the viewport; an element below the fold therefore gets a clip of *negative* height, on which Chromium never answers at all — and chromote turns that timeout into a `warning()` and an empty file. `R/capture.R` measures the union in the page itself and clamps to `documentElement.scrollHeight`, which is the real bound, then calls `Page.captureScreenshot` with `captureBeyondViewport`.
- ⚠ **A border box says where an element is laid out, not where it is painted, and the shot needs the second.** A closed webexercises solution is `height: 68px; overflow-y: hidden`: the table inside still lays out at its full height and reports a box three hundred pixels further down, over content the page paints instead. The clip was then honoured exactly and the image was sharp, correctly sized, and of the neighbours — the one failure mode nothing in the printed line could reveal. So the box is the border box **cut down by the padding box of every ancestor whose `overflow` is not `visible`**, and a match left with no surface is dropped; when every match is, the call stops and says which. `Element.checkVisibility()` does *not* answer this question: it ignores ancestor overflow and returns `true`.
- ⚠ **The clip is in document coordinates, and scrolling cannot move it.** Blink adds the current scroll offset straight back in `DevToolsEmulator::ForceViewport()`, so a `scrollIntoView` before the shot cancels itself out exactly. Puppeteer and Playwright both send document coordinates for the same reason. Depth is not the problem it looks like: an element at y = 47 000 on a 48 000 px page is captured correctly, and so is a single 799 × 47 478 px shot.
- ⚠ **A very large shot is refused by the browser, not by a constant that could be checked first.** The limit is on total pixels and not on either side: 799 × 47 478 and 1 598 × 94 956 both succeed, 131 080 × 100 succeeds, and 3 196 × 189 912 fails with `-32000 Unable to capture screenshot`. The refusal is therefore caught and translated into the size that was asked for, rather than predicted.

**The default is `scale = 1`, and that is measured too.** A whole exercise at 1× is legible and costs ~350 tokens to read; the same at 2× costs ~1300 and adds nothing a reader of prose needs. `2` is for judging a colour or a hairline. Above that nothing is gained: a content-column element then passes the 1568 px at which an image is shrunk again anyway. Each written file is announced with its pixel size and that cost, so the choice is made on a number rather than on a habit.

⚠ **The cost alone would mislead, so the READ size is printed beside it.** A selector matching every table on a course page gives their bounding box — 1079 × 30033 px — which shrinks to a 56 px-wide strip and is charged 118 tokens. Cheap, and unreadable. The line therefore reads `1079 x 30033 px -> 56 x 1568 read ~118 tokens -- 31 nodes, bounding box ; shrunk to 5 %`, and only that middle term says what went wrong.

---

## Appendix A — verified facts

Read 2026-09-23 in RStudio's source (`rstudio/rstudio`, main): `SessionThemes.cpp` reads the name with `rs-theme-name\s*:\s*([^\*]+?)\s*(?:\*|$)` and takes a missing or invalid `rs-theme-is-dark` as light; `r_highlight_rules.js` emits `identifier` for every R name (argument names included), `identifier.support.function` for a call and `punctuation.keyword.operator` for a comma only under `highlight_r_function_calls`, one `keyword.operator` for every operator, and `keyword` for `library(`, `source(` and ten other calls; `themeStyles.css` sets the rainbow defaults on `.editor_dark .ace_paren_color_N`; `rstudioapi::convertTheme()` stops without `xml2`.

Measured 2026-09-23 against a live RStudio Server 2026.09.0+174 (`rocker/rstudio:4.6.1`), by `formations_stat/dev/tools/verifier_rstudio.R`: `rstudioapi::addTheme(apply = TRUE, force = TRUE)` installs and applies the `.rstheme` with no other package; the whole UI turns dark and the editor ground is `#1f1f1f` ✓; on a 15-line script, every word paints the page's colour ✓ except the deviations of §5.2 — argument names and their `=`, `library` / `source`, brackets in pair colours, grey commas ✓; the rainbow parentheses show the theme's colours, not RStudio's defaults ✓.

Measured 2026-09-01, for section 10's second pass: Chromium 151.0.7922.173, chromote 0.5.1, on the rendered course pages of `formations_stat`. Hiding the scrollbar does **not** relayout these pages — `documentElement.clientWidth` stays 1265 whether `Emulation.setScrollbarsHidden` is on or off, and a viewport widened by the missing 15 px moves no element by a single pixel: the content column is fixed-width. It is set before the page is laid out all the same, so that measure and capture can never see two different pages.

Measured 2026-08-27 and 2026-08-28: pkgdown 2.2.1, bslib 0.11.0, sass 0.4.10 (libsass), Quarto 1.10.18 (Positron-bundled), rmarkdown, R 4.6.1.

- **pkgdown reads a theme from a package as a RULES layer** — `pkgdown:::bs_theme_rules()` returns `pkgdown.scss` → `template.theme` → the package's `extra.scss` → the site's own, and `pkgdown:::bs_theme()` appends them all with `bslib::bs_add_rules()`. `template.theme-dark` is wrapped in `[data-bs-theme="dark"] { … }` and appended *after* all of them, so only an extra element in a selector out-specifies it.
- **The chrome survives being a rules layer** — the compiled site CSS carries `--bs-body-color-rgb: 205,203,188` (not Bootstrap's stock `222,226,230`), `rgba(205,203,188,0.75)`, the six heading rules and 30 scoped token rules.
- **Bootstrap 5.3.8 emits 52 custom properties** inside `[data-bs-theme="dark"]`, plus `color-scheme`. `a { color: rgba(var(--bs-link-color-rgb), var(--bs-link-opacity, 1)) }` — the hex alone reaches nothing.
- **`@extend` gives the ladder its utility twins for free** — Bootstrap's `.h1 { @extend h1 }` makes `html[data-bs-theme="dark"] h1` compile to `html[…] h1, html[…] .h1`.
- **pkgdown copies the package's assets and searches templates in order** — `copy_assets()` copies `inst/pkgdown/BS5/assets/*` to the site root; `template_candidates()` searches the site's own `pkgdown/templates/`, then the package's, then pkgdown's.
- **`template: params:` reaches a template as `{{#yaml}}`** — `pkgdown:::data_template()` sets `out$yaml <- config_pluck(pkg, "template.params")`.
- **⚠ libsass cannot compile CSS `min()` with mixed units** — `min(80vh, 34rem)` aborts the whole site build with *"Internal Error: Incompatible units"*. Uppercase `MIN(...)` matches no Sass function and is passed through; pkgdown's own `pkgdown.scss` writes `MAX(100%, 20rem)` for the same reason.
- **Quarto compiles a whole separate stylesheet per mode and swaps them** — it does *not* set `data-bs-theme`, so the `[data-bs-theme=dark]` block inside its dark sheet is inert and `:root` is what applies. Setting `$body-color` there yields `--bs-body-color-rgb: 205, 203, 188` correctly: **the `-rgb` trap is pkgdown's alone.**
- **Quarto auto-discovers `_brand.yml` at a project root** with no `brand:` key anywhere; its palette reaches both stylesheets as `--brand-<name>` custom properties.
- **⚠ A `color.palette` entry named after a brand role is promoted to that role, in both modes** — a palette key `link: "#61afef"` set `--bs-link-color` on the *light* stylesheet. Renaming it to `accent` restored Bootstrap's `#0d6efd`.
- **A brand role that names only one mode is correctly ignored in the other** — `background: {dark: page}` leaves the light stylesheet on `#ffffff`.
- **`brand:` under `format: html:` is ignored** — the same document with `brand:` nested produced two byte-identical stylesheets carrying none of the brand colours.
- **An extension cannot set `brand:` for its consumer** — that key is resolved from project/document metadata, not from a format's render defaults.
- **Quarto takes a light/dark code theme** — `syntax-highlighting: {light:, dark:}` produced two `quarto-syntax-highlighting*.css`, linked as `quarto-color-scheme` and `quarto-color-scheme quarto-color-alternate`.
- **rmarkdown takes a `.theme` file path in `highlight:`** — `highlight: !expr txtheme::txtheme_file("highlight/txtheme-dark.theme")` put the token colours in the rendered HTML.
- **The two code-theme formats share one vocabulary** — a pandoc `.theme` has 31 `text-styles`; pkgdown's `.scss` files carry the same 31 as two-letter classes. A `_comments` key is accepted (pandoc's own `a11y-dark` carries one).
- **tabxplor already follows both** — `tx_dark_hooks` (`R/tab-css.R`) contains `[data-bs-theme=dark]` *and* `body.quarto-dark`.
- **⚠ Quarto's code background comes from `$code-block-bg` / `$code-bg`, and its default is mode-blind** — `$code-block-bg: true !default` resolves to `quarto-color.adjust($progress-bg, $alpha: -0.35)`, i.e. `$gray-200` at 65 %, compiled into `div.sourceCode` identically in both bundles. `pre.sourceCode` is set transparent beside it, so a theme's own `pre` rule reaches output blocks only. Inline code is `p code:not(.sourceCode)` at (0,1,2), from `$code-bg` — and only when `$code-bg` is *not* left at `$gray-100`.
- **Quarto floats its colour-scheme switch from an after-body script** — `quarto-html-after-body.ejs` appends `<a class="top-right quarto-color-scheme-toggle"><i class="bi"></i></a>` to `<body>` *only if none exists*, then calls `setColorSchemeToggle()`. Moving that node keeps every behaviour; `.top-right` carries (0,3,2) glyph rules that no `css:` layer can beat.
- **`#quarto-margin-sidebar` is `position: sticky; top: 0` with `overflow-y: auto`** — the table-of-contents column follows the reader, and its own content scrolls inside it.
- **A format extension may contribute `include-after-body`** — the file ships with the format and a consuming document says nothing.
- **⚠ `light-switch: true` is silently load-bearing** — `pkgdown:::bs_theme()` only appends the dark block `if (uses_lightswitch(pkg))`, and every txtheme rule is scoped under `html[data-bs-theme="dark"]`. Forgetting the switch means the theme never matches anything, with no error. Nothing in the generator can check a consumer's YAML, which is why it is a README line and a banner comment.

## Appendix B — what is left of the courses' `style.css`

`~/github/formations_stat/style.css` is 769 lines, of which **about 80 are live CSS**: the rest is commented-out experiments (three TOC layouts, an xaringanExtra clipboard button, and one whole duplicated block at the end). `resources/tab.css` is 76 lines and **entirely** old table styling.

**Discarded without asking**, because something else now owns it:

- everything matching `.lightable-classic` and `.popover`, in both files — kableExtra's table skin and tabxplor's old tooltip. `tab_css()` has owned all of it since tabxplor 2.0.0, and kableExtra was dropped from the package entirely.
- everything matching `.webex-*`, `textarea`, and the three `--show_answers` / `--try_again` / `--welldone` strings — webexercises' own, and §9.1 is where they are dealt with.
- every commented-out block.

⚠ **`--border-color` is used and never defined** (`resources/tab.css`, the `.lightable-classic` border rules). A `var()` that resolves to nothing makes the whole declaration invalid, so those borders have never been drawn. Nothing to port; worth knowing before anyone "restores" it.

**The candidates — all decided.** 1, 2, 4, 5, 6, 8, 9 and 10 are `inst/prose/prose.scss`; 3 and 7 were dropped, for the reasons the file's own header states. What follows is why each was worth a sentence.

| # | element | what it does | note |
|---|---|---|---|
| 1 | **DejaVu Sans / Sans Condensed** (4 `@font-face`) | the course typeface | keep the face, change the delivery |
| 2 | **heading family + bold** | `DejaVu Sans`, bold, `!important` | drop `!important`; brand `typography.headings` |
| 3 | **heading spacing ladder** | `padding-top`: h1 10, h2 **150**, h3 40, h4 20px | a scroll-anchor hack — see below |
| 4 | **heading scale** | h4 underlined, h5 16px, h6 14px italic | a real voice, cheap to keep |
| 5 | **tight paragraph rhythm** | `p` 8px/2px, `ul p` 0 | what makes a dense course page readable |
| 6 | **`.compact-list`** | tighter still, opt-in per list | keep as is |
| 7 | **`.column-display`** | a flex row of columns | Quarto has `:::{.columns}` natively |
| 8 | **`.footnote`** | 80 %, tight leading | keep as is |
| 9 | **`.exercise span`** | underlined term, 3px | needs `--highlight` (§9.1) |
| 10 | **code wrapping trio** | `pre {word-break: normal}`, `white-space: inherit` on code | check the intent first |

Four of them deserve a sentence before they are chosen:

- **#1 fonts — kept, and delivered.** Worth keeping for a reason beyond taste: `tab_css()` asks for *DejaVu Sans Condensed* for table text, so the course typeface and the tables' agree. Neither Google nor Bunny serves DejaVu, and a CDN would not help a student reading offline, so the five faces are subset and base64'd into the prose stylesheet: 3.3 MB of TrueType becomes 112 kB, about 0.15 MB once inlined in a page that already weighs five.
- **#3 heading spacing.** `h2 { padding-top: 150px }` is not typography, it is a scroll offset for a fixed header — and it also pushes 150 px of blank into every printed page. Quarto handles anchor offsets itself; if the intent survives the move, `scroll-margin-top` is the property that means it.
- **#7 columns — dropped, the documents ported.** Quarto's own `::: {layout-ncol=2}` does this with layout attributes and degrades on a phone. Nine blocks were rewritten; keeping an alias as well as the native form was the one option worth refusing.
- **#10 code wrapping — kept, both halves.** `pre { word-break: normal; word-wrap: normal }` stops a code BLOCK breaking mid-token, which is what pkgdown and tabxplor already do; `p code { white-space: inherit }` is the opposite bet for INLINE code, and it is the right one — a function name in the middle of a sentence must not push the paragraph into a horizontal scrollbar.
