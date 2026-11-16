# PURPOSE: the plate of the figures AS BUILT -- four charts drawn with txtheme's figure palette, on a
#   course page (txtheme-html) and in a deck (mdbooks-presentation), captured in light and dark
#   mode, plus the deck's Word, and the palette's two values per role.
# ROLE: the visual check of R/figures.R, figures.lua and the inline-SVG rules (dev/figures.md,
#   design.md section 8.7). Rerun it after changing a figure role, the rewrite, the filter or the
#   rules that size an inlined SVG.
# USAGE: Rscript dev/planche_figures.R   (about 3 minutes: two Quarto renders, LibreOffice, captures)
# KEY CONSTRAINTS:
#   - The charts are drawn by the INSTALLED txtheme, the page and the deck rendered with the
#     extension of THIS source tree (copied by `quarto add`; mdbooks reads ~/github/txtheme): reinstall
#     txtheme and run build_theme() first, or the plate shows the previous state.
#   - Writes only under ~/.cache/txtheme/planche_figures/, plus the one page
#     ~/Documents/presentation_demo/planche_figures_v2.html (the first plate, which carries the
#     decision, stays beside it).
#   - Data: forcats::gss_cat, 2014. Every figure is computed, never typed.

suppressPackageStartupMessages({
  library(dplyr, warn.conflicts = FALSE)
  library(ggplot2)
})
src  <- normalizePath(".")
stopifnot(file.exists(file.path(src, "R/figures.R")))
work <- path.expand("~/.cache/txtheme/planche_figures")
unlink(work, recursive = TRUE)
dir.create(file.path(work, "shots"), recursive = TRUE)
out_html <- path.expand("~/Documents/presentation_demo/planche_figures_v2.html")
shots <- file.path(work, "shots")
run <- function(cmd, args, wd) {
  old <- setwd(wd); on.exit(setwd(old))
  st <- system2(cmd, args, stdout = TRUE, stderr = TRUE)
  if (!is.null(attr(st, "status")) && attr(st, "status") != 0) stop(cmd, " failed:\n", paste(st, collapse = "\n"))
  invisible(st)
}

# === SECTION: data and charts =======================================================================
g <- forcats::gss_cat |> filter(year == 2014, !is.na(age))
g$age_grp <- cut(g$age, c(17, 29, 44, 59, 89), labels = c("18-29 ans", "30-44 ans", "45-59 ans", "60 ans et +"))
race_fr <- c(White = "Blanc\u00B7hes", Black = "Noir\u00B7es", Other = "Autres")
g$race_fr <- factor(race_fr[as.character(g$race)], rev(race_fr))
d1 <- g |> group_by(age_grp) |> summarise(p = mean(marital == "Never married"))
mar <- g |> filter(marital %in% c("Never married", "Married", "Divorced")) |>
  mutate(marital = factor(as.character(marital), c("Never married", "Married", "Divorced"),
                          c("Jamais mari\u00E9\u00B7e", "Mari\u00E9\u00B7e", "Divorc\u00E9\u00B7e")))
d2 <- mar |> count(race_fr, marital) |> group_by(race_fr) |> mutate(p = n / sum(n)) |> ungroup()
lv <- c("Strong republican", "Not str republican", "Ind,near rep", "Independent", "Ind,near dem",
        "Not str democrat", "Strong democrat")
lv_fr <- c("Tr\u00E8s r\u00E9p.", "R\u00E9p.", "Proche r\u00E9p.", "Ind\u00E9p.", "Proche d\u00E9m.",
           "D\u00E9m.", "Tr\u00E8s d\u00E9m.")
d3 <- g |> filter(partyid %in% lv) |> mutate(partyid = factor(as.character(partyid), lv, lv_fr)) |>
  count(race_fr, partyid) |> group_by(race_fr) |> mutate(p = n / sum(n)) |> ungroup()
mar$age_grp <- droplevels(mar$age_grp)
tab4 <- suppressMessages(tabxplor::tab(mar, age_grp, marital, pct = "row", color = "diff", ci = "ref"))

pct <- scales::label_percent(accuracy = 1, suffix = "\u00A0%", decimal.mark = ",")
charts <- function(support) {
  th <- txtheme::theme_tx(support)
  list(
    barres = ggplot(d1, aes(p, forcats::fct_rev(age_grp))) + geom_col(width = 0.65) +
      scale_x_continuous(labels = pct, expand = expansion(mult = c(0, 0.04))) +
      labs(x = "Jamais mari\u00E9\u00B7es", y = NULL) + th,
    groupees = ggplot(d2, aes(p, race_fr, fill = marital)) +
      geom_col(position = position_dodge(0.75, reverse = TRUE), width = 0.7) + txtheme::scale_fill_tx() +
      scale_x_continuous(labels = pct, expand = expansion(mult = c(0, 0.04))) + labs(x = NULL, y = NULL) + th,
    empilees = ggplot(d3, aes(p, race_fr, fill = partyid)) +
      geom_col(width = 0.65, colour = txtheme::tx_fig_colour("fond"), position = position_stack(reverse = TRUE)) +
      txtheme::scale_fill_tx_ordinal(guide = guide_legend(nrow = if (support == "diapo") 2 else 1, byrow = TRUE)) +
      scale_x_continuous(labels = pct, expand = expansion(mult = c(0, 0.03))) + labs(x = NULL, y = NULL) + th,
    forest = tabxplor::forest_plot(tab4) +
      theme(text = element_text(size = if (support == "diapo") 18 else 11)))
}
titres <- c(barres = "Barres : une s\u00E9rie, la couleur du support",
            groupees = "Barres group\u00E9es : les teintes qualitatives",
            empilees = "Barres empil\u00E9es \u00E0 100 % d'une r\u00E9ponse ordonn\u00E9e : l'\u00E9chelle divergente",
            forest = "Points et intervalles : tabxplor::forest_plot()")
alts <- c(barres = "La part des jamais mari\u00E9\u00B7es tombe de l'\u00E2ge de 18-29 ans \u00E0 60 ans et plus.",
          groupees = "Les Noir\u00B7es sont plus souvent jamais mari\u00E9\u00B7es, les Blanc\u00B7hes plus souvent mari\u00E9\u00B7es.",
          empilees = "Les Noir\u00B7es se disent bien plus souvent d\u00E9mocrates que les Blanc\u00B7hes.",
          forest = "Les \u00E9carts \u00E0 l'ensemble de la situation matrimoniale par \u00E2ge, avec leurs intervalles.")
pied <- function(k) c(
  paste0("Lecture : ", switch(k,
    barres = sprintf("en 2014, %s des 18-29 ans ne se sont jamais mari\u00E9\u00B7es.", pct(d1$p[1])),
    groupees = "la longueur de chaque barre est la part d'une situation dans son groupe.",
    empilees = "chaque barre fait 100 % ; le neutre est au milieu.",
    forest = "un \u00E9cart color\u00E9 est un \u00E9cart dont l'intervalle ne contient pas z\u00E9ro.")),
  "Champ : adultes enqu\u00EAt\u00E9\u00B7es en 2014.",
  "Source : General Social Survey 2014 (forcats::gss_cat).")

# === SECTION: the deck, through mdbooks-presentation ================================================
deck <- file.path(work, "deck"); dir.create(file.path(deck, "figures"), recursive = TRUE)
old <- options(txtheme.serie = "ube")                       # a deck draws its single series in its colour
ch <- charts("diapo")
for (k in names(ch)) txtheme::tx_save_svg(ch[[k]], file.path(deck, "figures", paste0(k, ".svg")), 8, 4.5)
options(old)
md <- c("---", 'title: "Planche des figures"', "date: 2026-11-11", "presentation:", "  profil: cours",
        "  niveau: 1", "  incremental: 1", "---", "", "# Les figures", "")
for (k in names(ch)) md <- c(md, paste("###", titres[[k]]), "",
                             sprintf("![%s](figures/%s.svg)", alts[[k]], k), "", pied(k), "")
writeLines(md, file.path(deck, "planche.md"), useBytes = TRUE)
run("mdbooks-presentation", c("render", "planche.md", "--to", "html,docx", "--no-open"), deck)
deck_html <- file.path(deck, "planche.html")
stopifnot(file.exists(deck_html), file.exists(file.path(deck, "planche.docx")))

# === SECTION: the page, through Quarto with txtheme-html ============================================
page <- file.path(work, "page"); dir.create(page)
saveRDS(charts("page"), file.path(page, "charts.rds"))
run("quarto", c("add", shQuote(src), "--no-prompt", "--quiet"), page)
chunk <- function(k) c(sprintf("::: {#cas-%s}", k), "", paste("####", titres[[k]]), "",
  sprintf("```{r %s}", k), "#| echo: false", "#| fig-width: 7", sprintf("#| fig-height: %s", if (k == "forest") 4.6 else 3.2),
  sprintf('#| fig-alt: "%s"', alts[[k]]), sprintf('ch[["%s"]]', k), "```", "", paste(pied(k), collapse = "\\\n"), "", ":::", "")
qmd <- c("---", 'pagetitle: "Planche des figures"', "lang: fr", "format:", "  txtheme-html:",
         "    embed-resources: true", "---", "", "```{r setup, include = FALSE}",
         "txtheme::tx_knitr_figures()", 'ch <- readRDS("charts.rds")', "```", "",
         "# Les figures d'une page de s\u00E9ance", "", unlist(lapply(names(ch), chunk)))
writeLines(qmd, file.path(page, "planche.qmd"), useBytes = TRUE)
run("quarto", c("render", "planche.qmd", "--quiet"), page)
page_html <- file.path(page, "planche.html")
stopifnot(file.exists(page_html))

# === SECTION: captures ==============================================================================
for (k in names(ch)) {
  txtheme::screenshot(page_html, paste0("#cas-", k), width = 1100, height = 900, dir = shots, name = paste0("page-", k))
  # DESIGN: mdbooks stacks a part's slides vertically, so a slide is reached by its indices, read
  #   off the k-th slide that carries a figure -- never by a flat number.
  goto <- sprintf(paste0("js:var s = Array.from(document.querySelectorAll('.reveal .slides section:not(.stack)'))",
                         ".filter(function (x) { return x.querySelector('svg.tx-fig, img'); })[%d];",
                         " var i = Reveal.getIndices(s); Reveal.slide(i.h, i.v);"), match(k, names(ch)) - 1L)
  txtheme::screenshot(deck_html, ".reveal", width = 1280, height = 720, dir = shots, name = paste0("deck-", k),
                      actions = c("wait:1500", goto, "wait:800"))
}
word <- file.path(work, "word"); dir.create(word)
lo <- paste0("-env:UserInstallation=file://", path.expand("~/.cache/txtheme/lo_profile"))
# WARNING: LibreOffice is run by system(), without R's LD_LIBRARY_PATH and its output in a file:
#   through system2(stdout = TRUE) it dies before converting ("error in running command").
system(paste("env -u LD_LIBRARY_PATH soffice", lo, "--headless --convert-to pdf --outdir", shQuote(word),
             shQuote(file.path(deck, "planche.docx")), ">", shQuote(file.path(word, "lo.log")), "2>&1"))
stopifnot(file.exists(file.path(word, "planche.pdf")))
run("pdftoppm", c("-r", "45", "-png", shQuote(file.path(word, "planche.pdf")), shQuote(file.path(word, "p"))), work)

# === SECTION: the plate =============================================================================
b64 <- function(f) sprintf("data:image/png;base64,%s", base64enc::base64encode(f))
shot <- function(name, mode) file.path(shots, sprintf("%s__%s.png", name, mode))
fig <- function(name, mode, cap) sprintf('<figure><img src="%s" alt="%s"><figcaption>%s</figcaption></figure>',
                                         b64(shot(name, mode)), cap, cap)
paire <- function(name) c('<div class="paire">', fig(name, "light", "clair"), fig(name, "dark", "sombre"), "</div>")
roles <- names(txtheme::tx_fig_colour(names(txtheme:::tx_fig_roles())))
sw <- function(v) sprintf('<span class="pastille" style="background:%s"></span><code>%s</code>', v, v)
rows <- vapply(roles, function(r) sprintf("<tr><td><code>--tx-fig-%s</code></td><td>%s</td><td>%s</td></tr>", r,
  sw(txtheme::tx_fig_colour(r)), sw(txtheme::tx_fig_colour(r, "dark"))), "")
words <- sort(list.files(word, "^p-.*\\.png$", full.names = TRUE))
css <- c(":root { --ink: #34332c; --muted: #6b6a63; --accent: #a10e2f; --ground: #fbfaf8; --card: #fff; --rule: #e5dcdc; }",
  "@media (prefers-color-scheme: dark) { :root { --ink: #e6e3d8; --muted: #a8a59a; --accent: #e3636c; --ground: #1f2128; --card: #282a32; --rule: #3a3c45; } }",
  "body { margin: 0; background: var(--ground); color: var(--ink); font: 16px/1.55 'DejaVu Sans', system-ui, sans-serif; }",
  "main { max-width: 1500px; margin: 0 auto; padding: 24px 20px 80px; } h1, h2 { color: var(--accent); }",
  "h2 { border-bottom: 2px solid var(--rule); padding-bottom: .2em; margin-top: 2.2em; } p, li { max-width: 62em; }",
  "figure { margin: 0; background: var(--card); border: 1px solid var(--rule); border-radius: 10px; padding: 8px; }",
  "figure img { display: block; width: 100%; height: auto; border-radius: 6px; } figcaption { color: var(--muted); font-size: .85em; }",
  ".paire { display: grid; grid-template-columns: repeat(auto-fit, minmax(420px, 1fr)); gap: 14px; margin-bottom: 14px; }",
  ".word { display: grid; grid-template-columns: repeat(auto-fit, minmax(260px, 1fr)); gap: 14px; }",
  "table.pal { border-collapse: collapse; } table.pal td { padding: .25em .8em; border-bottom: 1px solid var(--rule); }",
  ".pastille { display: inline-block; width: 1.4em; height: 1em; border-radius: 3px; vertical-align: -.15em; margin-right: .4em; border: 1px solid var(--rule); }")
intro <- c("<p>Les figures telles qu'elles sont construites : dessin\u00E9es avec <code>theme_tx()</code> et les \u00E9chelles de txtheme, enregistr\u00E9es en SVG dont chaque couleur est une propri\u00E9t\u00E9 CSS, mises dans la page par le filtre <code>figures.lua</code>. Elles suivent donc l'interrupteur de la page et la touche <code>T</code> du deck. Word prend le PNG \u00E9crit \u00E0 c\u00F4t\u00E9.</p>",
  "<p>Sur la page, la s\u00E9rie unique prend le bleu de la page ; dans le deck, la couleur du deck (<code>options(txtheme.serie = \"ube\")</code>), sa valeur claire dans les deux modes. Le <code>forest_plot()</code> de tabxplor suit le mode avec les couleurs m\u00EAmes des cases.</p>")
sec <- function(prefix) unlist(lapply(names(ch), function(k) c(sprintf("<h3>%s</h3>", titres[[k]]), paire(paste0(prefix, k)))))
writeLines(c("<!doctype html><html lang=\"fr\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">",
  "<title>Planche des figures, mise en \u0153uvre</title><style>", css, "</style></head><body><main>",
  "<h1>Planche des figures, mise en \u0153uvre</h1>", intro,
  "<h2>1. Une page de s\u00E9ance (txtheme-html, figures de chunk)</h2>", sec("page-"),
  "<h2>2. Un deck (mdbooks-presentation, txtheme-revealjs)</h2>", sec("deck-"),
  "<h2>3. Le Word du deck : le PNG de repli</h2>", '<div class="word">',
  vapply(words, function(f) sprintf('<figure><img src="%s" alt="page"><figcaption>%s</figcaption></figure>', b64(f), basename(f)), ""),
  "</div>",
  "<h2>4. La palette</h2>", "<p>Valeurs mesur\u00E9es au validateur du skill <code>dataviz</code> (toutes paires, fonds #FFFFFF et #21252b) : qualitatives \u0394E 14,8 en clair et 13,0 en sombre ; divergente, pas voisins \u0394E \u2265 9,8 ; s\u00E9quentielle monotone, une teinte.</p>",
  '<table class="pal"><tr><th>Propri\u00E9t\u00E9</th><th>Clair</th><th>Sombre</th></tr>', rows, "</table>",
  "</main></body></html>"), out_html, useBytes = TRUE)
message("wrote ", out_html, " (", round(file.size(out_html) / 1e6, 1), " MB)")
