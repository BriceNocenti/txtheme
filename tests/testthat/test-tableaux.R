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
  expect_match(html, '<th class="tx-filet-gauche tx-total-col n">Ensemble</th>', fixed = TRUE)
  expect_no_match(html, "colgroup|style=")
  # the bold row is the reference: in the foot, its bold gone from the label and the cells
  expect_match(html, '<tfoot>\\s*<tr class="tx-filet-haut tx-total">\\s*<td class="tx-stub">Ensemble</td>')
  expect_no_match(html, "<strong>")
  # numeric cells: class n, a narrow no-break space before % and between digit groups, a minus
  expect_match(html, '<td class="n"><span class="m1">40 %</span></td>', fixed = TRUE)
  expect_match(html, "1 890 %", fixed = TRUE)
  expect_match(html, "−3 %", fixed = TRUE)
  expect_match(html, '<th class="tx-stub">État</th>', fixed = TRUE)  # the modalities' column, ruled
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
  expect_match(html, '<tr class="tx-noms">\\s*<th rowspan="2" class="tx-stub">Employeur</th>')
  expect_match(html, '<th colspan="2" class="tx-nom">Sexe</th>', fixed = TRUE)
  expect_match(html, '<th colspan="2" class="tx-nom tx-filet-gauche">Âge</th>', fixed = TRUE)
  expect_match(html, '<th rowspan="2" class="tx-filet-gauche tx-total-col">Ensemble</th>', fixed = TRUE)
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
  expect_match(html, '<td colspan="2" class="tx-stub">Ensemble</td>', fixed = TRUE)
  # no zebra: inside one crosstab, rows are told apart by their spacing, not by a ground
  expect_match(html, '<tr>\\s*<th class="tx-stub">Blanche</th>')
  expect_no_match(html, "tx-pair")
})

test_that("a column of several fields gets them in boxes of one width; an interval is grey", {
  skip_without_source()
  html <- tableaux(c(
    "| race      |    Married            | | **Total**     |",
    "|-----------|----------------------:|-|--------------:|",
    "| Other     | [43 %]{.g1} [37;49] % | | 100 %   (262) |",
    "| White     | [50 %]{.p1} [48;52] % | | 100 % (1 890) |",
    "|           |                       | |               |",
    "| **Total** |  46 %       [44;48] % | | 100 % (2 538) |"))
  # one box per field, as wide as the column's widest in that slot
  expect_match(html, '<span class="tx-seg" style="width:7ch">(262)</span>', fixed = TRUE)
  # (the filter has set the narrow no-break spaces of French typography, U+202F)
  expect_match(html, '<span class="tx-seg" style="width:7ch">(1\u202f890)</span>', fixed = TRUE)
  expect_match(html, '<span class="tx-seg" style="width:5ch">100\u202f%</span>', fixed = TRUE)
  # the interval is an aside: grey in a cell, in the total's own ink in a total
  expect_match(html, '<span class="tx-seg g1" style="width:9ch">[37;49]\u202f%</span>', fixed = TRUE)
  expect_match(html, '<span class="tx-seg" style="width:9ch">[44;48]\u202f%</span>', fixed = TRUE)
  # a column of single values is left alone
  one <- tableaux(simple)
  expect_no_match(one, "tx-seg")
})

test_that("a value's stars take a box of their own, after it, left-aligned", {
  skip_without_source()
  html <- tableaux(c(
    "| race  |           diff |",
    "|-------|---------------:|",
    "| Other |  [+1,4]{.p3}*** |",
    "| Black |  [+0,3]{.p1}*   |",
    "| White |    [+0]{.g1}    |",
    "| Total |        0,5      |"))
  # the value's box no longer holds the stars, which follow it, uncoloured
  expect_match(html, '<span class="tx-seg tx-etoiles" style="width:3ch">***</span>', fixed = TRUE)
  expect_match(html, '<span class="tx-seg tx-etoiles" style="width:3ch">*</span>', fixed = TRUE)
  expect_match(html, '<span class="tx-seg tx-etoiles" style="width:3ch"></span>', fixed = TRUE)
  expect_no_match(html, '<span class="p3">[^<]*[*]')
  expect_match(html, '<span class="p3">\\+1,4</span></span><span class="tx-seg tx-etoiles"')
})

test_that("each total of a tab_var is a reference row, the last one in the foot", {
  skip_without_source()
  html <- tableaux(c(
    "|             | race                |   Married | | **Total** |",
    "|------------:|---------------------|----------:|-|----------:|",
    "| *18-44 ans* | Other               |      36 % | |     100 % |",
    "|             | **Total 18-44 ans** |      39 % | |     100 % |",
    "|             |                     |           | |           |",
    "| *45-89 ans* | Other               |      54 % | |     100 % |",
    "|             | **Total 45-89 ans** |      50 % | |     100 % |",
    "|             |                     |           | |           |",
    "|             | **Total Ensemble**  |      46 % | |     100 % |"))
  expect_equal(lengths(regmatches(html, gregexpr('<tr class="tx-total">', html))), 2)
  expect_match(html, '<tfoot>\\s*<tr class="tx-filet-haut tx-total">\\s*<td colspan="2" class="tx-stub">Total Ensemble</td>')
})

test_that("a bold label that names no total is a reference: bold alone, never a total's dress", {
  skip_without_source()
  # a regression: each predictor's reference category is bold, as tabxplor marks it
  html <- tableaux(c(
    "|          |                       |     n | |        Model |",
    "|---------:|-----------------------|------:|-|-------------:|",
    "| *Constant* | **Reference profile** |       | |          2,3 |",
    "|          |                       |       | |              |",
    "|   *race* | **Other**             |   158 | |       0      |",
    "|          | Black                 |   260 | |  [+0,8]{.p2} |",
    "|          | White                 | 1 248 | |  [-0,3]{.g1} |"))
  expect_equal(lengths(regmatches(html, gregexpr('<tr class="[^"]*tx-ref[^"]*">', html))), 2)
  expect_no_match(html, "tx-total|<tfoot>")          # no ground, no rule, not moved to the foot
  # the predictor's name sits in that row, and keeps its own dress
  expect_match(html, '<tr class="tx-filet-haut tx-ref">\\s*<th rowspan="3" class="tx-vname">race</th>')
  # a bold column header that names no total: a reference column
  ref <- tableaux(c("| a | **Base** | x | y |", "|---|--:|--:|--:|", "| p | 1 % | 2 % | 3 % |", "| q | 4 % | 5 % | 6 % |"))
  expect_match(ref, '<th class="tx-ref-col n">Base</th>', fixed = TRUE)
  expect_no_match(ref, "tx-total-col")
})

test_that("every table tabxplor writes reads into structure (fixtures/dialecte.md)", {
  skip_without_source()
  fx <- file.path(src_root(), "tests/testthat/fixtures/dialecte.md")
  skip_if_not(file.exists(fx), "no dialect fixture (tabxplor dev/dialect_fixture.R writes it)")
  html <- tableaux(readLines(fx, encoding = "UTF-8"))
  tables <- strsplit(html, "<table", fixed = TRUE)[[1]][-1]
  expect_length(tables, 7)
  expect_true(all(startsWith(tables, ' class="tx-chiffres"')))
  expect_match(tables[[2]], '<tr class="tx-noms">', fixed = TRUE)                  # two col vars
  expect_equal(lengths(regmatches(tables[[3]], gregexpr("<tbody>", tables[[3]]))), 2)  # two row vars
  expect_equal(lengths(regmatches(tables[[4]], gregexpr("tx-total\"", tables[[4]]))), 3)  # tab_vars
  expect_match(tables[[5]], "tx-seg g1", fixed = TRUE)                           # intervals
  expect_match(tables[[6]], "tx-total-col", fixed = TRUE)                          # spread total
  expect_match(tables[[7]], "tx-seg", fixed = TRUE)                              # regression
  expect_no_match(html, "tx-pair|colgroup")
})

test_that("a table of text keeps its rows; a caption forces the kind", {
  skip_without_source()
  html <- tableaux(c(
    "| | Gouldner | Blau |", "| --- | --- | --- |",
    "| Qui innove | un nouveau directeur | une nouvelle cheffe |",
    "| L'instrument | règles écrites | huit indicateurs |"))
  expect_match(html, '<table class="tx-texte">', fixed = TRUE)
  expect_match(html, '<th class="tx-stub">Qui innove</th>', fixed = TRUE)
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
