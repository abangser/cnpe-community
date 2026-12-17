--- Pandoc filter: map the paper's markdown onto the components in pcf-paper.sty.
--
-- The markdown stays plain. Structure alone decides the component:
--
--   "## Abstract"                         cover page 2, followed by the contents
--   <figure> ... </figure>                figure with its caption underneath
--   > quote                               definition statement
--   {{% alert %}}                         note panel (see reader.lua)
--   **Name** alone on a line              principle: name in the rail
--   1. **Name** — *text*                  factor index row
--   "### X" under the factors section     factor opener, on a new page
--   "#### Conformance test(s) ..."        conformance panel
--   "The cost of failing this factor ..." cost panel
--
-- Metadata read: version_label (cover), factors-section (heading id), factor-icons (heading id -> icon),
-- figures-dir (vector artwork), contributors (markdown file),
-- page-break-before (heading ids that start a new page).

---@diagnostic disable: undefined-global
local stringify = pandoc.utils.stringify

-- Points on paper per draw.io pixel. One value for every figure, so a 16 px
-- label always prints at 10 pt and a 14 px one at 8.75 pt, and a figure drawn
-- 598 px wide fills the text column.
local FIGURE_SCALE = 0.625
-- draw.io writes vector PDFs at 0.72 pt per pixel; the PNGs are exported at 3x.
local PDF_UNITS, PNG_UNITS = 1 / 0.72, 1 / 3
local COLUMN_PT, FULL_PT = 374, 476 -- 132 mm and 168 mm, see pcf-tokens.sty

local COST_LEAD = "The cost of failing this factor"

local meta = {}
local input_dir = pandoc.path.directory(PANDOC_STATE.input_files[1] or ".")

-- ---------------------------------------------------------------- helpers ---
local function raw(s) return pandoc.RawBlock("latex", s) end

local function tex(inlines)
  local out = pandoc.write(pandoc.Pandoc({ pandoc.Plain(inlines) }), "latex")
  return (out:gsub("%s+$", ""))
end

local function starts_with(block, prefix)
  return block.t == "Para" and stringify(block):sub(1, #prefix) == prefix
end

--- The only inline of a paragraph, if it is of type `t` ("Strong", "Emph").
local function sole(block, t)
  if block and block.t == "Para" and #block.content == 1 and block.content[1].t == t then
    return block.content[1].content
  end
end

-- ---------------------------------------------------------------- figures ---
-- The site writes figures as raw HTML; pandoc would drop them from LaTeX.
local function is_html(el, pattern)
  return (el.t == "RawBlock" or el.t == "RawInline") and el.format == "html"
    and el.text:match(pattern) ~= nil
end

local function read_file(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local data = f:read("a")
  f:close()
  return data
end

--- Prefer the vector export of a figure; fall back to the site's PNG.
local function artwork(src)
  local stem = pandoc.path.split_extension(pandoc.path.filename(src))
  local vector = pandoc.path.join({ meta.figures, stem .. ".pdf" })
  local data = read_file(vector)
  if data then
    local left, right = data:match("/MediaBox%s*%[%s*([-%d.]+)%s+[-%d.]+%s+([-%d.]+)")
    if left then return vector, (right - left) * PDF_UNITS end
  end
  local path = pandoc.path.join({ input_dir, src })
  data = assert(read_file(path), "figure not found: " .. path)
  return path, pandoc.image.size(data).width * PNG_UNITS
end

local function figure(src, caption)
  local path, units = artwork(src)
  local width = units * FIGURE_SCALE
  -- A hair over the column (the crop margin) still counts as column width.
  width = math.min(width, width <= COLUMN_PT * 1.02 and COLUMN_PT or FULL_PT)
  return raw(string.format("\\pcffigure{%.1fbp}{%s}{%s}{%s}", width, path,
    tex({ pandoc.Str(stringify(caption)) }), tex(caption)))
end

local function figures(blocks)
  local out, fig = pandoc.Blocks({}), nil
  for _, block in ipairs(blocks) do
    if is_html(block, "^<figure[%s>]") then
      fig = { caption = pandoc.Inlines({}) }
    elseif fig and is_html(block, "^</figure>") then
      if fig.src then out:insert(figure(fig.src, fig.caption)) end
      fig = nil
    elseif fig then
      if is_html(block, "^<figcaption") then fig.in_caption = true end
      local inlines = block.content or pandoc.List({ block })
      for _, el in ipairs(inlines) do
        if is_html(el, "^<img[%s/>]") then
          fig.src = fig.src or el.text:match('src%s*=%s*"([^"]+)"')
        elseif fig.in_caption and el.t ~= "RawInline" and el.t ~= "RawBlock" then
          fig.caption:insert(el)
        end
      end
      if is_html(block, "^</figcaption") then fig.in_caption = false end
    elseif not (block.t == "Para" or block.t == "Plain") or stringify(block):match("%S") then
      out:insert(block) -- paragraphs holding only <br/> are website spacing
    end
  end
  return out
end

-- -------------------------------------------------------------- components ---
--- 1. **Name** — *text*, for every item.
local function index_rows(list, ids)
  local rows = {}
  for n, item in ipairs(list.content) do
    local line = item[1] and item[1].content
    if not line or #line < 5 or line[1].t ~= "Strong" or line[3].text ~= "—" then return nil end
    local name, text = line[1].content, line[#line]
    local id = ids[stringify(name)]
    local label = id and ("\\hyperlink{%s}{%s}"):format(id, tex(name)) or tex(name)
    rows[n] = ("\\pcfindexrow{%d}{%s}{%s}"):format(n, label,
      tex(text.t == "Emph" and text.content or { text }))
  end
  return raw(table.concat(rows, "\n") .. "\n\\par\\addvspace{3\\pcfunit}")
end

local function panel(env, title, body)
  local out = pandoc.Blocks({ raw(("\\begin{%s}%s"):format(env, title and "{" .. title .. "}" or "")) })
  out:extend(body)
  out:insert(raw(("\\end{%s}"):format(env)))
  return out
end

--- Set the opening words of the cost paragraph as its lead-in.
local function cost_lead(para)
  local lead, rest = pandoc.Inlines({}), pandoc.Inlines({})
  for _, el in ipairs(para.content) do
    (#stringify(lead) < #COST_LEAD and lead or rest):insert(el)
  end
  rest:insert(1, pandoc.RawInline("latex", "\\pcfcostlead{" .. tex(lead) .. "}"))
  return pandoc.Para(rest)
end

local function conformance(title, body)
  local test, cost = pandoc.Blocks({}), pandoc.Blocks({})
  for _, block in ipairs(body) do
    if #cost > 0 then cost:insert(block)
    elseif starts_with(block, COST_LEAD) then cost:insert(cost_lead(block))
    else test:insert(block) end
  end
  -- The factor's figure belongs to its explanation, so it goes in first.
  local out = pandoc.Blocks({ raw("\\pcfbarrier") })
  out:extend(panel("pcfconformance", title, test))
  if #cost > 0 then out:extend(panel("pcfcost", nil, cost)) end
  return out
end

--- "Version 1 authors: A, B (lead), C" -> heading plus name columns.
local function contributors(path)
  local text = path and read_file(path)
  if not text then return {} end
  local out = pandoc.Blocks({ raw("\\clearpage"), pandoc.Header(1, "Contributors", { id = "contributors" }) })
  for _, block in ipairs(pandoc.read(text, "markdown").blocks) do
    local title, names = stringify(block):match("^(Version %d+ %a+): (.+)$")
    if title then
      out:insert(raw("\\subsection*{" .. title .. "}\n\\begin{pcfnames}"))
      for name in names:gmatch("[^,]+") do
        out:insert(raw("\\mbox{" .. tex({ pandoc.Str((name:gsub("^%s+", ""))) }) .. "}\\par"))
      end
      out:insert(raw("\\end{pcfnames}"))
    else
      out:insert(block)
    end
  end
  return out
end

-- --------------------------------------------------------------- document ---
--- The site's version label without its "(latest)" marker: the PDF is a
--- snapshot and may not stay the latest.
local function version(label)
  assert(label, 'no version_label in the front matter, e.g. "version_label: v1.0.0 (latest)"')
  return (stringify(label):gsub("%s*%(latest%)%s*$", ""))
end

function Pandoc(doc)
  local m = doc.meta
  m.version = version(m.version_label)
  meta.figures = stringify(m["figures-dir"] or "")
  meta.factors = stringify(m["factors-section"] or "")
  meta.icons = m["factor-icons"] or {}
  meta.breaks = {}
  for _, id in ipairs(m["page-break-before"] or {}) do meta.breaks[stringify(id)] = true end

  -- The site starts at "##" (the page title is "#"); the PDF starts at level 1.
  local blocks = figures(doc.blocks):walk({
    Header = function(h)
      h.level = math.max(1, h.level - 1)
      return h
    end,
  })

  -- First pass: the factors are the subsections of the factors section.
  local ids, order, section = {}, {}, nil
  for _, b in ipairs(blocks) do
    if b.t == "Header" and b.level == 1 then section = b.identifier end
    if b.t == "Header" and b.level == 2 and section == meta.factors then
      order[#order + 1] = b.identifier
      order[b.identifier] = #order
      ids[stringify(b)] = b.identifier
    end
  end

  local out, i = pandoc.Blocks({}), 1
  section = nil
  while i <= #blocks do
    local b = blocks[i]
    if b.t == "Header" and b.level == 1 then
      if section == "abstract" then out:insert(raw("\\pcfcontents\\clearpage")) end
      section = b.identifier
      if meta.breaks[section] then out:insert(raw("\\clearpage")) end
      out:insert(b)
    elseif b.t == "Header" and order[b.identifier] then
      local tagline = sole(blocks[i + 1], "Emph")
      if tagline then i = i + 1 end
      out:insert(raw(("\\clearpage\\phantomsection\\hypertarget{%s}{}\\label{%s}"):format(b.identifier, b.identifier)
        .. ("\\addcontentsline{toc}{subsection}{%s}"):format(tex(b.content))
        .. ("\\pcffactor{%d}{%d}{%s}{%s}{%s}"):format(order[b.identifier], #order,
          stringify(meta.icons[b.identifier] or "cog"), tex(b.content), tagline and tex(tagline) or "")))
    elseif b.t == "Header" and stringify(b):match("^Conformance test") then
      local body = pandoc.Blocks({})
      while blocks[i + 1] and blocks[i + 1].t ~= "Header" do
        i = i + 1
        body:insert(blocks[i])
      end
      out:extend(conformance(tex(b.content), body))
    elseif sole(b, "Strong") and blocks[i + 1] and blocks[i + 1].t == "Para" then
      i = i + 1
      local para = blocks[i]
      para.content:insert(1, pandoc.RawInline("latex", "\\pcfprinciple{" .. tex(sole(b, "Strong")) .. "}"))
      out:insert(para)
    elseif b.t == "OrderedList" then
      out:insert(index_rows(b, ids) or b)
    elseif b.t == "BlockQuote" then
      out:extend(panel("pcfstatement", nil, b.content))
    elseif b.t == "Div" and b.classes:includes("pcf-note") then
      out:extend(panel("pcfnote", b.attributes.title, b.content))
    else
      out:insert(b)
    end
    i = i + 1
  end
  out:extend(contributors(m.contributors and stringify(m.contributors)))
  return pandoc.Pandoc(out, m)
end
