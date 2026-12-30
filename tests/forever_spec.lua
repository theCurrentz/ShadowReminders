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
assert(toc:find("## Dependencies: ShadowUI", 1, true), "declares ShadowUI dependency")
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

-- 5. ShadowUI extension wiring
local fakeShadowUI = {
  editHosts = {},
  skinCallbacks = {},
  optionsGroups = {},
}
function fakeShadowUI:ApplyLortiShadow(host, pad, size, anchor, alpha)
  self.lastShadow = { host = host, pad = pad, size = size, anchor = anchor, alpha = alpha }
end
function fakeShadowUI:ApplyChatFont(fs, size)
  self.lastFont = { fs = fs, size = size }
end
function fakeShadowUI:RegisterEditHost(spec)
  self.editHosts[spec.id] = spec
end
function fakeShadowUI:RegisterSkinCallback(key, fn)
  self.skinCallbacks[key] = fn
end
function fakeShadowUI:RegisterOptionsGroup(key, group)
  self.optionsGroups[key] = group
end
function fakeShadowUI:OpenOptions(groupKey)
  self.openedGroup = groupKey
end
function fakeShadowUI:NotifyOptionsChange()
  self.notified = true
end
function fakeShadowUI:SetEditSession(session)
  self.editSession = session
  self.editMode = session == "layout"
end
function fakeShadowUI:ApplyEditSession(reapply)
  self.appliedEdit = reapply
end

_G.LibStub = function(name)
  if name == "AceAddon-3.0" then
    return {
      GetAddon = function(_, addon)
        if addon == "ShadowUI" then
          return fakeShadowUI
        end
      end,
    }
  end
end

local ns = {}
assert(loadfile(root .. "core/init.lua"))("ShadowReminders", ns)
assert(loadfile(root .. "ui/options.lua"))("ShadowReminders", ns)

ns:RegisterWithShadowUI()
assert(fakeShadowUI.editHosts.remind, "registers remind edit host with ShadowUI")
assert(fakeShadowUI.editHosts.blessings, "registers blessings edit host with ShadowUI")
assert(fakeShadowUI.editHosts.remind.hideWhenHidden == true, "remind edit host hides when frame hidden")
assert(type(fakeShadowUI.skinCallbacks.reminders) == "function", "registers reminders skin callback")

ns.Options.Init()
assert(fakeShadowUI.optionsGroups.reminders, "registers Reminders group in /sui")
assert(fakeShadowUI.optionsGroups.reminders.name == "Reminders", "group is named Reminders")
assert(fakeShadowUI.optionsGroups.reminders.args.useReminders, "has Enable reminders toggle")
assert(fakeShadowUI.optionsGroups.reminders.args.remindScale, "has Missing box scale slider")
assert(fakeShadowUI.optionsGroups.reminders.args.blessingsScale, "has Blessings box scale slider")

ns.Options.Open()
assert(fakeShadowUI.openedGroup == "reminders", "/sremind opens /sui to reminders group")

local dummyFrame = {}
ns:ApplyShadow(dummyFrame, 4, 4, dummyFrame, 0.55)
assert(fakeShadowUI.lastShadow and fakeShadowUI.lastShadow.host == dummyFrame,
  "ApplyShadow delegates to ShadowUI:ApplyLortiShadow")

local dummyFS = {}
ns:ApplyChatFont(dummyFS, 12)
assert(fakeShadowUI.lastFont and fakeShadowUI.lastFont.fs == dummyFS and fakeShadowUI.lastFont.size == 12,
  "ApplyChatFont delegates to ShadowUI:ApplyChatFont")

ns:ToggleEditMode(true)
assert(fakeShadowUI.editMode == true and ns:IsEditMode() == true, "ToggleEditMode enters ShadowUI Layout Edit Mode")
ns:ToggleEditMode(false)
assert(fakeShadowUI.editMode == false and ns:IsEditMode() == false, "ToggleEditMode exits ShadowUI Layout Edit Mode")

print("forever_spec OK")
