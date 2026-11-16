# The format's Lua filters, run by bare pandoc on a few lines of markdown: what a page receives,
# without rendering a Quarto project.

pandoc_lua <- function(md, filter) {
  pandoc <- Sys.which("pandoc")
  skip_if(pandoc == "", "pandoc is not on the PATH")
  out <- suppressWarnings(system2(pandoc, c("-f", "markdown", "-t", "html", "--wrap=none",
                                            "--lua-filter", shQuote(filter)),
                                  input = md, stdout = TRUE, stderr = TRUE))
  paste(out, collapse = "\n")
}

test_that("liens.lua opens http(s) links in a new tab, and only them", {
  skip_without_source()
  f <- file.path(src_root(), "_extensions/txtheme/liens.lua")
  html <- pandoc_lua(c("[doc](https://example.org/a) et <http://example.org/b>",
                       "[section](#sec-x) [fichier](donnees.xlsx)",
                       "[deja](https://example.org/c){target=\"_self\"}"), f)
  expect_match(html, '<a href="https://example.org/a" target="_blank" rel="noopener">doc</a>',
               fixed = TRUE)
  # a bare autolink is a Link node too
  expect_match(html, 'href="http://example.org/b"[^>]*target="_blank"')
  # internal anchors and local files stay in the page
  expect_match(html, '<a href="#sec-x">section</a>', fixed = TRUE)
  expect_match(html, '<a href="donnees.xlsx">fichier</a>', fixed = TRUE)
  # an author's own target wins
  expect_match(html, 'href="https://example.org/c" target="_self"')
  expect_no_match(html, 'example.org/c"[^>]*_blank')
})

test_that("auteur.lua writes the author under the first H1 of a page without a title", {
  skip_without_source()
  f <- file.path(src_root(), "_extensions/txtheme/auteur.lua")
  run <- function(yaml, body = c("Avant", "", "# Le titre", "", "Texte"))
    pandoc_lua(c("---", yaml, "---", "", body), f)

  # a session page: the name follows the H1, and nothing is left above it
  html <- run('author: "Brice Nocenti"')
  expect_match(html, paste0('<h1 id="le-titre">Le titre</h1>\\s*<div class="txtheme-byline">\\s*',
                            '<span class="txtheme-author">Brice Nocenti</span>'))
  expect_lt(regexpr("Avant", html), regexpr("txtheme-byline", html))
  # a list, of strings or of {name:}, reads as one line
  expect_match(run(c("author:", "  - name: A B", "  - C D")),
               '<span class="txtheme-author">A B, C D</span>', fixed = TRUE)
  # with no author the line is still written: webexercises puts its reset button in it
  expect_match(run("lang: fr"), '<div class="txtheme-byline">\\s*</div>')
  # a document with a title, and a book, keep Quarto's own block
  expect_no_match(run(c('title: "T"', 'author: "X"')), "txtheme-byline", fixed = TRUE)
  expect_no_match(run(c("livre: true", 'author: "X"')), "txtheme-byline", fixed = TRUE)
})

test_that("diapos.lua writes a deck's measure, and only a plausible one", {
  skip_without_source()
  pandoc <- Sys.which("pandoc")
  skip_if(pandoc == "", "pandoc is not on the PATH")
  f <- file.path(src_root(), "_extensions/txtheme/diapos.lua")
  head <- function(yaml) {
    out <- suppressWarnings(system2(pandoc, c("-f", "markdown", "-t", "html", "-s", "--metadata", "title=T",
                                              "--lua-filter", shQuote(f)),
                                    input = c("---", yaml, "---", "", "x"), stdout = TRUE, stderr = TRUE))
    paste(out, collapse = "\n")
  }
  expect_match(head(c("presentation:", "  mesure: 36")), "--tx-slide-measure: 36em;", fixed = TRUE)
  expect_match(head(c("presentation:", "  mesure: \"44em\"")), "--tx-slide-measure: 44em;", fixed = TRUE)
  # out of range or not a number: nothing written, the theme's 40em stays
  expect_no_match(head(c("presentation:", "  mesure: 200")), "--tx-slide-measure", fixed = TRUE)
  expect_no_match(head(c("presentation:", "  mesure: \"40em; color: red\"")), "--tx-slide-measure", fixed = TRUE)
  # with a colour, both in the one <style>
  expect_match(head(c("presentation:", "  mesure: 38", "  couleur: \"#336699\"")),
               "--tx-slide-measure: 38em; } html:root { --tx-slide-accent: #336699;", fixed = TRUE)
  # a deck's colour is also a chart's single series, at its LIGHT value in both modes
  css <- head(c("presentation:", "  couleur:", "    clair: \"#336699\"", "    sombre: \"#99BBDD\""))
  expect_match(css, "html:root { --tx-slide-accent: #336699; --tx-fig-serie: #336699; }", fixed = TRUE)
  expect_match(css, "--tx-slide-accent: #99BBDD; --tx-fig-serie: #336699; }", fixed = TRUE)
})


test_that("figures.lua inlines a marked SVG with its alternative text, and nothing else", {
  skip_without_source()
  f <- file.path(src_root(), "_extensions/txtheme/figures.lua")
  dir <- tempfile("txfig"); dir.create(dir)
  svg <- function(name, mark, bytes = 0) {
    p <- file.path(dir, name)
    writeLines(c("<?xml version='1.0' encoding='UTF-8' ?>",
                 sprintf("<svg %sxmlns='http://www.w3.org/2000/svg' viewBox='0 0 10 10'>",
                         if (mark) "class='tx-fig' " else ""),
                 "<rect style='fill: var(--tx-fig-serie, #1B7EC2);'/>",
                 if (bytes) sprintf("<!-- %s -->", strrep("x", bytes)), "</svg>"), p)
    p
  }
  a <- svg("a.svg", TRUE); b <- svg("b.svg", FALSE)
  html <- pandoc_lua(c(sprintf("![Le taux & la part](%s)", a), "", sprintf("![Sans marque](%s)", b)), f)
  # the marked one is the SVG itself, prolog gone, named for a screen reader
  expect_match(html, '<svg role="img" aria-label="Le taux &amp; la part" class=\'tx-fig\'', fixed = TRUE)
  expect_no_match(html, "<?xml", fixed = TRUE)
  expect_no_match(html, sprintf('src="%s"', a), fixed = TRUE)
  # an unmarked SVG stays an image: drawn for white paper, it must not be inlined
  expect_match(html, sprintf('<img src="%s"', b), fixed = TRUE)
  # over the threshold, the PNG beside it, on a white card
  big <- svg("c.svg", TRUE, bytes = 2048); writeLines("png", file.path(dir, "c.png"))
  html <- pandoc_lua(c("---", "txtheme-figure-max-ko: 1", "---", "", sprintf("![Dense](%s)", big)), f)
  expect_match(html, 'src="[^"]*c\\.png"[^>]*class="tx-fig-repli"')
  expect_match(html, "background:#FFFFFF", fixed = TRUE)
  # a file that is not there: the image stays, the render goes on
  expect_match(pandoc_lua(sprintf("![x](%s)", file.path(dir, "absent.svg")), f), "<img", fixed = TRUE)
})

