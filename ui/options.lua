--[[
  Purpose: ShadowUI-inspired dark options window (/sremind) plus Blizzard
           Options -> AddOns launcher panel. Zero external dependencies.
  Deps: ns:GetSettings(), ns:ToggleEditMode(), ns:ResetDefaults(),
        ns:RefreshReminders(), ns:RemindScale(), ns:BlessingsScale(),
        ns:PersistRemindScale(), ns:PersistBlessingsScale()
  Public: ns.Options.Init(db), ns.Options.Toggle(), ns.Options.Refresh()
]]

local addonName, ns = ...
ns = ns or {}

local Options = {}
ns.Options = Options

local FRAME_W = 380
local FRAME_H = 310

local win = nil
local refreshers = {}
local activeDB = nil

local function roundStep(v, step)
  return math.floor(v / step + 0.5) * step
end

local function makeDarkBox(frame, bgR, bgG, bgB, bgA, bdR, bdG, bdB, bdA)
  local bg = frame:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(frame)
  bg:SetColorTexture(bgR, bgG, bgB, bgA)

  local top = frame:CreateTexture(nil, "BORDER")
  top:SetHeight(1)
  top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  top:SetColorTexture(bdR, bdG, bdB, bdA)

  local bot = frame:CreateTexture(nil, "BORDER")
  bot:SetHeight(1)
  bot:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  bot:SetColorTexture(bdR, bdG, bdB, bdA)

  local left = frame:CreateTexture(nil, "BORDER")
  left:SetWidth(1)
  left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
  left:SetColorTexture(bdR, bdG, bdB, bdA)

  local right = frame:CreateTexture(nil, "BORDER")
  right:SetWidth(1)
  right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  right:SetColorTexture(bdR, bdG, bdB, bdA)
end

local function makeButton(parent, label, w, h, onClick)
  local btn = CreateFrame("Button", nil, parent)
  btn:SetSize(w, h)
  makeDarkBox(btn, 0.11, 0.10, 0.13, 0.96, 0.48, 0.38, 0.62, 0.85)
  local hl = btn:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints(btn)
  hl:SetColorTexture(0.77, 0.64, 1.0, 0.18)
  local text = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  text:SetPoint("CENTER", btn, "CENTER", 0, 0)
  text:SetText(label)
  btn.label = text
  btn:SetScript("OnClick", onClick)
  return btn
end

local function makeSection(parent, text, y)
  local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  fs:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, y)
  fs:SetTextColor(0.84, 0.72, 1.0, 1)
  fs:SetText(text)
  local line = parent:CreateTexture(nil, "ARTWORK")
  line:SetHeight(1)
  line:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, y - 16)
  line:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -18, y - 16)
  line:SetColorTexture(0.68, 0.54, 0.92, 0.32)
  return y - 26
end

local function makeCheck(parent, label, x, y, getter, setter)
  local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
  cb:SetSize(22, 22)
  cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
  text:SetText(label)
  cb:SetScript("OnClick", function(self)
    setter(self:GetChecked() == true)
    if ns.RefreshReminders then
      ns:RefreshReminders()
    end
  end)
  refreshers[#refreshers + 1] = function()
    cb:SetChecked(getter() == true)
  end
  return cb
end

local function makeSlider(parent, label, x, y, width, minV, maxV, step, fmt, getter, setter)
  local title = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  title:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
  title:SetText(label)

  local valText = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  valText:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + width, y)
  valText:SetTextColor(0.84, 0.72, 1.0, 1)

  local sl = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
  sl:SetSize(width, 16)
  sl:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y - 16)
  sl:SetMinMaxValues(minV, maxV)
  sl:SetValueStep(step)
  if sl.SetObeyStepOnDrag then
    sl:SetObeyStepOnDrag(true)
  end
  if sl.Low then sl.Low:SetText("") end
  if sl.High then sl.High:SetText("") end
  if sl.Text then sl.Text:SetText("") end

  local updating = false
  sl:SetScript("OnValueChanged", function(_, raw)
    if updating then return end
    local v = roundStep(raw, step)
    valText:SetText(string.format(fmt, v))
    setter(v)
    if ns.RefreshReminders then
      ns:RefreshReminders()
    end
  end)

  refreshers[#refreshers + 1] = function()
    updating = true
    local v = getter()
    sl:SetValue(v)
    valText:SetText(string.format(fmt, v))
    updating = false
  end
  return sl
end

local function buildWindow(db)
  activeDB = db
  local f = CreateFrame("Frame", "ShadowRemindersOptionsFrame", UIParent)
  f:SetSize(FRAME_W, FRAME_H)
  f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
  f:SetFrameStrata("DIALOG")
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  f:Hide()

  if UISpecialFrames then
    table.insert(UISpecialFrames, "ShadowRemindersOptionsFrame")
  end

  makeDarkBox(f, 0.05, 0.05, 0.07, 0.94, 0.48, 0.38, 0.62, 0.92)

  local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", f, "TOPLEFT", 18, -14)
  title:SetTextColor(0.84, 0.72, 1.0, 1)
  title:SetText("Shadow Reminders")

  local closeBtn = makeButton(f, "X", 24, 22, function() f:Hide() end)
  closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -12)

  local y = -48
  local btnLock = makeButton(f, "Unlock / Move", 124, 24, function()
    ns:ToggleEditMode()
  end)
  btnLock:SetPoint("TOPLEFT", f, "TOPLEFT", 18, y)
  refreshers[#refreshers + 1] = function()
    btnLock.label:SetText(ns.editMode and "Lock Boxes" or "Unlock / Move")
  end

  local btnReset = makeButton(f, "Reset Defaults", 112, 24, function()
    ns:ResetDefaults()
  end)
  btnReset:SetPoint("LEFT", btnLock, "RIGHT", 8, 0)

  y = makeSection(f, "General", y - 38)
  makeCheck(f, "Enable Reminders & Blessings Boxes", 18, y,
    function() return activeDB.useReminders ~= false end,
    function(v) activeDB.useReminders = v end)

  y = makeSection(f, "Scale", y - 34)
  makeSlider(f, "Missing Box Scale", 18, y, FRAME_W - 36, 0.50, 2.50, 0.05, "%.2fx",
    function() return ns:RemindScale() end,
    function(v)
      local wasEdit = ns.editMode
      ns.editMode = true
      local frame = ns:RemindFrame()
      if frame then
        ns:PersistRemindScale(frame, v)
      else
        activeDB.remindScale = v
      end
      ns.editMode = wasEdit
    end)

  y = y - 46
  makeSlider(f, "Paladin Blessings Box Scale", 18, y, FRAME_W - 36, 0.50, 2.50, 0.05, "%.2fx",
    function() return ns:BlessingsScale() end,
    function(v)
      local wasEdit = ns.editMode
      ns.editMode = true
      local frame = ns:BlessingsFrame()
      if frame then
        ns:PersistBlessingsScale(frame, v)
      else
        activeDB.blessingsScale = v
      end
      ns.editMode = wasEdit
    end)

  local foot = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  foot:SetPoint("BOTTOM", f, "BOTTOM", 0, 14)
  foot:SetText("/sremind  |  /sremind unlock  |  /sremind lock  |  /sremind reset")

  return f
end

local function registerBlizzardCategory()
  if not Settings or type(Settings.RegisterCanvasLayoutCategory) ~= "function" then
    return
  end
  local panel = CreateFrame("Frame", "ShadowRemindersBlizzPanel", UIParent)
  panel.name = ns.DISPLAY_NAME
  panel:Hide()

  local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
  title:SetText(ns.DISPLAY_NAME)

  local desc = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
  desc:SetText("Missing-buff, consumable, low-rank spell, group buff, and Paladin blessings reminders.")

  local openBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  openBtn:SetSize(200, 28)
  openBtn:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -16)
  openBtn:SetText("Open Shadow Reminders")
  openBtn:SetScript("OnClick", function()
    Options.Toggle()
  end)

  local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, panel, panel.name)
  if ok and category then
    pcall(Settings.RegisterAddOnCategory, category)
  end
end

function Options.Init(db)
  activeDB = db
  if not win then
    win = buildWindow(db)
    registerBlizzardCategory()
  end
  Options.Refresh()
end

function Options.Refresh()
  if not win or not activeDB then
    return
  end
  for i = 1, #refreshers do
    refreshers[i]()
  end
end

function Options.Toggle()
  if not win then
    win = buildWindow(ns:GetSettings())
  end
  activeDB = ns:GetSettings()
  if win:IsShown() then
    win:Hide()
  else
    Options.Refresh()
    win:Show()
  end
end
