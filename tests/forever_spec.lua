-- Static safety, Forever TOC, secret-value guard, Lua 5.1, and asset verification.
-- Run: lua tests/forever_spec.lua

local root = (arg and arg[0] or ""):match("^(.*)tests[/\\]") or ""

local function readAll(rel)
  local fh = assert(io.open(root .. rel, "r"), "missing file: " .. rel)
  local data = fh:read("*a")
  fh:close()
  return data
end

local function fileExists(rel)
  local fh = io.open(root .. rel, "rb")
  if fh then
    fh:close()
    return true
  end
  return false
end

-- 1. TOC trio matches and targets Forever 16001
local toc = readAll("ShadowReminders.toc")
local forever = readAll("ShadowReminders_Forever.toc")
local camelot = readAll("ShadowReminders_Camelot.toc")
assert(toc:find("## Interface: 16001", 1, true), "base TOC must declare Interface: 16001")
assert(toc == forever and forever == camelot, "base, Forever, and Camelot TOC files must match")
assert(toc:find("## SavedVariables: ShadowRemindersDB", 1, true), "declares SavedVariables")
assert(not toc:find("Interface: 11509", 1, true), "must not declare Era")
assert(not toc:find("Interface: 20506", 1, true), "must not declare TBC")

-- 2. Parse every Lua file listed in TOC and enforce conventions
local luaFiles = {}
for line in toc:gmatch("[^\r\n]+") do
  local trimmed = line:match("^%s*(.-)%s*$")
  if trimmed ~= "" and not trimmed:match("^#") and trimmed:match("%.lua$") then
    luaFiles[#luaFiles + 1] = trimmed:gsub("\\", "/")
  end
end
assert(#luaFiles >= 4, "TOC must list all core and UI modules")

local forbiddenPatterns = {
  { pat = "COMBAT_LOG_EVENT_UNFILTERED", msg = "must not register CLEU" },
  { pat = "CombatLogGetCurrentEventInfo", msg = "must not call CombatLogGetCurrentEventInfo" },
  { pat = "UnitBuff%(", msg = "must not call legacy UnitBuff" },
  { pat = "UnitDebuff%(", msg = "must not call legacy UnitDebuff" },
  { pat = "ActionButton_UpdateCooldown", msg = "must not touch ActionButton_UpdateCooldown" },
  { pat = "table%.unpack", msg = "Lua 5.1 has no table.unpack" },
  { pat = "%s_ENV%s", msg = "Lua 5.1 has no _ENV" },
  { pat = "require%(", msg = "WoW addons cannot call require()" },
  { pat = "dofile%(", msg = "WoW addons cannot call dofile()" },
  { pat = "loadfile%(", msg = "WoW addons cannot call loadfile()" },
  { pat = "[^%w_]io%.", msg = "WoW addons cannot use io" },
  { pat = "[^%w_]os%.", msg = "WoW addons cannot use os" },
}

for i = 1, #luaFiles do
  local rel = luaFiles[i]
  local src = readAll(rel)
  local chunk, err = loadfile(root .. rel)
  assert(chunk ~= nil, "Lua syntax error in " .. rel .. ": " .. tostring(err))
  assert(src:find("local addonName, ns = ...", 1, true), rel .. " must start with local addonName, ns = ...")
  local codeOnly = src:gsub("%-%-%[%[.-%]%]", " "):gsub("%-%-[^\n]*", " ")
  for j = 1, #forbiddenPatterns do
    local rule = forbiddenPatterns[j]
    assert(not codeOnly:find(rule.pat), rel .. ": " .. rule.msg)
  end
  assert(not codeOnly:find("%sgoto%s"), rel .. ": Lua 5.1 has no goto")
  assert(not codeOnly:find("//"), rel .. ": Lua 5.1 has no floor division //")
end

-- 3. Panel enforces secret-value guards
local panel = readAll("ui/panel.lua")
assert(panel:find("ShouldAurasBeSecret", 1, true), "panel checks C_Secrets.ShouldAurasBeSecret")
assert(panel:find("issecretvalue", 1, true), "panel guards values with issecretvalue")
assert(panel:find("issecrettable", 1, true), "panel guards tables with issecrettable")

-- 4. Init reads SavedVariables inside ADDON_LOADED
local init = readAll("core/init.lua")
assert(init:find("ADDON_LOADED", 1, true), "init reads SavedVariables on ADDON_LOADED")

-- 5. Media exists on disk
assert(fileExists("media/outer_shadow.tga"), "missing media/outer_shadow.tga")

print("forever_spec OK")
