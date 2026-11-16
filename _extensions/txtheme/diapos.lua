-- PURPOSE: a deck's own main colour, logo and text measure, for `format: txtheme-revealjs`.
-- ROLE: a filter of the revealjs format. It reads the `presentation:` map of the front matter
--   (mdbooks-presentation merges a course's `_presentation.yml` into it):
--   - `couleur`: a preset's name (presets.lua, generated from the palette: `ube`, the default,
--     `or`), a colour ("#a10e2f": light mode, the dark one derived) or {clair: …, sombre: …}.
--     Written as `--tx-slide-accent` per mode in a <style> of the head; reveal.scss derives every
--     slide surface from it. Its light value is also `--tx-fig-serie`, in both modes: a chart's
--     single series (figures.lua, R/figures.R).
--   - `logo`: a NAME (`ube-sociologie`, a file of logos/ beside this filter) or a path to an .svg:
--     inlined as `presentation-logo-svg`, which title-slide.html prints, so that its colours can
--     follow the mode (an <img> inherits no custom property). Any other path stays an <img>.
--   - `mesure`: the bound of a card's bullets and of a quotation, in em (`36`, `"36em"`; 24 to 60;
--     the theme's default is 40). Written as `--tx-slide-measure`, which reveal.scss reads.
-- KEY CONSTRAINTS:
--   - The dark-mode selector is the one a presentation's head script sets (`data-theme` on
--     <html>), and its <body>: the body carries `quarto-dark`, a dark hook, on which the theme
--     declares its slots again. `html:root` outranks the theme's own declarations.
--   - A colour value is passed through only if it looks like one: no stray CSS from the YAML.
-- See: dev/design.md section 8.5.

local function here()
  local src = debug.getinfo(1, 'S').source
  local path = src:sub(1, 1) == '@' and src:sub(2) or PANDOC_SCRIPT_FILE
  return pandoc.path.directory(path)
end

local function str(v) return v ~= nil and pandoc.utils.stringify(v) or nil end

local PRESETS = dofile(pandoc.path.join({ here(), 'presets.lua' }))

local function colour(v)
  local s = str(v)
  if not s then return nil end
  s = s:gsub('^%s+', ''):gsub('%s+$', '')
  if s:match('^#%x%x%x%x?%x?%x?%x?%x?$') or s:match('^oklch%([%d%.%s%%/]+%)$') then return s end
  return nil
end

local function read(path)
  local f = io.open(path, 'r')
  if not f then return nil end
  local text = f:read('a')
  f:close()
  text = text:gsub('<%?xml.-%?>', ''):gsub('<!%-%-.-%-%->', '')
  return text:match('(<svg.*</svg>)')
end

-- A measure in em, or nil: a bare number or `<n>em`, within what a 16:9 slide can hold.
local function measure(v)
  local s = str(v)
  if not s then return nil end
  local n = tonumber((s:gsub('^%s+', ''):gsub('%s*em%s*$', '')))
  if n and n >= 24 and n <= 60 then return n end
  return nil
end

function Meta(meta)
  local p = meta.presentation
  if type(p) ~= 'table' then return nil end
  local changed = false

  local logo = str(p.logo)
  if logo and logo ~= '' then
    local path
    if not logo:match('[/\\%.]') then
      path = pandoc.path.join({ here(), 'logos', logo .. '.svg' })
    elseif logo:match('%.svg$') then
      path = logo
    end
    local svg = path and read(path)
    if svg then
      meta['presentation-logo-svg'] = pandoc.MetaBlocks({ pandoc.RawBlock('html', svg) })
      changed = true
    end
  end

  local c = p.couleur
  local clair, sombre, titre
  -- WARNING: a string in the metadata is a Lua table too (MetaInlines): the map is told apart by
  --   its keys, never by type() or `.t`.
  local is_map = type(c) == 'table' and (c.clair ~= nil or c.sombre ~= nil)
  local preset = not is_map and c ~= nil and PRESETS[str(c)] or nil
  if preset then
    clair, sombre, titre = preset.clair, preset.sombre, preset.titre_sombre
  elseif is_map then
    clair, sombre = colour(c.clair), colour(c.sombre)
  else
    clair = colour(c)
  end
  local css = {}
  local m = measure(p.mesure)
  if m then table.insert(css, 'html:root { --tx-slide-measure: ' .. m .. 'em; }') end
  if clair or sombre then
    -- DESIGN: a chart's single series takes the deck's colour at its LIGHT value in BOTH modes
    --   (dev/figures.md): the light claret still reads on a dark slide, and it is what the figure's
    --   SVG fallback and its PNG in Word carry.
    local serie = clair and (' --tx-fig-serie: ' .. clair .. ';') or ''
    if clair then table.insert(css, 'html:root { --tx-slide-accent: ' .. clair .. ';' .. serie .. ' }') end
    -- DESIGN: a light colour alone gives the dark one: the same hue, lifted to be read on a dark
    --   ground (the palette's claret goes from L 0.455 to 0.66 the same way).
    local dark = sombre or (clair and ('oklch(from ' .. clair .. ' max(l, 0.66) calc(c * 0.9) h)'))
    local title = titre and (' --tx-slide-title: ' .. titre .. ';') or ''
    table.insert(css, 'html:root[data-theme="dark"], html:root[data-theme="dark"] body { --tx-slide-accent: '
      .. dark .. ';' .. title .. serie .. ' }')
  end
  if #css > 0 then
    local includes = meta['header-includes']
    local list = pandoc.List({})
    if includes ~= nil then
      if type(includes) == 'table' and includes.t == nil and #includes > 0 then
        for _, x in ipairs(includes) do list:insert(x) end
      else
        list:insert(includes)
      end
    end
    list:insert(pandoc.MetaBlocks({ pandoc.RawBlock('html', '<style>' .. table.concat(css, ' ') .. '</style>') }))
    meta['header-includes'] = list
    changed = true
  end
  if changed then return meta end
end
