-- Loaded once by busted before the spec files (see .busted). Finds the repository's .toc, reads it
-- the way the client does and defines NewClient (tests/wow.lua). The folder's name is the addon's
-- name, as the game passes it in; nothing here spells it. busted runs from the repository root.

local lfs = require("lfs")
local sh = require("tests.sh")

local tocFile
for entry in lfs.dir(".") do
    if entry:match("%.toc$") then tocFile = entry end
end
ADDON_NAME = assert(tocFile, "no .toc in the repository root"):gsub("%.toc$", "")

local toc = sh.read(tocFile)

---The Lua files an .xml loads, in order, following <Include>s. Comments are skipped.
---@param file string
---@return string[]
local function expandXml(file)
    local text = sh.read(file):gsub("<!%-%-.-%-%->", "")
    local dir = file:match("^(.*)/") or "."
    local files = {}
    for tag, path in text:gmatch('<(%a+)%s+file="([^"]+)"') do
        local target = (dir == "." and "" or dir .. "/") .. path:gsub("\\", "/")
        if tag == "Include" then
            for _, f in ipairs(expandXml(target)) do
                files[#files + 1] = f
            end
        elseif tag == "Script" then
            files[#files + 1] = target
        end
    end
    return files
end

-- The load order: every file the .toc names, an .xml expanded to the Lua files it loads.
TOC_FILES = {}
for line in toc:gmatch("[^\r\n]+") do
    line = line:match("^%s*(.-)%s*$"):gsub("\\", "/")
    if line ~= "" and not line:match("^#") then
        if line:match("%.xml$") then
            for _, file in ipairs(expandXml(line)) do
                TOC_FILES[#TOC_FILES + 1] = file
            end
        else
            TOC_FILES[#TOC_FILES + 1] = line
        end
    end
end

-- The "## Key: value" lines.
TOC_METADATA = {}
for key, value in toc:gmatch("## ([^:\r\n]+):%s*([^\r\n]-)%s*\r?\n") do
    TOC_METADATA[key] = value
end

dofile("tests/wow.lua")
