--[[
  Purpose: Bootstrap Shadow Reminders SavedVariables, slash commands, font/shadow
           helpers, screen-relative anchor math, and unlock/move mode.
  Deps: SavedVariables ShadowRemindersDB
  Public: ns:GetSettings(), ns:ApplyChatFont(), ns:ApplyShadow(),
          ns:RelativeScreenAnchor(), ns:ToggleEditMode(), ns:ResetDefaults(),
          ns:Print()
]]

local addonName, ns = ...
ns = ns or {}

ns.ADDON_NAME = addonName or "ShadowReminders"
ns.DISPLAY_NAME = "Shadow Reminders"

local DEFAULTS = {
  useReminders = true,
  remindPoint = "TOP",
  remindRelativePoint = "TOP",
  remindX = 0,
  remindY = -80,
  remindScale = 1,
  blessingsPoint = "TOP",
  blessingsRelativePoint = "TOP",
  blessingsX = 240,
  blessingsY = -80,
  blessingsScale = 1,
}

local SHADOW_FILE = "Interface\\AddOns\\ShadowReminders\\media\\outer_shadow"
local SHADOW_PAD = 4
local SHADOW_SIZE = 5

local function copyDefaults(dst, src)
  for k, v in pairs(src) do
    if dst[k] == nil then
      dst[k] = v
    end
  end
  return dst
end

function ns:Print(msg)
  local text = "|cffc4a4ffShadow Reminders|r: " .. tostring(msg)
  if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
    DEFAULT_CHAT_FRAME:AddMessage(text)
  end
end

function ns:GetSettings()
  if type(self.db) ~= "table" then
    self.db = copyDefaults({}, DEFAULTS)
  end
  return self.db
end

function ns:ResetDefaults()
  local db = self:GetSettings()
  for k, v in pairs(DEFAULTS) do
    db[k] = v
  end
  if self.RefreshReminders then
    self:RefreshReminders()
  end
  if self.Options and self.Options.Refresh then
    self.Options.Refresh()
  end
  self:Print("Settings and positions reset to defaults.")
end

function ns:ApplyChatFont(fontString, size)
  if not fontString or not fontString.SetFont then
    return
  end
  local file, _, flags
  local chat = _G.ChatFrame1
  if chat and chat.GetFont then
    file, _, flags = chat:GetFont()
  end
  if not file and STANDARD_TEXT_FONT then
    file = STANDARD_TEXT_FONT
  end
  if not file then
    return
  end
  local pixels = type(size) == "number" and math.floor(size + 0.5) or 12
  if pixels < 8 then
    pixels = 8
  elseif pixels > 32 then
    pixels = 32
  end
  fontString:SetFont(file, pixels, flags or "")
end

function ns:ApplyShadow(host, pad, size, anchor, alpha)
  if not host or not CreateFrame then
    return
  end
  pad = pad or SHADOW_PAD
  size = size or SHADOW_SIZE
  anchor = anchor or host
  alpha = alpha or 0.55
  local locked = InCombatLockdown and InCombatLockdown()
  local shadow = host.shadowRemindersDrop
  if not shadow then
    if locked then
      return
    end
    shadow = CreateFrame("Frame", nil, host)
    host.shadowRemindersDrop = shadow
    shadow:SetPoint("TOPLEFT", anchor, "TOPLEFT", -pad, pad)
    shadow:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", pad, -pad)
    if shadow.EnableMouse then
      shadow:EnableMouse(false)
    end
    local function corner(point, left, right)
      local texture = shadow:CreateTexture(nil, "BACKGROUND")
      texture:SetTexture(SHADOW_FILE)
      texture:SetVertexColor(0, 0, 0, alpha)
      texture:SetTexCoord(left, right, 0.0625, 0.9375)
      texture:SetSize(size, size)
      texture:SetPoint(point, shadow, point)
      return texture
    end
    local tl = corner("TOPLEFT", 0.5078125, 0.6171875)
    local tr = corner("TOPRIGHT", 0.6328125, 0.7421875)
    local bl = corner("BOTTOMLEFT", 0.7578125, 0.8671875)
    local br = corner("BOTTOMRIGHT", 0.8828125, 0.9921875)
    local function side(first, firstPoint, last, lastPoint, left, right, horizontal)
      local texture = shadow:CreateTexture(nil, "BACKGROUND")
      texture:SetTexture(SHADOW_FILE)
      texture:SetVertexColor(0, 0, 0, alpha)
      if horizontal then
        texture:SetHeight(size)
        texture:SetTexCoord(left, 0.9375, right, 0.9375, left, 0.0625, right, 0.0625)
        texture:SetPoint("TOPLEFT", first, firstPoint)
        texture:SetPoint("TOPRIGHT", last, lastPoint)
      else
        texture:SetWidth(size)
        texture:SetTexCoord(left, right, 0.0625, 0.9375)
        texture:SetPoint("TOPLEFT", first, firstPoint)
        texture:SetPoint("BOTTOMLEFT", last, lastPoint)
      end
      return texture
    end
    side(tl, "TOPRIGHT", tr, "TOPLEFT", 0.2578125, 0.3671875, true)
    side(bl, "BOTTOMRIGHT", br, "BOTTOMLEFT", 0.3828125, 0.4921875, true)
    side(tl, "BOTTOMLEFT", bl, "TOPLEFT", 0.0078125, 0.1171875, false)
    side(tr, "BOTTOMRIGHT", br, "TOPRIGHT", 0.1328125, 0.2421875, false)
  end
  if not locked and host.GetFrameLevel and shadow.SetFrameLevel then
    local level = host:GetFrameLevel()
    if type(level) == "number" then
      shadow:SetFrameLevel(math.max(0, level - 1))
    end
  end
end

function ns:RelativeScreenAnchor(x, y, width, height, screenW, screenH)
  screenW = (type(screenW) == "number" and screenW > 0) and screenW or 1920
  screenH = (type(screenH) == "number" and screenH > 0) and screenH or 1080
  local cx = x + (width or 0) * 0.5
  local cy = y + (height or 0) * 0.5
  local horiz = ""
  local ox
  if cx < screenW * 0.33 then
    horiz = "LEFT"
    ox = x
  elseif cx > screenW * 0.67 then
    horiz = "RIGHT"
    ox = (x + (width or 0)) - screenW
  else
    ox = cx - screenW * 0.5
  end
  local vert = ""
  local oy
  if cy < screenH * 0.33 then
    vert = "BOTTOM"
    oy = y
  elseif cy > screenH * 0.67 then
    vert = "TOP"
    oy = (y + (height or 0)) - screenH
  else
    oy = cy - screenH * 0.5
  end
  local point = vert .. horiz
  if point == "" then
    point = "CENTER"
  end
  return point, math.floor(ox + 0.5), math.floor(oy + 0.5)
end

function ns:ToggleEditMode(force)
  if force == nil then
    self.editMode = not self.editMode
  else
    self.editMode = force and true or false
  end
  if self.ApplyEditDragState then
    self:ApplyEditDragState(self.editMode)
  end
  if self.RefreshReminders then
    self:RefreshReminders()
  end
  if self.Options and self.Options.Refresh then
    self.Options.Refresh()
  end
  if self.editMode then
    self:Print("Unlocked: drag boxes to move, mouse-wheel to scale. Run /sremind lock when done.")
  else
    self:Print("Locked reminder boxes.")
  end
  return self.editMode
end

local function handleSlash(msg)
  local raw = (msg or ""):match("^%s*(.-)%s*$")
  local cmd, rest = raw:match("^(%S+)%s*(.*)$")
  cmd = cmd and cmd:lower() or ""

  if cmd == "" or cmd == "options" or cmd == "config" then
    if ns.Options and ns.Options.Toggle then
      ns.Options.Toggle()
    end
    return
  end
  if cmd == "unlock" or cmd == "move" or cmd == "edit" then
    ns:ToggleEditMode(true)
    return
  end
  if cmd == "lock" then
    ns:ToggleEditMode(false)
    return
  end
  if cmd == "toggle" then
    local db = ns:GetSettings()
    db.useReminders = (db.useReminders == false)
    ns:RefreshReminders()
    if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
    ns:Print(db.useReminders and "Reminders enabled." or "Reminders disabled.")
    return
  end
  if cmd == "on" or cmd == "enable" then
    local db = ns:GetSettings()
    db.useReminders = true
    ns:RefreshReminders()
    if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
    ns:Print("Reminders enabled.")
    return
  end
  if cmd == "off" or cmd == "disable" then
    local db = ns:GetSettings()
    db.useReminders = false
    ns:RefreshReminders()
    if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
    ns:Print("Reminders disabled.")
    return
  end
  if cmd == "scale" then
    local val = tonumber(rest)
    if val then
      local wasEdit = ns.editMode
      ns.editMode = true
      local frame = ns:RemindFrame()
      if frame then
        ns:PersistRemindScale(frame, val)
      end
      ns.editMode = wasEdit
      ns:RefreshReminders()
      if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
      ns:Print(string.format("Missing box scale set to %.2f.", ns:RemindScale()))
    else
      ns:Print("Usage: /sremind scale <0.5-2.5>")
    end
    return
  end
  if cmd == "blessings" then
    local sub, num = rest:match("^(%S+)%s*(.*)$")
    local val = tonumber(num) or tonumber(sub)
    if val then
      local wasEdit = ns.editMode
      ns.editMode = true
      local frame = ns:BlessingsFrame()
      if frame then
        ns:PersistBlessingsScale(frame, val)
      end
      ns.editMode = wasEdit
      ns:RefreshReminders()
      if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
      ns:Print(string.format("Blessings box scale set to %.2f.", ns:BlessingsScale()))
    else
      ns:Print("Usage: /sremind blessings <0.5-2.5>")
    end
    return
  end
  if cmd == "reset" then
    ns:ResetDefaults()
    return
  end
  if cmd == "status" then
    local db = ns:GetSettings()
    ns:Print(string.format("enabled=%s, locked=%s, scale=%.2f, blessingsScale=%.2f",
      tostring(db.useReminders ~= false),
      tostring(not ns.editMode),
      ns:RemindScale(),
      ns:BlessingsScale()))
    return
  end
  ns:Print("Commands: /sremind | unlock | lock | toggle | on | off | scale <0.5-2.5> | blessings <0.5-2.5> | reset | status")
end

if CreateFrame then
  local loader = CreateFrame("Frame")
  loader:RegisterEvent("ADDON_LOADED")
  loader:SetScript("OnEvent", function(self, event, loadedName)
    if event == "ADDON_LOADED" and loadedName == ns.ADDON_NAME then
      self:UnregisterEvent("ADDON_LOADED")
      if type(ShadowRemindersDB) ~= "table" then
        ShadowRemindersDB = {}
      end
      ns.db = copyDefaults(ShadowRemindersDB, DEFAULTS)
      if ns.Options and ns.Options.Init then
        ns.Options.Init(ns.db)
      end
      if ns.RefreshReminders then
        ns:RefreshReminders()
      end
    end
  end)

  SLASH_SHADOWREMINDERS1 = "/sremind"
  SLASH_SHADOWREMINDERS2 = "/shadowreminders"
  if SlashCmdList then
    SlashCmdList.SHADOWREMINDERS = handleSlash
  end
end
