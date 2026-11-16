-- PURPOSE: a table written in the dialect of mdbooks' dev/presentation/tableaux.md, read into a real
--   table: two header rows, a group per row variable, the reference row in the foot.
-- ROLE: a filter of the txtheme formats, OFF unless the front matter says `txtheme-tableaux: true`
--   (mdbooks-presentation sets it for every séance; a page asks for it). It reads what a human sees
--   in the .md, the shape tab_md() writes:
--   - italic names on the header line: the column variables; the first body row then holds the
--     modalities (and an empty row after it closes the header);
--   - a first column with an empty header and italic cells: the row variables, one tbody per
--     name, the name a vertical label over its rows (`tx-vname`, as tab_html() does);
--   - a label opening on `Total` / `Ensemble` ("Total 2000"): a TOTAL row (`tr.tx-total`, the last
--     one in the foot), or in the header a total column (`tx-total-col`); a bold label that names no
--     total, in a table of numbers: a REFERENCE row or column (`tr.tx-ref`, `tx-ref-col`), the
--     category a regression or a `diff` compares to. tabxplor marks a reference by its bold alone,
--     a total by the rest of its dress (rules, a ground): the two never share a class;
--   - the modalities' column is `tx-stub`, ruled on its right;
--   - an entirely empty row or column: a rule (`tx-filet-haut` on the row below, `tx-filet-gauche`
--     on the column to the right), never a gap.
--   Every table is classed `tx-chiffres` or `tx-texte` (a caption `: {.texte}` / `{.chiffres}`
--   forces it), its numeric cells `n`; widths and inline alignments are reset (the stylesheet
--   aligns), numbers get French typography (U+202F before `%` and between digit groups, U+2212),
--   and tabxplor's background classes (`{.o2}`, `{.u1}`) move up to their cell. A column whose cells
--   hold several fields ("100 % (1 890)", "43 % [37;49] %", a regression's "(4,0) +1,0") gets them
--   in boxes of one width per field (`tx-seg`), so that they line up as tab_html()'s fixed-width
--   figures do; an interval between brackets is an aside, grey (tabxplor's `g1`) outside a total.
--   A value's significance stars, bare after its span, get a box of their own (`tx-etoiles`).
-- KEY CONSTRAINTS:
--   - Only a pipe table's shape is restructured (one header row, one body, no foot, no span); a
--     table that misses the expected shape keeps its rows and only gets its classes. A convention
--     never drops a cell that holds something.
--   - `.questionnaire` and `.tx-reveler` are skipped whole (formations_stat's pages).
--   - Lua's %s does not match U+00A0, U+202F, U+2007 (several bytes): they are folded first.
-- See: mdbooks dev/presentation/tableaux.md section 6; dev/design.md section 8.5.

local NNBSP, MINUS = '\u{202F}', '\u{2212}'
local SPACES = { '\u{00A0}', '\u{202F}', '\u{2007}', '\u{2009}' }

local function fold(s)
  for _, c in ipairs(SPACES) do s = s:gsub(c, ' ') end
  return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end
local function text(cell) return fold(pandoc.utils.stringify(cell.contents)) end
-- WARNING: stringify() says nothing of an image without alt text, a raw inline or a note: an empty
-- string is not an empty cell, and a column read as a blank rule would be dropped with its content.
local function is_empty(cell)
  if cell == nil then return true end
  if text(cell) ~= '' then return false end
  local thing = false
  pandoc.Blocks(cell.contents):walk({
    Image = function() thing = true end, RawInline = function() thing = true end,
    Note = function() thing = true end, RawBlock = function() thing = true end,
  })
  return not thing
end
local function add_class(obj, c)
  local a = obj.attr
  if not a.classes:includes(c) then a.classes:insert(c) end
  obj.attr = a
end

-- The cell's only inline (spaces aside), or nil.
local function sole(cell)
  if cell == nil or #cell.contents ~= 1 then return nil end
  local b = cell.contents[1]
  if b.t ~= 'Plain' and b.t ~= 'Para' then return nil end
  local found
  for _, il in ipairs(b.content) do
    if il.t ~= 'Space' and il.t ~= 'SoftBreak' then
      if found then return nil end
      found = il
    end
  end
  return found
end
local function is_tag(cell, tag) local il = sole(cell); return il ~= nil and il.t == tag end
local function unwrap(cell, tag)
  local il = sole(cell)
  if il and il.t == tag then cell.contents = { pandoc.Plain(il.content) } end
end

local function is_reference_label(cell)
  local s = text(cell)
  return s:match('^Ensemble$') or s:match('^Ensemble ') or s:match('^Total$') or s:match('^Total ')
end

-- 'num', 'text' or 'neutral' (a dash, n.s., an empty cell).
local NEUTRAL = { ['\u{2014}'] = true, ['\u{2013}'] = true, ['-'] = true, ['n.s.'] = true,
                  ['ns'] = true, ['\u{2026}'] = true, ['...'] = true, [''] = true }
local function kind(cell)
  local s = text(cell)
  if NEUTRAL[s] then return 'neutral' end
  local t = s:gsub('%b()', ''):gsub('%b[]', ''):gsub('%*+', '')
  t = t:gsub('\u{2030}', ''):gsub('%%', ''):gsub('\u{20AC}', ''):gsub('pts?%.?', '')
  t = fold(t):gsub('^[%+%-]', ''):gsub('^' .. MINUS, '')
  return t:match('^%d[%d %.,]*$') and 'num' or 'text'
end

-- French number typography inside a numeric cell: what the .md cannot hold (check refuses it).
-- A space before `%` closing an interval ("[37;49] %") is a thin one too: the interval and its unit
-- are one field (below).
local function typeset(cell)
  cell.contents = pandoc.Blocks(cell.contents):walk({
    Inlines = function(ils)
      local out = pandoc.Inlines({})
      for i, il in ipairs(ils) do
        local p, n = ils[i - 1], ils[i + 1]
        if il.t == 'Space' and p and n and p.t == 'Str' and n.t == 'Str'
            and (p.text:match('%d$') and n.text:match('^%d')
                 or (p.text:match('[%d%]%)]$') and (n.text:match('^%%') or n.text:match('^\u{2030}')))) then
          out:insert(pandoc.Str(NNBSP))
        elseif il.t == 'Str' and il.text:match('^%-%d') then
          out:insert(pandoc.Str(MINUS .. il.text:sub(2)))
        else
          out:insert(il)
        end
      end
      return out
    end,
  })
end

-- A cell's words: runs of inlines between spaces, once typeset() has joined a number to its unit
-- and its digit groups. nil when the cell is not one plain block.
local function cell_words(cell)
  if cell == nil or #cell.contents ~= 1 then return nil end
  local b = cell.contents[1]
  if b.t ~= 'Plain' and b.t ~= 'Para' then return nil end
  local ws, cur = {}, {}
  for _, il in ipairs(b.content) do
    if il.t == 'Space' or il.t == 'SoftBreak' then
      if #cur > 0 then ws[#ws + 1] = cur; cur = {} end
    else
      cur[#cur + 1] = il
    end
  end
  if #cur > 0 then ws[#ws + 1] = cur end
  return ws
end
local function words_text(w) return fold(pandoc.utils.stringify(pandoc.Inlines(w))) end
-- A unit left alone by typeset() ("<0,01 %", a value it did not read as a number) joins its value.
local UNIT = { ['%'] = true, ['\u{2030}'] = true, ['pts'] = true, ['pt'] = true }
local function join_units(ws)
  local out = {}
  for _, w in ipairs(ws) do
    if #out > 0 and UNIT[words_text(w)] then
      local prev = out[#out]
      prev[#prev + 1] = pandoc.Str(NNBSP)
      for _, il in ipairs(w) do prev[#prev + 1] = il end
    else
      out[#out + 1] = w
    end
  end
  return out
end

-- The significance stars closing a value ("[+1,0]{.p2}***", "+0,3*"), or standing alone after it
-- ("12,0 ***", where the .md padded a value without a span), taken out of the cell's words: the
-- run of `*`, or nil. tabxplor writes them bare and uncoloured, after the colour span.
local function take_stars(ws, prim)
  local nxt = ws[prim + 1]
  if nxt and words_text(nxt):match('^%*+$') then
    table.remove(ws, prim + 1)
    return words_text(nxt)
  end
  local w = ws[prim]
  local last = w[#w]
  if last and last.t == 'Str' then
    local body, run = last.text:match('^(.-)(%*+)$')
    if run and (body ~= '' or #w > 1) then
      if body == '' then table.remove(w) else w[#w] = pandoc.Str(body) end
      return run
    end
  end
  return nil
end

-- DESIGN: the fields of a column line up as in tab_html(), whose figures are fixed-width: each field
-- is a box as wide as the column's widest in that slot (`ch`, right-aligned), the slots counted from
-- the primary value (the first field that is no bracket) outwards, and a cell without a slot gets
-- an empty box. Equal boxes, right-aligned: the alignment holds whatever the glyphs' widths, where
-- Pandoc has folded the spaces tabxplor aligned the .md with. The stars are a box of their own,
-- glued to the value's and left-aligned (`tx-etoiles`), so that `***` and no star leave the digits
-- in place.
local function align_fields(cells, total)
  local split, any, wstars = {}, false, 0
  for i, cell in ipairs(cells) do
    local ws = cell_words(cell)
    if ws then ws = join_units(ws) end
    if ws and #ws > 0 then
      local prim = 1
      for k, w in ipairs(ws) do
        if not words_text(w):match('^[%(%[]') then prim = k; break end
      end
      local stars = take_stars(ws, prim)
      if stars then wstars = math.max(wstars, utf8.len(stars)); any = true end
      if #ws > 1 then any = true end
      split[i] = { ws = ws, prim = prim, stars = stars }
    end
  end
  if not any then return end
  local npre, npost = 0, 0
  for _, sp in pairs(split) do
    npre = math.max(npre, sp.prim - 1); npost = math.max(npost, #sp.ws - sp.prim)
  end
  local width = {}
  local function slot_of(sp, k) return sp.ws[sp.prim + k] end
  for k = -npre, npost do
    width[k] = 0
    for _, sp in pairs(split) do
      local w = slot_of(sp, k)
      if w then width[k] = math.max(width[k], utf8.len(words_text(w)) or 0) end
    end
  end
  for i, sp in pairs(split) do
    local out = pandoc.Inlines({})
    for k = -npre, npost do
      local w = slot_of(sp, k)
      local classes = { 'tx-seg' }
      if w and k ~= 0 and not total[i] and words_text(w):match('^%[') then classes[2] = 'g1' end
      if k > -npre then out:insert(pandoc.Space()) end
      out:insert(pandoc.Span(w or {}, pandoc.Attr('', classes, { style = ('width:%dch'):format(width[k]) })))
      if k == 0 and wstars > 0 then
        out:insert(pandoc.Span(sp.stars and { pandoc.Str(sp.stars) } or {},
          pandoc.Attr('', { 'tx-seg', 'tx-etoiles' }, { style = ('width:%dch'):format(wstars) })))
      end
    end
    cells[i].contents = { pandoc.Plain(out) }
  end
end

-- A pipe table, untouched by anyone: the only shape the conventions are read on.
local function plain_shape(tbl)
  if #tbl.head.rows > 1 or #tbl.bodies ~= 1 or #tbl.foot.rows > 0 then return false end
  if #tbl.bodies[1].head > 0 then return false end
  local n = #tbl.colspecs
  local rows = { table.unpack(tbl.head.rows) }
  for _, r in ipairs(tbl.bodies[1].body) do rows[#rows + 1] = r end
  for _, r in ipairs(rows) do
    if #r.cells ~= n then return false end
    for _, c in ipairs(r.cells) do
      if c.row_span ~= 1 or c.col_span ~= 1 then return false end
    end
  end
  return true
end

local function row_empty(row)
  for _, c in ipairs(row.cells) do if not is_empty(c) then return false end end
  return true
end

-- Classes only: the table, its numeric cells (a table this filter does not restructure).
local function classify_only(tbl)
  local forced = tbl.attr.classes:includes('texte') and 'tx-texte'
    or (tbl.attr.classes:includes('chiffres') and 'tx-chiffres' or nil)
  local num, all = 0, 0
  for _, b in ipairs(tbl.bodies) do
    for _, r in ipairs(b.body) do
      for i, c in ipairs(r.cells) do
        if i > 1 then
          local k = kind(c)
          if k ~= 'neutral' then all = all + 1 end
          if k == 'num' then num = num + 1; add_class(c, 'n'); typeset(c) end
        end
      end
    end
  end
  add_class(tbl, forced or ((all > 0 and num * 2 >= all) and 'tx-chiffres' or 'tx-texte'))
  return tbl
end

local function restructure(tbl)
  if not plain_shape(tbl) then return classify_only(tbl) end
  local H = tbl.head.rows[1] and tbl.head.rows[1].cells or nil
  local R = {}
  for _, r in ipairs(tbl.bodies[1].body) do R[#R + 1] = r end
  local ncol = #tbl.colspecs

  -- 1. Empty columns (header included) are vertical rules on the column to their right.
  local keep, rule_left, pending = {}, {}, false
  for j = 1, ncol do
    local empty = j > 1 and (H == nil or is_empty(H[j]))
    if empty then
      for _, r in ipairs(R) do if not is_empty(r.cells[j]) then empty = false; break end end
    end
    if empty then
      pending = true
    else
      keep[#keep + 1] = j
      if pending then rule_left[#keep] = true end
      pending = false
    end
  end
  local function pick(cells)
    local out = {}
    for _, j in ipairs(keep) do out[#out + 1] = cells[j] end
    return out
  end
  if H then H = pick(H) end
  for _, r in ipairs(R) do r.cells = pick(r.cells) end
  ncol = #keep

  -- 2. The label column: empty header, italic names, a modality continuing a group below a name.
  local label = false
  if ncol >= 3 and (H == nil or is_empty(H[1])) then
    local names, continued, other = 0, false, false
    for _, r in ipairs(R) do
      local c1 = r.cells[1]
      if not is_empty(c1) then
        if is_tag(c1, 'Emph') then names = names + 1 else other = true end
      elseif not is_empty(r.cells[2]) and names > 0 then
        continued = true
      end
    end
    label = names > 0 and continued and not other
  end
  local stub = label and 2 or 1

  -- 3. The names line: every filled header cell past the stub in italics; row 1 = the modalities.
  local M = nil
  if H then
    local filled, italic = 0, true
    for c = stub + 1, ncol do
      if not is_empty(H[c]) then
        filled = filled + 1
        if not is_tag(H[c], 'Emph') then italic = false end
      end
    end
    if filled > 0 and italic and R[1] and not row_empty(R[1]) then
      M = table.remove(R, 1)
      if R[1] and row_empty(R[1]) then table.remove(R, 1) end  -- the empty row closing the header
    end
  end
  local labels = M and M.cells or H

  -- 4. Which columns hold numbers; the table's kind.
  local forced = tbl.attr.classes:includes('texte') and 'tx-texte'
    or (tbl.attr.classes:includes('chiffres') and 'tx-chiffres' or nil)
  local numeric, data_cols, num_cols = {}, 0, 0
  for c = stub + 1, ncol do
    local n, t = 0, 0
    for _, r in ipairs(R) do
      if not row_empty(r) then
        local k = kind(r.cells[c])
        if k == 'num' then n = n + 1 elseif k == 'text' then t = t + 1 end
      end
    end
    data_cols = data_cols + 1
    if n > 0 and n >= 0.8 * (n + t) then numeric[c] = true; num_cols = num_cols + 1 end
  end
  local tkind = forced or ((data_cols > 0 and num_cols * 2 >= data_cols) and 'tx-chiffres' or 'tx-texte')

  -- 5. The total and reference columns, the total and reference rows (see the header).
  local ref_col, col_class = {}, {}
  if labels then
    for c = stub + 1, ncol do
      local total = is_reference_label(labels[c])
      if total or is_tag(labels[c], 'Strong') then
        ref_col[c] = true; unwrap(labels[c], 'Strong')
        col_class[c] = total and 'tx-total-col' or 'tx-ref-col'
      end
    end
  end
  local bold, filled_stubs = 0, 0
  for _, r in ipairs(R) do
    if not is_empty(r.cells[stub]) then
      filled_stubs = filled_stubs + 1
      if is_tag(r.cells[stub], 'Strong') then bold = bold + 1 end
    end
  end
  local bold_means_ref = tkind == 'tx-chiffres' and bold > 0 and bold < filled_stubs
  local function row_class(r)
    local c = r.cells[stub]
    if is_reference_label(c) then return 'tx-total' end
    if bold_means_ref and is_tag(c, 'Strong') then return 'tx-ref' end
    return nil
  end

  -- 6. The header rows.
  local head_rows = {}
  if M then
    local row1, row2, c = {}, {}, 1
    while c <= ncol do
      local hc, mc = H[c], M.cells[c]
      if c > stub and is_tag(hc, 'Emph') then
        local e = c + 1
        while e <= ncol and is_empty(H[e]) and not rule_left[e] and not ref_col[e] do e = e + 1 end
        unwrap(hc, 'Emph')
        hc.col_span = e - c
        add_class(hc, 'tx-nom')
        if rule_left[c] then add_class(hc, 'tx-filet-gauche') end
        row1[#row1 + 1] = hc
        for k = c, e - 1 do
          local m = M.cells[k]
          if rule_left[k] then add_class(m, 'tx-filet-gauche') end
          if numeric[k] then add_class(m, 'n') end
          row2[#row2 + 1] = m
        end
        c = e
      else
        if not is_empty(hc) and not is_empty(mc) then return classify_only(tbl) end
        local cell = is_empty(mc) and hc or mc
        cell.row_span = 2
        if rule_left[c] then add_class(cell, 'tx-filet-gauche') end
        if col_class[c] then add_class(cell, col_class[c]) end
        if c == stub then add_class(cell, 'tx-stub') end
        row1[#row1 + 1] = cell
        c = c + 1
      end
    end
    local r1 = pandoc.Row(row1); add_class(r1, 'tx-noms')
    local r2 = pandoc.Row(row2); add_class(r2, 'tx-modalites')
    head_rows = { r1, r2 }
  elseif H then
    for c = 1, ncol do
      if rule_left[c] then add_class(H[c], 'tx-filet-gauche') end
      if col_class[c] then add_class(H[c], col_class[c]) end
      if numeric[c] then add_class(H[c], 'n') end
      if c == stub then add_class(H[c], 'tx-stub') end
    end
    head_rows = { pandoc.Row(H) }
  end

  -- 7. The body: rules from empty rows, reference rows, groups of the label column, the foot.
  local groups, current, rule, foot = {}, nil, false, nil
  local rows = {}
  for _, r in ipairs(R) do
    if row_empty(r) then
      rule = true
    else
      if rule then add_class(r, 'tx-filet-haut') end
      rule = false
      local role = row_class(r)
      if role then
        add_class(r, role)
        for _, c in ipairs(r.cells) do unwrap(c, 'Strong') end
      end
      for c = 1, ncol do
        local cell = r.cells[c]
        if rule_left[c] then add_class(cell, 'tx-filet-gauche') end
        if col_class[c] then add_class(cell, col_class[c]) end
        if c == stub then add_class(cell, 'tx-stub') end
        -- a dash in a column of numbers aligns with them
        if numeric[c] and kind(cell) ~= 'text' then add_class(cell, 'n'); typeset(cell) end
        -- tabxplor's background classes (`[12 %]{.o2}`) colour the whole cell, not the text alone
        local il = sole(cell)
        if il and il.t == 'Span' then
          for _, k in ipairs(il.classes) do
            if k:match('^[ou][1-4]$') then add_class(cell, k) end
          end
        end
      end
      rows[#rows + 1] = r
    end
  end
  for c = stub + 1, ncol do
    if numeric[c] then
      local cells, total = {}, {}
      for i, r in ipairs(rows) do
        cells[i] = r.cells[c]
        total[i] = r.attr.classes:includes('tx-total') or r.attr.classes:includes('tx-ref')
          or ref_col[c] or false
      end
      align_fields(cells, total)
    end
  end
  local last = rows[#rows]
  if last and last.attr.classes:includes('tx-total') and #rows > 1 then
    foot = table.remove(rows)
  end

  local bodies = {}
  if label then
    for _, r in ipairs(rows) do
      local name = r.cells[1]
      if not is_empty(name) then
        unwrap(name, 'Emph')
        add_class(name, 'tx-vname')
        current = { rows = { r }, name = name }
        groups[#groups + 1] = current
      elseif current then
        table.remove(r.cells, 1)
        current.rows[#current.rows + 1] = r
      else
        groups[#groups + 1] = { rows = { r } }   -- before any name: keeps its own empty label
        current = nil
      end
    end
    for _, g in ipairs(groups) do
      if g.name then g.name.row_span = #g.rows end
      bodies[#bodies + 1] = pandoc.TableBody(g.rows, {}, 2)
    end
    if foot then
      table.remove(foot.cells, 1)
      foot.cells[1].col_span = 2
    end
    -- the label column's header cell spans the header rows like the corner
  else
    bodies = { pandoc.TableBody(rows, {}, 1) }
  end

  tbl.head = pandoc.TableHead(head_rows)
  tbl.bodies = bodies
  tbl.foot = pandoc.TableFoot(foot and { foot } or {})
  local specs = {}
  for _ = 1, ncol do specs[#specs + 1] = { pandoc.AlignDefault, pandoc.ColWidthDefault } end
  tbl.colspecs = specs
  add_class(tbl, tkind)
  return tbl
end

local function on(meta)
  local v = meta['txtheme-tableaux']
  if v == nil then return false end
  if type(v) == 'boolean' then return v end
  return pandoc.utils.stringify(v) == 'true'
end

function Pandoc(doc)
  if not on(doc.meta) then return nil end
  return doc:walk({
    traverse = 'topdown',
    Div = function(div)
      if div.classes:includes('questionnaire') or div.classes:includes('tx-reveler')
          or div.classes:includes('tx-reveler-bloc') then
        return div, false
      end
    end,
    Table = function(tbl)
      if tbl.classes:includes('questionnaire') then return tbl, false end
      return restructure(tbl), false
    end,
  })
end
