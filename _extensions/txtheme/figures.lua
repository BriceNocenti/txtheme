-- PURPOSE: inline a chart's SVG in the page, so that its colours follow the light/dark mode.
-- ROLE: a filter of both formats (txtheme-html, txtheme-revealjs). An Image whose file is an .svg
--   MARKED `class="tx-fig"` on its root -- what txtheme::tx_save_svg() and a chunk under
--   txtheme::tx_knitr_figures() write -- becomes the SVG itself. Inlined, it inherits the page's
--   custom properties: its `var(--tx-fig-*, #literal)` colours take the mode's values. An <img>
--   inherits nothing and keeps the literals (the light half).
-- KEY CONSTRAINTS:
--   - The substitution is made in the AST, after pandoc has READ the Markdown: pandoc never parses
--     the SVG as HTML (the RawInline is written out verbatim), so a large figure costs its bytes in
--     the page and nothing in pandoc's reader.
--   - An unmarked .svg is left alone: drawn for white paper, it would turn unreadable on a dark page.
--   - Above `txtheme-figure-max-ko` (front matter; 500 by default) the PNG beside the SVG is taken
--     instead, on a white card (tx_save_svg() writes one; a dense scatter is lighter as pixels). A
--     chunk's SVG has none: it is inlined with a warning that names `#| dev: ragg_png`.
--   - The default entry point sees an Image inside Quarto's figure float too (measured on 1.10); the
--     float keeps its caption, so the alternative text is read from the image's own attributes.
-- See: dev/design.md section 8.7, R/figures.R.

local MAX_KO = 500

local function exists(path)
  local f = io.open(path, 'r')
  if f then f:close() return true end
  return false
end

-- The file an Image names: as written (pandoc's working directory), then beside the document,
-- then along the resource path.
local function resolve(src)
  if exists(src) then return src end
  local dirs = {}
  if quarto and quarto.doc and quarto.doc.input_file then
    table.insert(dirs, pandoc.path.directory(quarto.doc.input_file))
  end
  for _, d in ipairs(PANDOC_STATE.resource_path or {}) do table.insert(dirs, d) end
  for _, d in ipairs(dirs) do
    local p = pandoc.path.join({ d, src })
    if exists(p) then return p end
  end
  return nil
end

local function slurp(path)
  local f = io.open(path, 'rb')
  if not f then return nil end
  local text = f:read('a')
  f:close()
  return text
end

local function attr_escape(s)
  return (s:gsub('&', '&amp;'):gsub('"', '&quot;'):gsub('<', '&lt;'):gsub('>', '&gt;'))
end

local function warn(msg)
  io.stderr:write('[txtheme figures] ' .. msg .. '\n')
end

local function read_meta(meta)
  local v = meta['txtheme-figure-max-ko']
  local n = v and tonumber(pandoc.utils.stringify(v))
  if n then MAX_KO = n end
end

local function inline(img)
  if not (FORMAT:match('html') or FORMAT:match('revealjs')) then return nil end
  local src = img.src
  if not src:match('%.svg$') or src:match('^%a+:') then return nil end
  local path = resolve(src)
  if not path then
    warn('figure not found, left as an image: ' .. src)
    return nil
  end
  local text = slurp(path)
  if not text or not text:match('<svg[^>]-class=[\'"][^\'"]*tx%-fig') then return nil end

  if #text > MAX_KO * 1024 then
    local png = src:gsub('%.svg$', '.png')
    if resolve(png) then
      warn(string.format('%s is %d ko, over %d: the PNG is shown instead, on a white card', src,
        math.floor(#text / 1024), MAX_KO))
      img.src = png
      img.classes:insert('tx-fig-repli')
      -- DESIGN: an inline style, not a stylesheet rule: the PNG carries the light half's colours, so its
      --   ground is white in both modes, and no txtheme stylesheet names a colour of its own.
      img.attributes['style'] = 'background:#FFFFFF;border-radius:.4em;padding:.3em;'
      return img
    end
    warn(string.format('%s is %d ko, over %d, and has no PNG beside it: inlined anyway (a chunk: '
      .. '`#| dev: ragg_png` draws it as pixels)', src, math.floor(#text / 1024), MAX_KO))
  end

  local svg = text:gsub('<%?xml.-%?>', ''):gsub('<!%-%-.-%-%->', ''):match('(<svg.*</svg>)')
  if not svg then return nil end
  local label = img.attributes['fig-alt'] or img.attributes['alt'] or pandoc.utils.stringify(img.caption)
  local aria = 'role="img"'
  if label and label ~= '' then aria = aria .. ' aria-label="' .. attr_escape(label) .. '"' end
  -- DESIGN: the root's own role and aria-label give way to these: a tag with an attribute twice
  --   keeps the first, so a file's stale label would win over the slide's alt text.
  local open = svg:match('^<svg[^>]*>')
  local root = open:gsub('%s+role="[^"]*"', ''):gsub('%s+aria%-label="[^"]*"', '')
  -- WARNING: a replacement string reads `%` as a capture: an alt text that says « 58 % » broke the
  --   render ("invalid use of '%' in replacement string"). Escape it before gsub.
  root = root:gsub('^<svg ', '<svg ' .. aria:gsub('%%', '%%%%') .. ' ', 1)
  return pandoc.RawInline('html', root .. svg:sub(#open + 1))
end

-- Two passes, in order: the threshold is read from the front matter before any image is seen
-- (in one pass pandoc would visit the images first and Meta last).
return {
  { Meta = read_meta },
  { Image = inline },
}
