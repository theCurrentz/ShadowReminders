--[[
  Purpose: Bootstrap Shadow Reminders as an optional ShadowUI extension.
           Wires SavedVariables, ShadowUI font/Lorti shadow/Edit Mode hosts,
           skin callbacks, /sui options group, and /sremind slash shortcuts.
  Deps: ShadowUI (required via TOC Dependencies), SavedVariables ShadowRemindersDB
  Public: ns:GetShadowUI(), ns:IsEditMode(), ns:GetSettings(),
          ns:ApplyChatFont(), ns:ApplyShadow(), ns:RelativeScreenAnchor(),
          ns:SnapVisualToGrid(), ns:RefreshUnitDragOverlays(),
          ns:RegisterWithShadowUI(), ns:ToggleEditMode(), ns:ResetDefaults(),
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

local function copyDefaults(dst, src)
  for k, v in pairs(src) do
    if dst[k] == nil then
      dst[k] = v
    end
  end
  return dst
end

function ns:GetShadowUI()
  if self._shadowUI then
    return self._shadowUI
  end
  if type(LibStub) == "table" or type(LibStub) == "function" then
    local aceAddon = LibStub("AceAddon-3.0", true)
    if aceAddon and aceAddon.GetAddon then
      local sui = aceAddon:GetAddon("ShadowUI", true)
      if sui then
        self._shadowUI = sui
        return sui
      end
    end
  end
  return nil
end

function ns:IsEditMode()
  local sui = self:GetShadowUI()
  if sui and sui.editMode == true then
    return true
  end
  return self.editMode == true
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
  self:RefreshUnitDragOverlays()
  if self.Options and self.Options.Refresh then
    self.Options.Refresh()
  end
  self:Print("Settings and positions reset to defaults.")
end

function ns:ApplyChatFont(fontString, size)
  local sui = self:GetShadowUI()
  if sui and sui.ApplyChatFont then
    sui:ApplyChatFont(fontString, size)
    return
  end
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
  local sui = self:GetShadowUI()
  if sui and sui.ApplyLortiShadow then
    return sui:ApplyLortiShadow(host, pad, size, anchor, alpha)
  end
end

function ns:RelativeScreenAnchor(x, y, width, height, screenW, screenH)
  local sui = self:GetShadowUI()
  if sui and sui.RelativeScreenAnchor then
    return sui:RelativeScreenAnchor(x, y, width, height, screenW, screenH)
  end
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

function ns:SnapVisualToGrid(x, y, width, height)
  local sui = self:GetShadowUI()
  if sui and sui.SnapVisualToGrid then
    return sui:SnapVisualToGrid(x, y, width, height)
  end
  return x, y
end

function ns:RefreshUnitDragOverlays()
  local sui = self:GetShadowUI()
  if sui and sui.RefreshUnitDragOverlays then
    sui:RefreshUnitDragOverlays()
  end
end

function ns:RegisterWithShadowUI()
  if self._registeredWithShadowUI then
    return
  end
  local sui = self:GetShadowUI()
  if not sui then
    return
  end
  self._registeredWithShadowUI = true

  if sui.RegisterEditHost then
    sui:RegisterEditHost({
      id = "remind",
      overlay = "ShadowUIRemindDrag",
      label = "Missing",
      scalable = true,
      hideWhenHidden = true,
      resolve = function()
        if ns.RemindersEnabled and not ns:RemindersEnabled() then
          return nil
        end
        if ns.RemindFrame then
          return ns:RemindFrame()
        end
      end,
      persist = function(frame)
        if ns.PersistRemindAnchor then
          ns:PersistRemindAnchor(frame)
        end
      end,
      persistScale = function(frame, scale)
        if ns.PersistRemindScale then
          ns:PersistRemindScale(frame, scale)
        end
      end,
    })
    sui:RegisterEditHost({
      id = "blessings",
      overlay = "ShadowUIBlessingsDrag",
      label = "Blessings",
      scalable = true,
      hideWhenHidden = true,
      resolve = function()
        if ns.RemindersEnabled and not ns:RemindersEnabled() then
          return nil
        end
        if UnitClass then
          local _, classTag = UnitClass("player")
          if classTag ~= "PALADIN" then
            return nil
          end
        end
        if ns.BlessingsFrame then
          return ns:BlessingsFrame()
        end
      end,
      persist = function(frame)
        if ns.PersistBlessingsAnchor then
          ns:PersistBlessingsAnchor(frame)
        end
      end,
      persistScale = function(frame, scale)
        if ns.PersistBlessingsScale then
          ns:PersistBlessingsScale(frame, scale)
        end
      end,
    })
  end

  if sui.RegisterSkinCallback then
    sui:RegisterSkinCallback("reminders", function()
      if ns.RefreshReminders then
        ns:RefreshReminders()
      end
    end)
  end
end

function ns:ToggleEditMode(force)
  local sui = self:GetShadowUI()
  if sui and sui.SetEditSession and sui.ApplyEditSession then
    local want
    if force == nil then
      want = not (sui.editMode == true)
    else
      want = force and true or false
    end
    sui:SetEditSession(want and "layout" or nil)
    sui:ApplyEditSession(true)
    return sui.editMode == true
  end
  if sui and sui.ToggleEditMode then
    sui:ToggleEditMode()
    return sui.editMode == true
  end
  if force == nil then
    self.editMode = not self.editMode
  else
    self.editMode = force and true or false
  end
  if self.RefreshReminders then
    self:RefreshReminders()
  end
  return self.editMode
end

local function handleSlash(msg)
  local raw = (msg or ""):match("^%s*(.-)%s*$")
  local cmd, rest = raw:match("^(%S+)%s*(.*)$")
  cmd = cmd and cmd:lower() or ""

  if cmd == "" or cmd == "options" or cmd == "config" then
    if ns.Options and ns.Options.Open then
      ns.Options.Open()
    elseif ns.Options and ns.Options.Toggle then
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
    ns:RefreshUnitDragOverlays()
    if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
    ns:Print(db.useReminders and "Reminders enabled." or "Reminders disabled.")
    return
  end
  if cmd == "on" or cmd == "enable" then
    local db = ns:GetSettings()
    db.useReminders = true
    ns:RefreshReminders()
    ns:RefreshUnitDragOverlays()
    if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
    ns:Print("Reminders enabled.")
    return
  end
  if cmd == "off" or cmd == "disable" then
    local db = ns:GetSettings()
    db.useReminders = false
    ns:RefreshReminders()
    ns:RefreshUnitDragOverlays()
    if ns.Options and ns.Options.Refresh then ns.Options.Refresh() end
    ns:Print("Reminders disabled.")
    return
  end
  if cmd == "scale" then
    local val = tonumber(rest)
    if val then
      local frame = ns:RemindFrame()
      if frame then
        ns:PersistRemindScale(frame, val, true)
      else
        ns:GetSettings().remindScale = val
      end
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
      local frame = ns:BlessingsFrame()
      if frame then
        ns:PersistBlessingsScale(frame, val, true)
      else
        ns:GetSettings().blessingsScale = val
      end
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
    ns:Print(string.format("enabled=%s, editMode=%s, scale=%.2f, blessingsScale=%.2f",
      tostring(db.useReminders ~= false),
      tostring(ns:IsEditMode()),
      ns:RemindScale(),
      ns:BlessingsScale()))
    return
  end
  ns:Print("Commands: /sremind | edit | lock | toggle | on | off | scale <0.5-2.5> | blessings <0.5-2.5> | reset | status")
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
      ns:RegisterWithShadowUI()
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
