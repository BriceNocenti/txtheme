# The figure palette and its SVG rewrite (R/figures.R): a chart drawn in the light literals must come
# out with every palette colour as its custom property, marked for the filter, its clip ids its own,
# and a PNG beside it. Each test keeps one silent failure out: a literal left bare stays light on a
# dark page, a shared clip id clips one chart by another, a scale handing out a step too many paints
# two answers alike.

roles <- function() txtheme:::tx_fig_roles("light")
withr_tempdir <- function() { d <- tempfile("txfig"); dir.create(d); d }

test_that("a role is a hex in each mode, and an unknown role stops", {
  expect_match(tx_fig_colour(c("serie", "encre", "div-p4", "seq-1")), "^#[0-9A-F]{6}$")
  expect_named(tx_fig_colour("bleu"), "bleu")
  expect_false(identical(tx_fig_colour("encre"), tx_fig_colour("encre", "dark")))
  expect_error(tx_fig_colour("rouge"), "no figure role")
})

test_that("the single series follows the option: a deck preset, a hex, or the page's blue", {
  expect_equal(unname(tx_fig_colour("serie")), "#1B7EC2")
  withr_opt <- function(v, code) { old <- options(txtheme.serie = v); on.exit(options(old)); code }
  expect_equal(withr_opt("ube", unname(tx_fig_colour("serie"))), "#A10E2F")
  expect_equal(withr_opt("#336699", unname(tx_fig_colour("serie"))), "#336699")
  expect_error(withr_opt("bordeaux", tx_fig_colour("serie")), "preset")
  # the rewrite follows the option too: a deck's literal maps to the series' property
  expect_equal(withr_opt("ube", unname(txtheme:::tx_fig_map()["#A10E2F"])), "--tx-fig-serie")
})

test_that("an ordinal scale hands out n distinct steps, the neutral in the middle when n is odd", {
  for (n in 1:9) {
    r <- txtheme:::tx_fig_ordinal_roles(n, "diverging")
    expect_length(r, n)
    expect_false(anyDuplicated(r) > 0)
    expect_equal(identical(r[(n + 1) / 2], "div-0"), n %% 2 == 1, info = as.character(n))
    # symmetric: the k-th step below mirrors the k-th step above
    k <- n %/% 2
    if (k) expect_equal(sub("div-m", "", r[seq_len(k)]), sub("div-p", "", r[n - seq_len(k) + 1L]))
  }
  expect_equal(txtheme:::tx_fig_ordinal_roles(3, "diverging", reverse = TRUE), c("div-p3", "div-0", "div-m3"))
  for (n in 1:5) expect_length(unique(txtheme:::tx_fig_ordinal_roles(n, "sequential")), n)
  expect_error(txtheme:::tx_fig_ordinal_roles(10, "diverging"), "group levels")
  expect_error(txtheme:::tx_fig_ordinal_roles(6, "sequential"), "group levels")
  expect_error(txtheme:::tx_fig_quali(5), "Autres")
})

test_that("the rewrite turns every palette literal into its property, and nothing else", {
  r <- roles()
  svg <- paste0("<?xml version='1.0'?>\n<svg xmlns='http://www.w3.org/2000/svg' width='10pt'>",
                "<style>.svglite line { stroke: #000000; } .svglite text { white-space: pre; }</style>",
                "<defs><clipPath id='cpMC4w'><rect/></clipPath></defs>",
                "<g clip-path='url(#cpMC4w)'>",
                "<rect style='fill: ", r[["serie"]], "; fill-opacity: 0.5;'/>",
                "<text style='font-size: 11px;fill: ", r[["encre"]], ";'>a</text>",
                "<polyline style='stroke: ", tolower(r[["grille"]]), ";'/>",
                "<rect style='fill: #123456;'/></g></svg>")
  out <- txtheme:::tx_svg_rewrite(svg, "f-x")
  expect_match(out, sprintf("fill: var(--tx-fig-serie, %s)", r[["serie"]]), fixed = TRUE)
  expect_match(out, sprintf("fill: var(--tx-fig-encre, %s)", r[["encre"]]), fixed = TRUE)
  expect_match(out, sprintf("stroke: var(--tx-fig-grille, %s)", r[["grille"]]), fixed = TRUE)
  # ggplot's black (svglite's default stroke) is the ink
  expect_match(out, "stroke: var(--tx-fig-encre, #000000)", fixed = TRUE)
  # a black text carries no fill at all: the text rule of svglite's own block takes the ink
  expect_match(out, ".svglite text { fill: var(--tx-fig-encre, #000000);", fixed = TRUE)
  # a colour outside the palette is kept, and reported
  expect_match(out, "fill: #123456;", fixed = TRUE)
  expect_equal(attr(out, "unmapped"), "#123456")
  # the mark, on the root
  expect_match(out, "<svg class='tx-fig' xmlns", fixed = TRUE)
  # the clip ids, prefixed where they are defined and where they are used
  expect_match(out, "id='f-x-cpMC4w'", fixed = TRUE)
  expect_match(out, "url(#f-x-cpMC4w)", fixed = TRUE)
})

test_that("tabxplor's plot colours map to tabxplor's own properties, after txtheme's", {
  skip_if_not_installed("tabxplor", "2.0.1")
  skip_if_not(exists("tab_plot_vars", envir = asNamespace("tabxplor")))
  map <- txtheme:::tx_fig_map()
  tb <- tabxplor::tab_plot_vars("light")
  p1 <- toupper(names(tb)[tb == "--tabxplor-p1"])
  expect_equal(unname(map[p1]), "--tabxplor-p1")
  # a generic colour stays txtheme's: a page without tabxplor's stylesheet must still switch it
  expect_equal(unname(map["#000000"]), "--tx-fig-encre")
  expect_equal(unname(map["#FFFFFF"]), "--tx-fig-fond")
  expect_false(anyDuplicated(names(map)) > 0)
})

test_that("the diverging steps take tabxplor's hues, rung for rung, in each mode", {
  skip_if_not_installed("tabxplor")
  for (mode in c("light", "dark")) for (dir in c("over", "under")) {
    ramp <- tabxplor:::tx_ramp("text", mode, dir)
    for (i in 1:4) {
      role <- sprintf("div-%s%d", if (dir == "over") "p" else "m", i)
      h_tab <- hex_oklch(ramp[i])[3]
      h_fig <- hex_oklch(tx_fig_colour(role, mode))[3]
      expect_lt(abs(((h_fig - h_tab + 180) %% 360) - 180), 2, label = paste(role, mode))
    }
  }
})

test_that("tx_save_svg() writes a marked SVG with no bare palette colour, and its PNG", {
  skip_if_not_installed("ggplot2", "4.0.0")
  skip_if_not_installed("svglite")
  skip_if_not_installed("ragg")
  d <- data.frame(g = rep(c("A", "B"), each = 5), r = factor(rep(1:5, 2)), p = rep(20, 10))
  p <- ggplot2::ggplot(d, ggplot2::aes(p, g, fill = r)) +
    ggplot2::geom_col(colour = tx_fig_colour("fond")) + scale_fill_tx_ordinal() + theme_tx()
  dir <- withr_tempdir()
  f1 <- file.path(dir, "a.svg"); f2 <- file.path(dir, "b.svg")
  expect_silent(tx_save_svg(p, f1, width = 6, height = 3))
  tx_save_svg(p, f2, width = 6, height = 3, png = FALSE)
  s <- paste(readLines(f1, warn = FALSE), collapse = "\n")
  expect_match(s, "<svg class='tx-fig'", fixed = TRUE)
  bare <- regmatches(s, gregexpr("(fill|stroke): *#[0-9A-Fa-f]{6}", s))[[1]]
  expect_length(intersect(toupper(sub(".*#", "#", bare)), roles()), 0L)
  for (r in c(txtheme:::tx_fig_ordinal_roles(5, "diverging"), "fond", "encre"))
    expect_match(s, paste0("var(--tx-fig-", r, ","), fixed = TRUE, info = r)
  expect_true(file.exists(file.path(dir, "a.png")))
  expect_false(file.exists(file.path(dir, "b.png")))
  # two charts of one size: their clip ids differ, so one page can hold both
  ids <- function(f) regmatches(readLines(f, warn = FALSE), regexpr("id='[^']+'", readLines(f, warn = FALSE)))
  expect_length(intersect(ids(f1), ids(f2)), 0L)
  # a chart drawn off the palette says what stays fixed
  q <- ggplot2::ggplot(d, ggplot2::aes(p, g)) + ggplot2::geom_col(fill = "#123456") + theme_tx()
  expect_message(tx_save_svg(q, file.path(dir, "c.svg"), png = FALSE), "#123456")
})

test_that("tx_knitr_figures() sets the devices and the hook, and the hook rewrites only the SVG", {
  skip_if_not_installed("knitr")
  skip_if_not_installed("ggplot2", "4.0.0")
  skip_if_not_installed("svglite")
  skip_if_not_installed("ragg")
  old <- knitr::opts_chunk$get(); old_th <- ggplot2::theme_get()
  on.exit({ knitr::opts_chunk$restore(old); ggplot2::theme_set(old_th) })
  knitr::opts_chunk$set(fig.ext = "png")
  tx_knitr_figures()
  expect_equal(knitr::opts_chunk$get("dev"), "svglite")
  # an extension set by the host (pkgdown: "png") is reset: the file is named after its device
  expect_null(knitr::opts_chunk$get("fig.ext"))
  expect_identical(knitr::opts_chunk$get("fig.process"), txtheme:::tx_fig_process)
  dir <- withr_tempdir()
  f <- file.path(dir, "chunk-1.svg")
  writeLines(sprintf("<svg xmlns='x'><rect style='fill: %s;'/></svg>", roles()[["serie"]]), f)
  expect_equal(txtheme:::tx_fig_process(f), f)
  expect_match(readLines(f), "class='tx-fig'.*var\\(--tx-fig-serie")
  # idempotent: a second pass leaves the file as it is
  before <- readLines(f); txtheme:::tx_fig_process(f); expect_equal(readLines(f), before)
  png <- file.path(dir, "chunk-1.png"); writeLines("x", png)
  expect_equal(txtheme:::tx_fig_process(png), png)
  expect_equal(readLines(png), "x")
})

# pkgdown has no Lua filter: txtheme-figures.js inlines a marked SVG in the browser, which needs a
# SERVED page (fetch() refuses file:). Here a page served by python's http.server, opened dark.
test_that("on a served pkgdown page, txtheme-figures.js inlines a marked SVG, which takes the dark value", {
  skip_on_cran()
  skip_if_not_installed("chromote")
  skip_if_not_installed("processx")
  skip_if(is.null(chromote::find_chrome()), "no Chromium-based browser")
  skip_if(Sys.which("python3") == "", "python3 is not on the PATH")
  dir <- withr_tempdir()
  file.copy(txtheme_file("pkgdown/BS5/assets/txtheme-figures.js"), dir)
  svg <- function(mark) sprintf(paste0("<?xml version='1.0'?>\n<svg %sxmlns='http://www.w3.org/2000/svg' ",
    "width='100pt' height='50pt' viewBox='0 0 100 50'><rect id='r' width='100' height='50' ",
    "style='fill: var(--tx-fig-serie, #1B7EC2);'/></svg>"), if (mark) "class='tx-fig' " else "")
  writeLines(svg(TRUE), file.path(dir, "chart.svg"))
  writeLines(svg(FALSE), file.path(dir, "logo.svg"))
  writeLines(c("<!doctype html><html data-bs-theme=\"dark\"><head><meta charset=\"utf-8\">",
    "<style>:root { --tx-fig-serie: #1B7EC2; } html[data-bs-theme=\"dark\"] { --tx-fig-serie: #FF0000; }</style>",
    "<script src=\"txtheme-figures.js\" defer></script></head><body>",
    "<p><img src=\"chart.svg\" alt=\"Le taux monte\"></p><p><img src=\"logo.svg\" alt=\"logo\"></p>",
    "</body></html>"), file.path(dir, "index.html"))
  port <- sample(20000:40000, 1)
  srv <- processx::process$new("python3", c("-m", "http.server", port, "--bind", "127.0.0.1"), wd = dir,
                               stdout = NULL, stderr = NULL)
  on.exit(srv$kill(), add = TRUE)
  Sys.sleep(1)
  b <- chromote::ChromoteSession$new()
  on.exit(b$close(), add = TRUE)
  b$Page$navigate(sprintf("http://127.0.0.1:%d/index.html", port))
  js <- function(code) b$Runtime$evaluate(code)$result$value
  for (i in 1:20) { if (identical(js("document.querySelectorAll('svg.tx-fig').length"), 1L)) break; Sys.sleep(0.25) }
  expect_identical(js("document.querySelectorAll('svg.tx-fig').length"), 1L)
  expect_identical(js("document.querySelector('svg.tx-fig').getAttribute('aria-label')"), "Le taux monte")
  # the dark value, read through the page's custom property: the point of inlining
  expect_identical(js("getComputedStyle(document.querySelector('svg.tx-fig rect')).fill"), "rgb(255, 0, 0)")
  # an unmarked SVG stays an image
  expect_identical(js("document.querySelectorAll('img[src=\"logo.svg\"]').length"), 1L)
})
