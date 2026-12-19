# GUARDS: the annotation class names -- TX_ANNOTATIONS (R/aaa-palette.R), inst/prose/annotations.scss,
#   the two generated stylesheets and the two copies of annotations.json. A spelling a stylesheet
#   forgets renders with no colour, and nothing else says so.

# The class names a stylesheet gives a rule to: every `.name` in a selector, before its `{`.
css_classes <- function(lines) {
  sel <- unlist(regmatches(lines, gregexpr("^[^{}/*]*\\{", lines)))
  unique(sub("^\\.", "", unlist(regmatches(sel, gregexpr("\\.[A-Za-z][A-Za-z0-9_-]*", sel)))))
}

test_that("every spelling of every annotation class has a rule, in the source and both outputs", {
  skip_without_source()
  names_all <- txtheme:::tx_annotation_names()
  for (f in c("inst/prose/annotations.scss", "_extensions/txtheme/txtheme-annotations.css",
              "inst/pkgdown/BS5/assets/txtheme-annotations.css")) {
    got <- css_classes(readLines(file.path(src_root(), f), warn = FALSE))
    expect_equal(setdiff(names_all, got), character(0), info = f)
  }
})

test_that("a short name shares its rule with its long name", {
  skip_without_source()
  lines <- readLines(file.path(src_root(), "inst/prose/annotations.scss"), warn = FALSE)
  sel <- unlist(regmatches(lines, gregexpr("^[^{}/*]*\\{", lines)))
  for (nm in names(txtheme:::TX_ANNOTATIONS)) {
    r <- txtheme:::TX_ANNOTATIONS[[nm]]
    own <- if (is.null(r$rend_comme) || is.na(r$rend_comme)) nm else r$rend_comme
    hit <- grep(paste0("\\.", own, "(?![A-Za-z0-9_-])"), sel, perl = TRUE, value = TRUE)
    expect_true(any(grepl(paste0("\\.", r$court, "(?![A-Za-z0-9_-])"), hit, perl = TRUE)), info = nm)
  }
})

test_that("annotations.json carries the grid, every class with its short name", {
  skip_without_source()
  for (f in c("inst/annotations.json", "_extensions/txtheme/annotations.json")) {
    js <- jsonlite::fromJSON(file.path(src_root(), f), simplifyVector = FALSE)
    expect_setequal(names(js$classes), names(txtheme:::TX_ANNOTATIONS))
    expect_equal(js$classes$reflexivite$court, "refl", info = f)
    expect_equal(unlist(js$classes$non$alias), c("erreur", "error"), info = f)
    expect_equal(js$classes[["stat-preciser"]]$rend_comme, "preciser", info = f)
  }
})

test_that("no spelling names two classes", {
  n <- txtheme:::tx_annotation_names()
  expect_false(anyDuplicated(n) > 0)
  expect_true(all(c("prob", "res", "struct", "ref", "terr", "refl", "pert", "prec", "com",
                    "stat-pert", "stat-prec") %in% n))
})
