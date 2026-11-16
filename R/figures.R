# PURPOSE: ggplot figures that follow a page's or a deck's light/dark mode -- the theme, the scales,
#   the SVG writer and the knitr hook.
# ROLE: a chart is drawn in the LIGHT literals of the `figure` roles (TX_SLOTS, R/aaa-palette.R), then
#   its SVG is rewritten literal by literal into `var(--tx-fig-<role>, #literal)` and marked
#   `class="tx-fig"`; figures.lua inlines a marked SVG, where it inherits the page's custom
#   properties (an <img> inherits none). The literal stays as the fallback: an <img>, Word and
#   PowerPoint (the PNG written beside) all show the light half.
# KEY CONSTRAINTS:
#   - ONE rewrite for tx_save_svg() and knitr chunks (tx_svg_rewrite()), and one map (tx_fig_map()):
#     txtheme's roles first, then ggplot's own neutrals, then tabxplor's plot colours.
#   - A light literal names ONE role (checked at load, R/zzz-checks.R). The single series is the
#     exception that proves it: its literal is an OPTION (`txtheme.serie`), so a deck's figures are
#     drawn, fall back and print in the deck's colour.
#   - ggplot2, svglite, ragg and knitr are Suggests: every entry point checks.
# See: dev/figures.md (the decisions), dev/design.md section 8.7.

.tx_need <- function(pkgs, what) {
  miss <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
  if (length(miss))
    stop("txtheme: ", what, " needs ", paste(miss, collapse = ", "), " (install.packages())", call. = FALSE)
  invisible(TRUE)
}

# The order the qualitative hues are handed out in, and the steps a scale picks for n levels.
TX_FIG_QUALI <- c("bleu", "orange", "violet", "vert")
# DESIGN: a diverging scale with k levels on a side takes the STRONGER steps first: the weakest
#   (L 0.80 in light mode) is kept for scales that need all four, because beside the centre it is the
#   pair the eye separates least.
TX_FIG_DIV_STEPS <- list(3L, c(2L, 4L), c(2L, 3L, 4L), 1:4)

# The light (or dark) value of every figure role, named by role ("encre", "div-p3", "seq-2"...).
tx_fig_roles <- function(mode = "light") {
  fig <- tx_where(TX_SLOTS, "emit", "figure")
  out <- toupper(vapply(fig, tx_value, character(1), mode = mode))
  names(out) <- sub("^figure-", "", names(fig))
  if (identical(mode, "light")) out[["serie"]] <- tx_serie_literal()
  out
}

# The single series' literal: `options(txtheme.serie =)` -- a deck preset's name (TX_PRESETS: its
# light colour) or a hex -- else the page's blue.
tx_serie_literal <- function() {
  o <- getOption("txtheme.serie")
  if (is.null(o)) return(toupper(tx_value(TX_SLOTS[["figure-serie"]], "light")))
  if (o %in% names(TX_PRESETS)) return(toupper(tx_hex(TX_PRESETS[[o]]$clair, "light")))
  if (grepl("^#[0-9A-Fa-f]{6}$", o)) return(toupper(o))
  stop("txtheme: option txtheme.serie must be a preset (", paste(names(TX_PRESETS), collapse = ", "),
       ") or a #RRGGBB hex, not '", o, "'", call. = FALSE)
}

#' The colour of a figure role
#'
#' The literal a chart is drawn with for one role of txtheme's figure palette. Drawn in it, a mark
#' follows the page's or the deck's mode once the chart is saved by [tx_save_svg()] (or by a knitr
#' chunk under [tx_knitr_figures()]).
#'
#' @param role One or more roles: `"encre"` (text, axes), `"grille"`, `"fond"` (the ground: the gap
#'   between stacked segments), `"neutre"` (the others, a reference), `"serie"` (a single series),
#'   the qualitative `"bleu"`, `"orange"`, `"violet"`, `"vert"`, the diverging `"div-m4"` ...
#'   `"div-0"` ... `"div-p4"` and the sequential `"seq-1"` ... `"seq-5"`.
#' @param mode `"light"` (the literal to draw with) or `"dark"` (what the role becomes on a dark page).
#' @return A named character vector of `#RRGGBB` hexes.
#' @examples
#' tx_fig_colour(c("serie", "encre"))
#' @export
tx_fig_colour <- function(role, mode = c("light", "dark")) {
  mode <- match.arg(mode)
  all <- tx_fig_roles(mode)
  bad <- setdiff(role, names(all))
  if (length(bad))
    stop("txtheme: no figure role ", paste0("'", bad, "'", collapse = ", "), "; the roles are ",
         paste(names(all), collapse = ", "), call. = FALSE)
  all[role]
}

#' A ggplot theme in txtheme's figure palette
#'
#' Minimal and transparent: text and axes in the ink, the major grid of one axis, the legend on top
#' with no title. Every colour is a literal of txtheme's figure roles, so a chart saved by
#' [tx_save_svg()] follows the mode it is shown in. Bars, areas and boxes default to the single
#' series' colour, lines and text to the ink.
#'
#' @param support `"page"` (a course page: the text at the page's size when the figure is shown at
#'   its natural size) or `"diapo"` (a slide, where the figure is enlarged to the slide's height).
#' @param base_size Base font size in points; `NULL` takes the support's (13 on a page, 22 on a slide).
#' @param base_family The typeface: DejaVu Sans, the pages' and the decks' own.
#' @param grid Which major grid lines to draw: `"x"` (vertical lines, for horizontal bars), `"y"`,
#'   `"both"` or `"none"`.
#' @param legend Where the legend goes: `"top"`, `"bottom"`, `"right"` or `"none"`.
#' @return A ggplot2 theme.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   ggplot2::ggplot(mtcars, ggplot2::aes(mpg, factor(cyl))) + ggplot2::geom_col() + theme_tx()
#' }
#' @export
theme_tx <- function(support = c("page", "diapo"), base_size = NULL, base_family = "DejaVu Sans",
                     grid = c("x", "y", "both", "none"), legend = c("top", "bottom", "right", "none")) {
  .tx_need("ggplot2", "theme_tx()")
  support <- match.arg(support); grid <- match.arg(grid); legend <- match.arg(legend)
  base_size <- base_size %||% c(page = 13, diapo = 22)[[support]]
  col <- tx_fig_roles("light")
  el_grid <- ggplot2::element_line(colour = col[["grille"]], linewidth = 0.5)
  ggplot2::theme_minimal(base_size = base_size, base_family = base_family,
                         ink = col[["encre"]], paper = col[["fond"]], accent = col[["serie"]]) +
    ggplot2::theme(
      text = ggplot2::element_text(colour = col[["encre"]]),
      axis.text = ggplot2::element_text(colour = col[["encre"]]),
      axis.title = ggplot2::element_text(colour = col[["encre"]]),
      strip.text = ggplot2::element_text(colour = col[["encre"]], face = "bold", hjust = 0),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.x = if (grid %in% c("x", "both")) el_grid else ggplot2::element_blank(),
      panel.grid.major.y = if (grid %in% c("y", "both")) el_grid else ggplot2::element_blank(),
      axis.ticks = ggplot2::element_blank(),
      # DESIGN: no ground anywhere -- the page's or the slide's shows through, which is what lets one
      #   file serve both modes.
      plot.background = ggplot2::element_blank(), panel.background = ggplot2::element_blank(),
      legend.background = ggplot2::element_blank(), legend.key = ggplot2::element_blank(),
      legend.position = legend, legend.justification = "left", legend.title = ggplot2::element_blank(),
      legend.text = ggplot2::element_text(colour = col[["encre"]]),
      plot.title.position = "plot", plot.caption.position = "plot",
      # DESIGN: room on the right for half the last axis label ("100 %"), which ggplot centres on its
      #   break and lets spill past the default 5.5 pt margin -- cut off at 22 pt.
      plot.margin = ggplot2::margin(0.4 * base_size, 1.4 * base_size, 0.4 * base_size, 0.4 * base_size),
      geom = ggplot2::element_geom(ink = col[["encre"]], paper = col[["fond"]],
                                   accent = col[["serie"]], fill = col[["serie"]]),
      palette.fill.discrete = function(n) tx_fig_quali(n),
      palette.colour.discrete = function(n) tx_fig_quali(n))
}

tx_fig_quali <- function(n) {
  if (n > length(TX_FIG_QUALI))
    stop("txtheme: ", n, " categories for ", length(TX_FIG_QUALI), " qualitative colours -- ",
         "group the smallest into \"Autres\" (neutral: tx_fig_colour(\"neutre\")), or draw small multiples",
         call. = FALSE)
  unname(tx_fig_colour(TX_FIG_QUALI[seq_len(n)]))
}

#' Qualitative colour scales in txtheme's figure palette
#'
#' Up to four categories, in a fixed order -- blue, orange, violet, green --, staggered in lightness
#' so that every pair stays apart for a colour-blind reader, in both modes. Beyond four, the scale
#' stops: group the smallest categories into "Autres".
#'
#' @param ... Passed to [ggplot2::discrete_scale()] (`name`, `labels`, `breaks`, ...).
#' @param aesthetics The aesthetics the scale serves.
#' @return A ggplot2 scale.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   ggplot2::ggplot(mtcars, ggplot2::aes(factor(gear), fill = factor(cyl))) +
#'     ggplot2::geom_bar(position = "dodge") + scale_fill_tx() + theme_tx(grid = "y")
#' }
#' @export
scale_fill_tx <- function(..., aesthetics = "fill") {
  .tx_need("ggplot2", "scale_fill_tx()")
  ggplot2::discrete_scale(aesthetics, palette = tx_fig_quali,
                          na.value = unname(tx_fig_colour("neutre")), ...)
}

#' @rdname scale_fill_tx
#' @export
scale_colour_tx <- function(..., aesthetics = "colour") scale_fill_tx(..., aesthetics = aesthetics)

#' @rdname scale_fill_tx
#' @export
scale_color_tx <- scale_colour_tx

# The roles an ordinal scale hands out for n levels.
tx_fig_ordinal_roles <- function(n, type = c("diverging", "sequential"), reverse = FALSE) {
  type <- match.arg(type)
  if (type == "sequential") {
    if (n > 5L) stop("txtheme: a sequential scale has 5 steps, not ", n, " -- group levels", call. = FALSE)
    roles <- paste0("seq-", unique(round(seq(1, 5, length.out = n))))
    if (n == 1L) roles <- "seq-4"
  } else {
    k <- n %/% 2L
    if (k > 4L) stop("txtheme: a diverging scale has 4 steps a side, not ", k, " -- group levels",
                     call. = FALSE)
    side <- if (k) TX_FIG_DIV_STEPS[[k]] else integer(0)
    # WARNING: paste0("div-m", integer(0)) is "div-m", not nothing: a side with no step is skipped.
    roles <- c(if (k) paste0("div-m", rev(side)), if (n %% 2L) "div-0", if (k) paste0("div-p", side))
  }
  if (reverse) rev(roles) else roles
}

#' Ordinal colour scales in txtheme's figure palette
#'
#' For an ordered answer. **Diverging** (bipolar: disagree ... agree, less ... more): tabxplor's two
#' sides, the warm one below and the cool one above, with a neutral grey in the middle when the
#' number of levels is odd; the first levels take the warm side unless `reverse = TRUE`.
#' **Sequential** (one direction: an age, a diploma, a period): one hue, from pale to strong. In light
#' mode a scale darkens toward its strong end, in dark mode it brightens.
#'
#' @param ... Passed to [ggplot2::discrete_scale()].
#' @param type `"diverging"` (up to 9 levels) or `"sequential"` (up to 5).
#' @param reverse Hand the colours out from the other end.
#' @param aesthetics The aesthetics the scale serves.
#' @return A ggplot2 scale.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE)) {
#'   d <- data.frame(g = rep(c("A", "B"), each = 5), r = factor(rep(1:5, 2)), p = rep(20, 10))
#'   ggplot2::ggplot(d, ggplot2::aes(p, g, fill = r)) + ggplot2::geom_col() +
#'     scale_fill_tx_ordinal() + theme_tx()
#' }
#' @export
scale_fill_tx_ordinal <- function(..., type = c("diverging", "sequential"), reverse = FALSE,
                                  aesthetics = "fill") {
  .tx_need("ggplot2", "scale_fill_tx_ordinal()")
  type <- match.arg(type)
  ggplot2::discrete_scale(aesthetics,
    palette = function(n) unname(tx_fig_colour(tx_fig_ordinal_roles(n, type, reverse))),
    na.value = unname(tx_fig_colour("neutre")), ...)
}

#' @rdname scale_fill_tx_ordinal
#' @export
scale_colour_tx_ordinal <- function(..., type = c("diverging", "sequential"), reverse = FALSE,
                                    aesthetics = "colour") {
  scale_fill_tx_ordinal(..., type = type, reverse = reverse, aesthetics = aesthetics)
}

#' @rdname scale_fill_tx_ordinal
#' @export
scale_color_tx_ordinal <- scale_colour_tx_ordinal

# === SECTION: the rewrite ===========================================================================

# ggplot's own neutrals, for a chart drawn without theme_tx(): black text, theme_grey's grey30 axis
# text, theme_bw's grey20 border, the grey92 grid, white. Mapped so that such a chart stays readable
# in dark mode rather than printing black text on a dark page.
TX_GGPLOT_NEUTRALS <- c("#000000" = "encre", "#333333" = "encre", "#4D4D4D" = "encre",
                        "#EBEBEB" = "grille", "#FFFFFF" = "fond")

# Every literal a figure may carry -> its custom property. ORDER IS PRECEDENCE: txtheme's roles,
# then ggplot's neutrals (generic colours: a page without tabxplor's stylesheet must still switch
# them), then tabxplor's plot colours (forest_plot(), reg_check_plots()), which its own stylesheet
# declares per mode.
tx_fig_map <- function() {
  roles <- tx_fig_roles("light")
  map <- stats::setNames(paste0("--tx-fig-", names(roles)), roles)
  map <- map[!duplicated(names(map))]
  neu <- stats::setNames(paste0("--tx-fig-", TX_GGPLOT_NEUTRALS), names(TX_GGPLOT_NEUTRALS))
  map <- c(map, neu[!names(neu) %in% names(map)])
  if (requireNamespace("tabxplor", quietly = TRUE) &&
      exists("tab_plot_vars", envir = asNamespace("tabxplor"), inherits = FALSE)) {
    tb <- tabxplor::tab_plot_vars("light")
    names(tb) <- toupper(names(tb))
    map <- c(map, tb[!names(tb) %in% names(map)])
  }
  map
}

# Rewrite an SVG's text: palette literals into custom properties, the root marked, the clip ids
# made unique to the file. Returns the text, with the literals left outside the map as an attribute.
tx_svg_rewrite <- function(svg, prefix) {
  map <- tx_fig_map()
  pat <- "(fill|stroke|stop-color): *#[0-9A-Fa-f]{6}"
  m <- gregexpr(pat, svg, perl = TRUE)
  seen <- character(0)
  regmatches(svg, m) <- lapply(regmatches(svg, m), function(x) {
    if (!length(x)) return(x)
    prop <- sub(":.*$", "", x); hex <- toupper(sub("^.*(#[0-9A-Fa-f]{6})$", "\\1", x))
    v <- unname(map[hex])
    seen <<- c(seen, hex[is.na(v)])
    ifelse(is.na(v), x, sprintf("%s: var(%s, %s)", prop, v, hex))
  })
  # WARNING: svglite writes no fill on a BLACK text (the SVG default), so no literal is there to
  #   rewrite: the text rule of its own <style> block takes the ink, a text with a colour of its own
  #   keeps it (an inline style outranks the rule).
  svg <- sub(".svglite text {", ".svglite text { fill: var(--tx-fig-encre, #000000);", svg, fixed = TRUE)
  # DESIGN: the mark is a class on the ROOT, which figures.lua reads; svglite writes none of its own.
  svg <- sub("<svg ", "<svg class='tx-fig' ", svg, fixed = TRUE)
  # WARNING: svglite names a clip path after its rectangle, so two figures of one size share their
  #   ids; inlined in one page, the second would clip by the first's. A per-file prefix keeps them apart.
  svg <- gsub("id='cp", paste0("id='", prefix, "-cp"), svg, fixed = TRUE)
  svg <- gsub("url(#cp", paste0("url(#", prefix, "-cp"), svg, fixed = TRUE)
  structure(svg, unmapped = unique(seen))
}

tx_svg_prefix <- function(file) {
  stem <- gsub("[^A-Za-z0-9_-]", "-", tools::file_path_sans_ext(basename(file)))
  paste0("f-", stem)
}

# Rewrite a written SVG file in place; say which colours stay fixed whatever the mode.
tx_svg_file <- function(file) {
  txt <- paste(readLines(file, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  if (grepl("class='tx-fig'", txt, fixed = TRUE)) return(invisible(file))   # already done
  out <- tx_svg_rewrite(txt, tx_svg_prefix(file))
  writeLines(out, file, useBytes = TRUE)
  um <- attr(out, "unmapped")
  if (length(um))
    message("txtheme: ", basename(file), ": ", length(um), " colour(s) outside the figure palette stay ",
            "fixed in dark mode: ", paste(um, collapse = " "))
  invisible(file)
}

#' Save a chart as an SVG that follows the light/dark mode
#'
#' Writes the chart with svglite, rewrites every colour of txtheme's figure palette into its custom
#' property (`var(--tx-fig-serie, #1B7EC2)`), marks the root `class="tx-fig"` so that txtheme's
#' filter inlines it in a page or a deck, and writes a PNG beside it for Word and PowerPoint, which
#' take that instead. A colour outside the palette stays fixed, and is named in a message.
#'
#' Write the figure with `![Texte alternatif](figures/x.svg)`. In a deck, set
#' `options(txtheme.serie = "ube")` first (or the deck's colour), so that a single series is drawn,
#' and printed in Word, in the deck's colour.
#'
#' @param plot A ggplot, or anything `print()` draws; a function is called.
#' @param file The `.svg` path; the PNG takes the same name.
#' @param width,height Size in inches. A slide figure: 8 x 4.5 with `theme_tx("diapo")`.
#' @param png Also write the PNG fallback.
#' @param res The PNG's resolution, in dots per inch.
#' @return `file`, invisibly.
#' @examples
#' if (requireNamespace("ggplot2", quietly = TRUE) && requireNamespace("svglite", quietly = TRUE)) {
#'   p <- ggplot2::ggplot(mtcars, ggplot2::aes(mpg, factor(cyl))) + ggplot2::geom_col() + theme_tx()
#'   f <- tx_save_svg(p, tempfile(fileext = ".svg"), png = FALSE)
#' }
#' @export
tx_save_svg <- function(plot, file, width = 8, height = 4.5, png = TRUE, res = 200) {
  .tx_need(c("svglite", if (png) "ragg"), "tx_save_svg()")
  if (!grepl("\\.svg$", file)) stop("txtheme: `file` must end in .svg", call. = FALSE)
  draw <- function() if (is.function(plot)) plot() else print(plot)
  svglite::svglite(file, width = width, height = height, bg = "transparent")
  tryCatch(draw(), finally = grDevices::dev.off())
  tx_svg_file(file)
  if (png) {
    ragg::agg_png(sub("\\.svg$", ".png", file), width = width, height = height, units = "in",
                  res = res, background = "transparent")
    tryCatch(draw(), finally = grDevices::dev.off())
  }
  invisible(file)
}

#' Chunk figures that follow the mode
#'
#' For a knitr / Quarto document in `format: txtheme-html` or `txtheme-revealjs`: every chunk figure
#' is written as an SVG, rewritten as [tx_save_svg()] does, and inlined by txtheme's filter -- the
#' source keeps its chunks, the Markdown its `![](x.svg)`. A chunk that sets its own `dev:` keeps it:
#' `#| dev: ragg_png` for a dense scatter (an SVG of thousands of points is heavier than its PNG) or
#' a map in a font only ragg has. Also sets [theme_tx()] as the session's theme.
#'
#' Call it once, in the setup chunk. No PNG is written beside a chunk's SVG: a page never goes to
#' Word, and the filter only warns about an SVG heavier than `txtheme-figure-max-ko` (500 by default).
#'
#' @param theme Set `theme_tx()` as the default ggplot theme.
#' @param support Passed to [theme_tx()].
#' @return Nothing; called for its effect on knitr's chunk options.
#' @export
tx_knitr_figures <- function(theme = TRUE, support = "page") {
  .tx_need(c("knitr", "svglite", "ragg"), "tx_knitr_figures()")
  # WARNING: ONE device. knitr records a chunk's plot on its device when there is one, and on a
  #   PostScript null device when `dev` names two -- which knows no "DejaVu Sans": a warning per
  #   string, and the layout measured in another font's metrics.
  # WARNING: `fig.ext = NULL`, so that knitr names a file after its device. pkgdown sets "png" for its
  #   articles, which wrote the SVG into a .png that nothing recognised; "svg" here would name the PNG
  #   of a chunk's own `dev: ragg_png` .svg.
  knitr::opts_chunk$set(dev = "svglite", fig.ext = NULL, dev.args = list(bg = "transparent"),
                        fig.process = tx_fig_process)
  if (theme) {
    .tx_need("ggplot2", "tx_knitr_figures(theme = TRUE)")
    ggplot2::theme_set(theme_tx(support))
  }
  invisible()
}

# knitr's `fig.process`: called once per figure file; an SVG is rewritten and marked, any other
# file (a chunk's own `dev: ragg_png`) passes untouched.
tx_fig_process <- function(path) {
  if (grepl("\\.svg$", path) && file.exists(path)) tx_svg_file(path)
  path
}
