# PURPOSE: read what the browser PAINTS -- the contrast of an element, in both modes, and which
#   boxes scroll sideways because their content is wider than the page leaves them.
# ROLE: the measuring half of screenshot(). contrast() and apca() compute on two hex strings; a page
#   never states its colours as hex -- a band is `color-mix(in oklch, …)`, a box ground is a
#   translucent grey laid over another one. This asks Chromium what it resolved, then does the
#   arithmetic here, with the package's own two functions.
# KEY CONSTRAINTS:
#   - Colours are resolved by painting them on a 1 x 1 canvas and reading the pixel back: whatever
#     CSS syntax the computed style returns (oklch(), color(srgb …), rgb()), the answer is the 8-bit
#     sRGB the screen shows.
#   - The ground is COMPOSITED: every translucent background from the root down to the element is
#     laid over the one before, on white when the root paints nothing. Text with alpha is laid over
#     that ground in turn.
#   - An overflow is the box's own `scrollWidth - clientWidth`, at a window wide enough for the
#     text column to reach its maximum width (1225 px and up in a txtheme page): narrower, every
#     table scrolls sooner or later, and that is not what a document can fix.
#   - Only `background-color` counts. A ground drawn by an image, a gradient or an inset
#     `box-shadow` (Bootstrap's table stripes) is not seen, and neither is `opacity`.
# See: dev/design.md section 10 (the capture engine this reuses).

.TX_MEASURE_JS <- paste0(
  "(function (sel) {",
  "  var el = document.querySelector(sel);",
  "  if (!el) return null;",
  "  var cv = document.createElement('canvas'); cv.width = cv.height = 1;",
  "  var cx = cv.getContext('2d', { willReadFrequently: true });",
  "  function rgba(c) {",
  "    cx.clearRect(0, 0, 1, 1); cx.fillStyle = '#000'; cx.fillStyle = c; cx.fillRect(0, 0, 1, 1);",
  "    var d = cx.getImageData(0, 0, 1, 1).data; return [d[0], d[1], d[2], d[3] / 255];",
  "  }",
  "  function over(top, base) {",
  "    return [0, 1, 2].map(function (i) { return top[i] * top[3] + base[i] * (1 - top[3]); });",
  "  }",
  "  var chain = []; for (var n = el; n && n.nodeType === 1; n = n.parentElement) chain.unshift(n);",
  "  var ground = [255, 255, 255];",
  "  chain.forEach(function (n) {",
  "    var c = rgba(getComputedStyle(n).backgroundColor); if (c[3] > 0) ground = over(c, ground);",
  "  });",
  "  var ink = over(rgba(getComputedStyle(el).color), ground);",
  "  var hex = function (v) { return '#' + v.map(function (x) {",
  "    return ('0' + Math.round(x).toString(16)).slice(-2); }).join('').toUpperCase(); };",
  "  return JSON.stringify({ n: document.querySelectorAll(sel).length,",
  "                          text: hex(ink), background: hex(ground) });",
  "})(%s)")

#' Measure the contrast of an element as the page paints it
#'
#' Opens a rendered page in headless Chromium, once per mode, and reads the text colour and the
#' ground of the FIRST element `selector` matches, as painted: translucent backgrounds are
#' composited down the ancestor chain, and any CSS colour syntax is resolved to sRGB. Then reports
#' [contrast()] (WCAG 2.x) and [apca()] on the two.
#'
#' Only `background-color` is seen: a ground painted by an image, a gradient, an inset `box-shadow`
#' or `opacity` is not.
#'
#' @inheritParams screenshot
#' @param selector A CSS selector. Several may be given; each is measured on its first match.
#' @return A data frame, one row per selector and mode: `mode`, `selector`, `n` (the number of
#'   matches), `text` and `background` (`"#RRGGBB"`), `wcag` and `apca`. Printed as it is measured.
#' @examples
#' \dontrun{
#' measure_contrast("page.html", c(".webex-inset[data-couleur='terrain'] > .webex-title",
#'                                 ".webex-box > .exercise > p > .theorem-title"))
#' }
#' @export
measure_contrast <- function(page, selector,
                             mode    = c("light", "dark"),
                             actions = NULL,
                             width = 1280, height = 900, delay = 0.5) {
  .tx_need_chrome()
  stopifnot(is.character(page), length(page) == 1L,
            is.character(selector), length(selector) >= 1L, all(nzchar(selector)))
  mode <- match.arg(mode, several.ok = TRUE)
  if (!is.null(actions)) actions <- as.character(actions)
  url <- .tx_page_url(page)

  rows <- list()
  for (m in mode) {
    b <- chromote::ChromoteSession$new()
    tryCatch({
      .tx_open(b, url, m, width, height)
      .tx_assert_mode(b, m)
      if (length(actions)) .tx_act(b, actions)
      Sys.sleep(delay)
      for (s in selector) {
        got <- .tx_eval(b, sprintf(.TX_MEASURE_JS, .tx_js_str(s)))
        # WARNING: a selector that finds nothing must STOP, like screenshot(): a missing row would
        #   read as "nothing to worry about".
        if (is.null(got)) stop("nothing matches ", s, " on ", page, call. = FALSE)
        got <- jsonlite::fromJSON(got)
        rows[[length(rows) + 1L]] <- data.frame(
          mode = m, selector = s, n = got$n, text = got$text, background = got$background,
          wcag = round(contrast(got$text, got$background), 2),
          apca = apca(got$text, got$background), stringsAsFactors = FALSE)
      }
    }, finally = b$close())
  }
  out <- do.call(rbind, rows)
  print(out, row.names = FALSE)
  invisible(out)
}


# One row per match: how far its content overflows it, and where it is on the page. The anchor is
# the nearest exercise, else the nearest section, else the nearest id at all -- Quarto keeps no
# chunk label in the html, so this is how a row leads back to the source.
.TX_OVERFLOW_JS <- paste0(
  "(function (sel) {",
  "  var els = Array.from(document.querySelectorAll(sel));",
  "  if (!els.length) return null;",
  "  function txt(e) { return e ? e.textContent.replace(/\\s+/g, ' ').trim().slice(0, 60) : ''; }",
  "  return JSON.stringify(els.map(function (el, i) {",
  "    var a = el.closest('[id^=\"exr-\"]') || el.closest('section[id]') || el.closest('[id]');",
  "    var t = a ? a.querySelector('.theorem-title, h1, h2, h3, h4, h5, h6') : null;",
  "    var c = el.querySelector('caption, .tabxplor-caption') ||",
  "      Array.from(el.querySelectorAll('tbody td, tbody th')).find(function (d) { return txt(d); });",
  "    return { rang: i + 1, ancre: a ? a.id : '', titre: txt(t), premier_libelle: txt(c),",
  "             place: el.clientWidth, largeur: el.scrollWidth };",
  "  }));",
  "})"
)

#' Find the boxes that scroll sideways
#'
#' Opens a rendered page in headless Chromium and lists the elements `selector` matches whose
#' content is wider than the box itself -- by default the scroll box tabxplor wraps every html table
#' in, so: the tables a reader has to scroll to see whole. Each one is located by its nearest
#' exercise, section or id, and the title found there, since the html keeps no chunk label.
#'
#' The window defaults to 1400 px, where the text column of a txtheme page is at its widest: a table
#' listed there scrolls for every reader. To narrow a tabxplor table, wrap its labels shorter --
#' `wrap_rows =`, or the chunk option `tab.wrap_rows` for a table that auto-prints.
#'
#' @inheritParams screenshot
#' @param selector A CSS selector; every match is measured.
#' @return A data frame of the matches that overflow, one row each: `rang` (its rank among all the
#'   matches), `ancre` (the id it was located by), `titre`, `premier_libelle` (its caption, or its
#'   first non-empty cell), `place` and `largeur` (the box's width and its content's, in px) and
#'   `deborde`, the difference. Printed as it is measured; zero rows when nothing overflows.
#' @examples
#' \dontrun{
#' measure_overflow("~/.cache/formations_stat/site/cours/M2S1_multi/M2S1_04.html")
#' }
#' @export
measure_overflow <- function(page, selector = ".tx-scrollbox", actions = NULL,
                             width = 1400, height = 900, delay = 0.5) {
  .tx_need_chrome()
  stopifnot(is.character(page), length(page) == 1L,
            is.character(selector), length(selector) == 1L, nzchar(selector))
  if (!is.null(actions)) actions <- as.character(actions)
  url <- .tx_page_url(page)

  b <- chromote::ChromoteSession$new()
  got <- tryCatch({
    # DESIGN: one mode only -- a width does not change with the colours.
    .tx_open(b, url, "light", width, height)
    if (length(actions)) .tx_act(b, actions)
    Sys.sleep(delay)
    .tx_eval(b, sprintf("%s(%s)", .TX_OVERFLOW_JS, .tx_js_str(selector)))
  }, finally = b$close())
  # WARNING: a selector that finds nothing must STOP, like the two others: an empty answer would
  #   read as "nothing overflows" on the wrong page.
  if (is.null(got)) stop("nothing matches ", selector, " on ", page, call. = FALSE)
  all <- jsonlite::fromJSON(got)
  all$deborde <- all$largeur - all$place
  out <- all[all$deborde > 1, , drop = FALSE]
  message(nrow(out), " of ", nrow(all), " matches overflow at ", width, " px")
  if (nrow(out)) print(out, row.names = FALSE)
  invisible(out)
}
