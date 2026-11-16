# Les figures en clair et en sombre

Une diapo se projette en clair ou en sombre, et la touche `T` bascule le deck en séance ; une page de séance a son interrupteur. Une figure doit se lire sur les deux fonds et suivre la bascule. Une image aux couleurs fixes ne le peut pas : ses axes et son texte, faits pour un fond blanc, disparaissent sur un fond sombre. Ce document dit le mécanisme retenu et sa palette ; l'architecture est dans `design.md` § 8.7, l'usage dans le skill `graphiques` de formations_stat. La planche `~/Documents/presentation_demo/planche_figures_v2.html` (script : `dev/planche_figures.R`) montre une page, un deck et le Word du deck, dans les deux modes.

## Le mécanisme : un SVG inliné à variables

- **En `<img>`**, un SVG est un document isolé. Il ne voit ni les variables CSS de la page ni son `data-theme` ; seulement `prefers-color-scheme`, le réglage du système, qui n'est ni l'interrupteur ni la touche `T`.
- **Inliné dans le HTML**, un SVG hérite des propriétés CSS de la page. Une couleur écrite `fill: var(--tx-fig-encre, #34332C)` prend la valeur du mode courant, et sa valeur de repli partout ailleurs. C'est le mécanisme du logo des diapos (`diapos.lua`).
- **On dessine en clair, une fois.** `tx_save_svg()` (ou un chunk sous `tx_knitr_figures()`) écrit le SVG avec svglite, réécrit chaque littéral de la palette en sa propriété, marque la racine `class="tx-fig"` et, pour `tx_save_svg()`, écrit `x.png` à côté. Le filtre `figures.lua` inline un SVG marqué, dans les deux formats.
- **Word et PowerPoint prennent le PNG** (mdbooks, `svg_repli`) : pandoc ne convertit pas un SVG ici (ni `rsvg-convert`, ni `cairosvg`), et Word ne lirait pas `var()`.
- **Sur un site pkgdown**, qui n'a pas de filtre, le script `txtheme-figures.js` (chargé par le gabarit de txtheme) récupère chaque image SVG et met les marquées dans la page ; il faut un site servi en http. Un article l'active par `txtheme::tx_knitr_figures()` dans son chunk de démarrage : c'est le cas des deux articles français de tabxplor.
- **Écartées** : une image neutre (texte gris, moins contrasté dans les deux modes), deux images par figure (deux fichiers à tenir ensemble), l'inversion CSS (`filter: invert(1) hue-rotate(180deg)`, qui change les couleurs des données).

## La palette

Chaque rôle a une valeur claire et une valeur sombre, comme les créneaux de `TX_PALETTE` (`emit = "figure"` dans `TX_SLOTS`) ; elles sont déclarées dans les deux feuilles des pages, dans le thème des diapos et dans la couche pkgdown.

| Rôle | Propriété | Ce qu'il peint |
| --- | --- | --- |
| encre | `--tx-fig-encre` | texte, axes ; l'encre de la page |
| grille | `--tx-fig-grille` | le quadrillage, une encre presque effacée |
| fond | `--tx-fig-fond` | le fond de la page : l'écart entre deux segments empilés |
| neutre | `--tx-fig-neutre` | « les autres », un total, une référence |
| série | `--tx-fig-serie` | une série seule |
| qualitatives | `--tx-fig-bleu`, `-orange`, `-violet`, `-vert` | quatre catégories, dans cet ordre |
| divergente | `--tx-fig-div-m4` … `-div-0` … `-div-p4` | une réponse ordonnée à deux pôles |
| séquentielle | `--tx-fig-seq-1` … `-seq-5` | une réponse ordonnée dans un seul sens |

- **La série unique** prend la couleur principale du support, **à sa valeur claire dans les deux modes** : le bleu de la page (`#1B7EC2`) sur une page, la couleur du deck dans un deck (le bordeaux `#A10E2F` par défaut, créneau `slide-fig-serie` ; une couleur nommée par `presentation.couleur`, écrite par `diapos.lua`). Le littéral que R dessine est `getOption("txtheme.serie")`, un nom de `TX_PRESETS` ou un hex : un deck pose `options(txtheme.serie = "ube")`, et son SVG de repli et son PNG de Word ont la couleur de l'écran.
- **Les qualitatives** sont les familles de teintes des `fig-*`, à des luminosités échelonnées, une valeur par mode. Les cinq `fig-*` sont toutes à L 0,66 : orange et rouge s'y confondent (ΔE 2,6 en deutéranopie, 9,3 en vision normale), bleu et violet aussi (3,2). Échelonnées (l'orange le plus clair, le violet le plus foncé, dans les deux modes : une barre garde son rang quand le mode bascule), les quatre se séparent à ΔE 14,8 en clair et 13,0 en sombre sur toutes les paires (`validate_palette.js` du skill `dataviz`). L'orange clair fait 2,2:1 sur blanc : une figure de plusieurs séries porte toujours une légende. Au-delà de quatre, l'échelle s'arrête : regrouper en « Autres ». Les spans `{.fig-*}` du texte gardent leurs valeurs.
- **La divergente** prend **les teintes** des crans de tabxplor, cran pour cran, par mode (`p` au-dessus, du cyan au bleu-violet ; `m` en dessous, de l'ambre au rouge) et sa propre luminosité : en clair plus foncée vers les extrêmes, en sombre plus lumineuse. Les rampes de texte de tabxplor ont, en sombre, une luminosité plate (p : 0,65 / 0,69 / 0,73 / 0,69), illisible comme un ordre. Quatre pas de chaque côté et un centre gris proche du fond ; pas voisins à ΔE ≥ 9,8 dans les deux modes. Un niveau seul de chaque côté prend le cran 3, deux les crans 2 et 4, trois les crans 2 à 4.
- **La séquentielle** suit la même règle sur une seule teinte, celle de `p3`.
- **Les neutres de ggplot** (`#000000`, `#333333`, `#4D4D4D` → encre ; `#EBEBEB` → grille ; `#FFFFFF` → fond) sont réécrits aussi : un graphique resté en `theme_minimal()` reste lisible en sombre. Un texte noir n'a pas de `fill` chez svglite : la règle `.svglite text` de son bloc `<style>` reçoit l'encre.
- **Les couleurs de tabxplor** (`forest_plot()`, `reg_check_plots()`) ont leurs propres propriétés, déclarées par `tab_css(theme = "auto")` et lues par `tabxplor::tab_plot_vars()` : un `forest_plot()` enregistré par `tx_save_svg()` bascule avec les cases des tableaux, à leurs couleurs.

## Les normes par type de graphique

Elles vivent dans le skill `graphiques` de formations_stat : barres, barres groupées, barres empilées à 100 %, points et intervalles, histogramme, nuage ; jamais de camembert ; le pied `Lecture :`, `Champ :`, `Source :` sous la figure ; un texte alternatif qui dit le constat.

## Décisions (l'utilisateur, 2026-11-11)

| Question | Décision |
| --- | --- |
| La voie | A : SVG inliné à variables ; PNG de repli pour Word et PowerPoint |
| Une série unique | La couleur principale du support, sa valeur claire aussi en sombre : bordeaux du deck, bleu de la page |
| Les qualitatives | Les familles `fig-*`, luminosités échelonnées (ni les crans de tabxplor, porteurs d'un sens, ni les couleurs d'annotation) |
| L'échelle divergente | Bleu ↔ rouge, les teintes de tabxplor (au-dessus / en dessous) |
| Les fonctions | txtheme : `theme_tx()`, `scale_fill_tx()`, `scale_fill_tx_ordinal()`, `tx_fig_colour()`, `tx_save_svg()`, `tx_knitr_figures()` ; le filtre `figures.lua` ; les créneaux `--tx-fig-*` |
| Les figures de chunk | SVG inliné automatique dans les séances (`R/setup.R` de formations_stat), pas dans les livres |
| `forest_plot()` | Suit le mode : tabxplor déclare ses couleurs en propriétés |
| La norme | Un skill `graphiques` dans formations_stat, pointé depuis le skill presentation de mdbooks |

## Propositions pour plus tard

- **ggfacto** pourrait prendre les rôles de txtheme (encre, grille, qualitatives) à la place de ses couleurs Material, et ses nuages suivre le mode.
- **Le livre d'AGD** passerait aux figures de chunk SVG quand on le reprendra ; ses nuages denses gardent `#| dev: ragg_png`.
- **Les structures de L3** (`rpv_graphique()`) : palette séquentielle et barres horizontales, à juger à la refonte de 2027 (commentaires HTML dans `L3S1_04.qmd` et `_village_sujet.qmd`).
- **Les moustaches de `forest_plot()`** sont tracées sous le carré de l'estimation, dont la surface croît avec l'effectif : sur un grand échantillon, l'intervalle étroit disparaît dessous. Tracer la moustache par-dessus le carré, ou borner le carré à la largeur de l'intervalle, la rendrait toujours visible (tabxplor, `R/plots.R`).
- **`forest_plot()` en diapo** : ses étiquettes d'intervalle et sa légende sont dimensionnées pour une page ; un argument de taille, ou `theme_tx("diapo")` lu par tabxplor, les rendrait lisibles à 8 × 4,5 pouces.
