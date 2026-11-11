# tableaux.lua: the dialect of mdbooks' dev/presentation/tableaux.md (what tab_md() writes) read
# into a real table. Run by bare pandoc on a few tables, as test-filters.R does.

tableaux <- function(md, on = TRUE) {
  pandoc <- Sys.which("pandoc")
  skip_if(pandoc == "", "pandoc is not on the PATH")
  f <- file.path(src_root(), "_extensions/txtheme/tableaux.lua")
  args <- c("-f", "markdown-smart", "-t", "html", "--wrap=none", "--lua-filter", shQuote(f))
  if (on) args <- c(args, "-M", "txtheme-tableaux=true")
  out <- suppressWarnings(system2(pandoc, args, input = md, stdout = TRUE, stderr = TRUE))
  paste(out, collapse = "\n")
}

simple <- c(
  "| Employeur        |      Cadres |  Employées | | **Ensemble** |",
  "|------------------|------------:|-----------:|-|-------------:|",
  "| État             | [40 %]{.m1} |       -3 % | |  [23 %]{.m1} |",
  "| Grande industrie | [62 %]{.p2} |    1 890 % | |  [53 %]{.p3} |",
  "|                  |             |            | |              |",
  "| **Ensemble**     |    **49 %** |       25 % | |         32 % |")

test_that("tableaux.lua does nothing without txtheme-tableaux", {
  skip_without_source()
  html <- tableaux(simple, on = FALSE)
  expect_no_match(html, "tx-chiffres|tx-total|tx-filet")
  expect_match(html, "<strong>Ensemble</strong>", fixed = TRUE)
})

test_that("a table of numbers: reference row in the foot, reference column, rules, typography", {
  skip_without_source()
  html <- tableaux(simple)
  expect_match(html, '<table class="tx-chiffres">', fixed = TRUE)
  # the empty column is gone, its rule on the reference column; widths and inline alignment reset
  expect_equal(lengths(regmatches(html, gregexpr("<th[ >]", html))), 4 + 2)
  expect_match(html, '<th class="tx-filet-gauche tx-total n">Ensemble</th>', fixed = TRUE)
  expect_no_match(html, "colgroup|style=")
  # the bold row is the reference: in the foot, its bold gone from the label and the cells
  expect_match(html, '<tfoot>\\s*<tr class="tx-filet-haut tx-total">\\s*<td>Ensemble</td>')
  expect_no_match(html, "<strong>")
  # numeric cells: class n, a narrow no-break space before % and between digit groups, a minus
  expect_match(html, '<td class="n"><span class="m1">40 %</span></td>', fixed = TRUE)
  expect_match(html, "1 890 %", fixed = TRUE)
  expect_match(html, "−3 %", fixed = TRUE)
  expect_match(html, '<th>État</th>', fixed = TRUE)
  # a dash among numbers is aligned with them
  dash <- tableaux(c("| a | b |", "|---|--:|", "| x | 12 % |", "| y | — |", "| z | 3 % |"))
  expect_match(dash, '<td class="n">—</td>', fixed = TRUE)
  # a background class colours the cell
  bg <- tableaux(c("| a | b |", "|---|--:|", "| x | [12 %]{.p1 .o2} |", "| y | 3 % |"))
  expect_match(bg, '<td class="n o2"><span class="p1 o2">12', fixed = TRUE)
})

test_that("italic names on the header line become spanning names over the modalities", {
  skip_without_source()
  html <- tableaux(c(
    "|           | *Sexe* |        | |     *Âge* |           | |              |",
    "|-----------|-------:|-------:|-|----------:|----------:|-|-------------:|",
    "| Employeur | Femmes | Hommes | | 18-29 ans | 30-49 ans | | **Ensemble** |",
    "|           |        |        | |           |           | |              |",
    "| État      |   41 % |   38 % | |      30 % |      42 % | |         40 % |",
    "| PME       |   45 % |   36 % | |      20 % |      19 % | |         28 % |"))
  expect_match(html, '<tr class="tx-noms">\\s*<th rowspan="2">Employeur</th>')
  expect_match(html, '<th colspan="2" class="tx-nom">Sexe</th>', fixed = TRUE)
  expect_match(html, '<th colspan="2" class="tx-nom tx-filet-gauche">Âge</th>', fixed = TRUE)
  expect_match(html, '<th rowspan="2" class="tx-filet-gauche tx-total">Ensemble</th>', fixed = TRUE)
  expect_match(html, '<tr class="tx-modalites">\\s*<th class="n">Femmes</th>')
  # the empty row closing the header draws no second rule under it
  expect_no_match(html, "tx-filet-haut")
  expect_no_match(html, "<em>")
})

test_that("a label column becomes a vertical label per group, the reference in the foot", {
  skip_without_source()
  html <- tableaux(c(
    "|            |              | Célibataire |     Marié·e | | **Ensemble** |",
    "|-----------:|--------------|------------:|------------:|-|-------------:|",
    "|  *Origine* | Noire        | [43 %]{.p2} | [24 %]{.m3} | |        100 % |",
    "|            | Blanche      |        22 % |        51 % | |        100 % |",
    "|            |              |             |             | |              |",
    "| *Religion* | Aucune       | [40 %]{.p2} | [37 %]{.m1} | |        100 % |",
    "|            | Catholique   |        27 % |        47 % | |        100 % |",
    "|            |              |             |             | |              |",
    "|            | **Ensemble** |        26 % |        46 % | |        100 % |"))
  expect_equal(lengths(regmatches(html, gregexpr("<tbody>", html))), 2)
  expect_match(html, '<th rowspan="2" class="tx-vname">Origine</th>', fixed = TRUE)
  expect_match(html, '<tr class="tx-filet-haut">\\s*<th rowspan="2" class="tx-vname">Religion</th>')
  expect_match(html, '<td colspan="2">Ensemble</td>', fixed = TRUE)
  expect_match(html, '<tr class="tx-pair">\\s*<th>Blanche</th>')
})

test_that("a table of text keeps its rows; a caption forces the kind", {
  skip_without_source()
  html <- tableaux(c(
    "| | Gouldner | Blau |", "| --- | --- | --- |",
    "| Qui innove | un nouveau directeur | une nouvelle cheffe |",
    "| L'instrument | règles écrites | huit indicateurs |"))
  expect_match(html, '<table class="tx-texte">', fixed = TRUE)
  expect_match(html, "<th>Qui innove</th>", fixed = TRUE)
  expect_no_match(html, 'class="n"|tx-total')
  forced <- tableaux(c("| a | b |", "|---|--:|", "| x | 1 |", "| y | 2 |", "", ": {.texte}"))
  expect_match(forced, '<table class="texte tx-texte">', fixed = TRUE)
})

test_that("tables that only look like the dialect stay whole", {
  skip_without_source()
  # an empty header cell over a column that holds something (formations_stat, _L3_representativite)
  html <- tableaux(c("| réglage | valeur | |", "|---|---|---|", "| a | 1 | ![](x.png) |", "| b | 2 | |"))
  expect_match(html, '<img src="x.png"', fixed = TRUE)
  expect_equal(lengths(regmatches(html, gregexpr("<tr", html))), 3)
  # bold first cells with an empty rest (formations_stat, M1S1_02): no group, no vertical label
  html <- tableaux(c("| Étape | Jamovi |", "|---|---|", "| **1. Sélectionner** | |",
                     "| a | b |", "| **2. Lancer** | |", "| c | d |"))
  expect_no_match(html, "tx-vname|tx-total|<tfoot>")
  # a questionnaire, a revealed grid: untouched
  html <- tableaux(c("::: questionnaire", "", simple, "", ":::"))
  expect_no_match(html, "tx-chiffres")
  html <- tableaux(c("::: tx-reveler", "", simple, "", ":::"))
  expect_no_match(html, "tx-chiffres")
})

test_that("a table already built with spans only gets its classes", {
  skip_without_source()
  html <- tableaux(c(
    "+-----------+-----------------------+", "|           | PCS                   |",
    "|           +-----------+-----------+", "| Employeur | Cadres    | Ouvriers  |",
    "+===========+===========+===========+", "| État      | 40 %      | 24 %      |",
    "+-----------+-----------+-----------+"))
  expect_match(html, 'class="tx-chiffres"', fixed = TRUE)
  expect_match(html, '<th colspan="2">PCS</th>', fixed = TRUE)
  expect_match(html, '<td class="n">40 %</td>', fixed = TRUE)
})
