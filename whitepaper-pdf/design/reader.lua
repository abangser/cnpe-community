--- Pandoc reader: the paper's Hugo markdown, unchanged.
-- Rewrites the two Hugo shortcodes the papers use into something pandoc
-- understands, then hands over to the normal markdown reader:
--
--   {{% alert title="Note" color="primary" %}} ... {{% /alert %}}  -> a note div
--   [text]({{< ref "/resources/glossary/latest#portal" >}})        -> a site URL

local SITE = "https://cloudnativeplatforms.com"

-- Page directories whose public URL differs from their path.
local PAGES = {
  ["/resources/whitepaper/latest"] = "/whitepapers/platforms/",
  ["/resources/maturity-model/latest"] = "/whitepapers/platform-eng-maturity-model/",
  ["/resources/capability-factors/latest"] = "/whitepapers/platform-capability-factors/",
  ["/resources/glossary/latest"] = "/resources/glossary/",
}

local function site_url(ref)
  local path, anchor = ref:match("^([^#]*)(#?.*)$")
  return SITE .. (PAGES[path] or (path .. "/")) .. anchor
end

function Reader(input, opts)
  local text = tostring(input)
  text = text:gsub('{{<%s*ref%s+"([^"]+)"%s*>}}', site_url)
  text = text:gsub('{{%%%s*alert%s+([^\n]-)%s*%%}}', function(args)
    local title = args:match('title="([^"]*)"') or "Note"
    return '\n::: {.pcf-note title="' .. title .. '"}\n'
  end)
  text = text:gsub('{{%%%s*/alert%s*%%}}', '\n:::\n')
  -- Stop rather than print a shortcode in the paper.
  local unknown = text:match("{{[<%%][^\n]*")
  assert(not unknown, "shortcode not supported in the PDF, add it to reader.lua: " .. tostring(unknown))
  return pandoc.read(text, "markdown", opts)
end
