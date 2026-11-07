-- PURPOSE: a session page names its author UNDER its title, not above it.
-- ROLE: hand-written, contributed by the txtheme-html format next to renvoi.lua and liens.lua. A
--   page whose header says `pagetitle:` and no `title:` carries its title as the first H1 of the
--   body (dev/design.md §8.3). Quarto would still emit `#title-block-header` for the author alone,
--   and that block is written by the template BEFORE the body: the name, and whatever a script
--   anchors to the block, would sit above the title. This filter takes the author out of the
--   metadata and writes it as a `.txtheme-byline` div right after that H1 instead.
-- KEY CONSTRAINTS:
--   - it runs in the format's DEFAULT slot, after Quarto's normalisation, and so empties the three
--     keys that stage leaves: `author`, `authors` and `by-author` (plus `by-affiliation`). The
--     template writes a title block only `$if(title)$ … $elseif(by-author)$ …`. Measured on Quarto
--     1.10: at `pre-ast` emptying `author` is not enough -- the project's `author:` comes back and
--     `by-author` is rebuilt from it, so the block above the title survives.
--   - it acts on a STANDALONE page only: a document with a `title` keeps Quarto's own block (the
--     title is in it, the author under it, all in order), and so does a book (`livre: true`), whose
--     chapters get their title block from the chapter heading.
--   - the byline is always written, even with no author: webexercises puts its reset button in it
--     (webex_bar()), so the button is on the author's line, under the title, on every session page.
--   - `author-meta` keeps `<meta name="author">` in the head, which the template reads from there.

local function names(author)
  if author == nil then return {} end
  local list = pandoc.utils.type(author) == "List" and author or { author }
  local out = {}
  for _, a in ipairs(list) do
    local n = (type(a) == "table" and a.name) and a.name or a
    local s = pandoc.utils.stringify(n)
    if s ~= "" then table.insert(out, s) end
  end
  return out
end

local function byline(doc)
  local m = doc.meta
  if m.title or m.livre then return nil end

  local who = names(m.author)
  local div = pandoc.Div({}, pandoc.Attr("", { "txtheme-byline" }))
  if #who > 0 then
    local txt = table.concat(who, ", ")
    div.content = { pandoc.Plain({ pandoc.Span(pandoc.Str(txt), pandoc.Attr("", { "txtheme-author" })) }) }
    m["author-meta"] = pandoc.MetaString(txt)
  end
  m.author, m.authors, m["by-author"], m["by-affiliation"] = nil, nil, nil, nil

  local at = 0
  for i, b in ipairs(doc.blocks) do
    if b.t == "Header" and b.level == 1 then at = i; break end
  end
  doc.blocks:insert(at + 1, div)
  doc.meta = m
  return doc
end

return { { Pandoc = byline } }
