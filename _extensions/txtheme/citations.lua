-- PURPOSE: a citation `[@clé, p. 12]` of a course page, rendered from Zotero in the house style,
--   in blue `.reference`, and the page's bibliography generated from what it cites.
-- ROLE: hand-written, contributed by the txtheme-html format (a session page and the book that
--   gathers the sessions). The convention is the library's and mdbooks-presentation's: one key
--   on the quotation's line, never a reference typed by hand.
--     - first mention: the full reference under Zotero's short title; then « Prénom Nom, titre court,
--       op. cit., p. N »;
--       « Ibid. » only within one section (a Header of level 1 to 5; the `######` titles of
--       blocks do not count), so it never sends the reader back across a heading;
--     - a citation inside a folded correction (`solution`, `correction`) does not count as the
--       first mention for the visible text: the reader may never open it;
--     - the bibliography: the page's `::: {#refs}` if it has one, else a `## Bibliographie`
--       appended at the end; in a book, per chapter (each chapter is its own pandoc document).
-- KEY CONSTRAINTS:
--   - the works come from `mdbooks-presentation csl <clés>` (Zotero, else its cache), called only
--     when the page cites something; `$TXTHEME_CSL_CMD` replaces the command. The metadata
--     `txtheme-references: fichier.json` (CSL-JSON) replaces both: tests, a machine without mdbooks.
--   - an unknown key, or Zotero down with the key never cached, STOPS the render: a citation is
--     never printed unchecked.
--   - the positions are computed here, by pandoc.utils.citeproc on synthetic documents with
--     `note_num = 2 x section + 2` (the method of mdbooks' presentation-citations.lua). The page's
--     metadata never carries `bibliography`/`references`/`csl`: Quarto's own citeproc, which runs
--     after the filters, would render the citations again without the sections.
--   - a Cite whose id starts with a Quarto cross-reference prefix (`@sec-x`, `@fig-x`, the
--     `renvoi.lua` ones…) is left to Quarto.
--   - DESIGN: the default slot of a format filter (before Quarto's own filters), measured on
--     Quarto 1.10: the Cites are still there, `{.content-hidden when-meta="livre"}` is already
--     resolved (a first mention in hidden text never steals the full form), and the `@sec-`/`@exr-`
--     cross-references left alone still resolve afterwards.
-- See: dev/design.md § 8.8 (Citations); the style is csl/brice-cours.csl.

local CROSSREF = {
  fig = true, tbl = true, sec = true, eq = true, lst = true, exr = true, thm = true, lem = true,
  cor = true, prp = true, cnj = true, def = true, exm = true, sol = true, rem = true, alg = true,
  apx = true,
}
-- webexercises (pre-ast) has already turned both into a `webex-solution` div by the time this runs
local FOLDED = { solution = true, correction = true, ['webex-solution'] = true }

local function here()
  local src = debug.getinfo(1, 'S').source:gsub('^@', '')
  local dir = src:match('^(.*)[/\\]')
  if dir then return dir end
  return pandoc.path.directory(PANDOC_SCRIPT_FILE)
end

local function work_of(id)
  -- `[@clé#ancre]` cites the work: the anchor names a passage of the library, not a reference.
  return (id:gsub('#[a-z0-9][a-z0-9%-]*$', ''))
end

local function is_citation(cite)
  for _, c in ipairs(cite.citations) do
    local prefix = c.id:match('^(%a+)%-')
    if not (prefix and CROSSREF[prefix]) then return true end
  end
  return false
end

local function is_folded(div)
  for _, cls in ipairs(div.classes) do
    if FOLDED[cls] then return true end
  end
  return false
end

-- === SECTION: reading order ===========================================

-- DESIGN: one traversal serves both passes (record, then replace), so the n-th Cite of the
--   first pass is the n-th of the second. Top-down keeps document order; a folded Div is walked
--   by a nested call that carries the flag, and the outer walk does not descend into it again.
local function scan(blocks, state, folded, on_cite)
  return blocks:walk({
    traverse = 'topdown',
    Header = function(h)
      if h.level <= 5 then state.section = state.section + 1 end
    end,
    Div = function(d)
      if is_folded(d) and not folded then
        d.content = scan(d.content, state, true, on_cite)
        return d, false
      end
    end,
    Cite = function(c)
      if not is_citation(c) then return nil end
      state.n = state.n + 1
      return on_cite(c, state.n, state.section, folded), false
    end,
  })
end

-- === SECTION: the works ================================================

local function read_file(path)
  local fh = io.open(path, 'r')
  if not fh then return nil end
  local text = fh:read('a')
  fh:close()
  return text
end

local function base_dir()
  if quarto and quarto.doc and quarto.doc.input_file then
    return pandoc.path.directory(quarto.doc.input_file)
  end
  return '.'
end

local function command()
  local cmd = os.getenv('TXTHEME_CSL_CMD')
  if cmd and cmd ~= '' then return cmd end
  -- the wrapper lives in ~/.local/bin, which a render launched by the IDE may not have on PATH
  local home = os.getenv('HOME') or ''
  local local_bin = home .. '/.local/bin/mdbooks-presentation'
  if read_file(local_bin) then return local_bin end
  return 'mdbooks-presentation'
end

-- The CSL-JSON of the cited works, as text.
local function works_json(meta, keys)
  if meta['txtheme-references'] then
    local path = pandoc.utils.stringify(meta['txtheme-references'])
    if not pandoc.path.is_absolute(path) then path = pandoc.path.join({ base_dir(), path }) end
    local text = read_file(path)
    if not text then error('txtheme citations : fichier introuvable : ' .. path) end
    local known = {}
    for _, item in ipairs(pandoc.json.decode(text, false)) do known[item.id] = true end
    local missing = {}
    for _, k in ipairs(keys) do
      if not known[k] then missing[#missing + 1] = '@' .. k end
    end
    if #missing > 0 then
      error('txtheme citations : clé(s) absente(s) de ' .. path .. ' : ' .. table.concat(missing, ', '))
    end
    return text
  end
  local args = { 'csl' }
  for _, k in ipairs(keys) do args[#args + 1] = k end
  local ok, out = pcall(pandoc.pipe, command(), args, '')
  if not ok then
    -- WARNING: the command's own message (the unknown key) is on stderr, printed just above.
    error('txtheme citations : `mdbooks-presentation csl` a refusé les clés de la page (' ..
      table.concat(keys, ' ') .. ') ; voir le message au-dessus', 0)
  end
  return out
end

-- === SECTION: citeproc on synthetic documents =========================

local function citeproc(paras, bib, csl, with_bibliography)
  local meta = pandoc.Meta({
    bibliography = bib,
    csl = csl,
    lang = 'fr-FR',
    ['link-citations'] = false,
    ['suppress-bibliography'] = not with_bibliography,
  })
  return pandoc.utils.citeproc(pandoc.Pandoc(paras, meta))
end

-- Render the given sightings in one sequence: n -> inlines.
local function render(seen, bib, csl)
  local paras = pandoc.Blocks({})
  for _, s in ipairs(seen) do
    local cite = s.cite:clone()
    for _, c in ipairs(cite.citations) do
      c.id = work_of(c.id)
      -- DESIGN: never 0 (citeproc reads 0 as « not in a note » and gives no Ibid. before the first
      --   heading); the gap of 2 keeps two sections from ever counting as neighbouring notes.
      c.note_num = 2 * s.section + 2
    end
    paras:insert(pandoc.Para({ cite }))
  end
  local out = citeproc(paras, bib, csl, false)
  local rendered = {}
  for i, block in ipairs(out.blocks) do
    if block.t == 'Para' and seen[i] then
      local first = block.content[1]
      rendered[seen[i].n] = first and first.t == 'Cite' and first.content or block.content
    end
  end
  return rendered
end

local function ends_with_period(inlines)
  return pandoc.utils.stringify(inlines):match('%.$') ~= nil
end

-- « Ibid.. » : a rendered citation ending in a period swallows the period typed after it.
local function one_period(inlines)
  local out = pandoc.Inlines({})
  local i = 1
  while i <= #inlines do
    local el = inlines[i]
    out:insert(el)
    local nxt = inlines[i + 1]
    if el.t == 'Span' and el.classes:includes('citation') and ends_with_period(el.content)
      and nxt and nxt.t == 'Str' and nxt.text:sub(1, 1) == '.' then
      local rest = nxt.text:sub(2)
      if rest ~= '' then out:insert(pandoc.Str(rest)) end
      i = i + 1
    end
    i = i + 1
  end
  return out
end

-- === SECTION: the filter ==============================================

function Pandoc(doc)
  local seen, keys, known = {}, {}, {}
  scan(doc.blocks, { section = 0, n = 0 }, false, function(c, n, section, folded)
    seen[#seen + 1] = { n = n, section = section, folded = folded, cite = c }
    for _, cit in ipairs(c.citations) do
      local k = work_of(cit.id)
      if not known[k] then
        known[k] = true
        keys[#keys + 1] = k
      end
    end
    return nil
  end)
  if #seen == 0 then return nil end

  -- os.tmpname() creates the file: keep its unique name, but pandoc reads the format from `.json`
  local base = os.tmpname()
  os.remove(base)
  local bib = base .. '.json'
  local fh = assert(io.open(bib, 'w'))
  fh:write(works_json(doc.meta, keys))
  fh:close()
  local csl = pandoc.path.join({ here(), 'csl', 'brice-cours.csl' })

  local ok, err = pcall(function()
    -- two sequences: every citation, and the visible ones alone (folded corrections left out)
    local all = render(seen, bib, csl)
    local visible_seen = {}
    for _, s in ipairs(seen) do
      if not s.folded then visible_seen[#visible_seen + 1] = s end
    end
    local visible = render(visible_seen, bib, csl)

    doc.blocks = scan(doc.blocks, { section = 0, n = 0 }, false, function(c, n, _section, folded)
      local inlines = (folded and all[n]) or visible[n] or all[n]
      local ids = {}
      for _, cit in ipairs(c.citations) do ids[#ids + 1] = work_of(cit.id) end
      return pandoc.Span(inlines, { class = 'reference citation', ['data-cites'] = table.concat(ids, ' ') })
    end)
    doc.blocks = doc.blocks:walk({ Inlines = one_period })

    -- the bibliography: one citeproc pass over every work, keeping its #refs Div
    local paras = pandoc.Blocks({})
    for _, k in ipairs(keys) do
      paras:insert(pandoc.Para({ pandoc.Cite({}, { pandoc.Citation(k, 'NormalCitation') }) }))
    end
    local refs
    for _, b in ipairs(citeproc(paras, bib, csl, true).blocks) do
      if b.t == 'Div' and b.identifier == 'refs' then refs = b end
    end
    if not refs then return end
    local placed = false
    doc.blocks = doc.blocks:walk({
      Div = function(d)
        if d.identifier == 'refs' and not placed then
          placed = true
          d.content = refs.content
          d.classes = refs.classes
          return d
        end
      end,
    })
    if not placed then
      doc.blocks:insert(pandoc.Header(2, 'Bibliographie', pandoc.Attr('bibliographie', { 'unnumbered' })))
      doc.blocks:insert(refs)
    end
  end)
  os.remove(bib)
  if not ok then error(err, 0) end
  return doc
end
