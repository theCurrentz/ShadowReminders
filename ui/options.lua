--[[
  Purpose: Register Shadow Reminders options as a "Reminders" section inside
           ShadowUI's /sui AceConfig options panel.
  Deps: ShadowUI:RegisterOptionsGroup(), ShadowUI:OpenOptions(),
        ShadowUI:NotifyOptionsChange(), ns:GetSettings(), ns:ToggleEditMode(),
        ns:ResetDefaults(), ns:RefreshReminders(), ns:RefreshUnitDragOverlays(),
        ns:RemindScale(), ns:BlessingsScale(),
        ns:PersistRemindScale(), ns:PersistBlessingsScale()
  Public: ns.Options.BuildGroup(), ns.Options.Init(), ns.Options.Open(),
          ns.Options.Toggle(), ns.Options.Refresh()
]]

local addonName, ns = ...
ns = ns or {}

local Options = {}
ns.Options = Options

function Options.BuildGroup()
  return {
    type = "group",
    name = "Reminders",
    order = 4,
    args = {
      about = {
        type = "description",
        order = 0,
        name = "Missing-buff, consumable, low-rank spell, group class buff, and Paladin blessings reminder boxes. Use ShadowUI Layout Edit Mode to drag and scale each box.",
      },
      useReminders = {
        type = "toggle",
        name = "Enable reminders",
        order = 1,
        desc = "On: show the Missing box and Paladin blessings box. Off: hide both boxes.",
        get = function()
          return ns:GetSettings().useReminders ~= false
        end,
        set = function(_, value)
          ns:GetSettings().useReminders = value and true or false
          if ns.RefreshReminders then
            ns:RefreshReminders()
          end
          ns:RefreshUnitDragOverlays()
        end,
      },
      remindScale = {
        type = "range",
        name = "Missing box scale",
        order = 2,
        desc = "Scale for the Missing reminders box. 1 is default size.",
        min = 0.5,
        max = 2.5,
        step = 0.05,
        get = function()
          return ns.RemindScale and ns:RemindScale() or 1
        end,
        set = function(_, value)
          local frame = ns.RemindFrame and ns:RemindFrame()
          if frame and ns.PersistRemindScale then
            ns:PersistRemindScale(frame, value, true)
          else
            ns:GetSettings().remindScale = value
          end
          if ns.RefreshReminders then
            ns:RefreshReminders()
          end
        end,
      },
      blessingsScale = {
        type = "range",
        name = "Paladin blessings box scale",
        order = 3,
        desc = "Scale for the Paladin blessings tracker box. 1 is default size.",
        min = 0.5,
        max = 2.5,
        step = 0.05,
        get = function()
          return ns.BlessingsScale and ns:BlessingsScale() or 1
        end,
        set = function(_, value)
          local frame = ns.BlessingsFrame and ns:BlessingsFrame()
          if frame and ns.PersistBlessingsScale then
            ns:PersistBlessingsScale(frame, value, true)
          else
            ns:GetSettings().blessingsScale = value
          end
          if ns.RefreshReminders then
            ns:RefreshReminders()
          end
        end,
      },
      editLayout = {
        type = "execute",
        name = "Edit layout",
        order = 10,
        desc = "Open ShadowUI Layout Edit Mode to drag and scale reminder boxes.",
        func = function()
          if type(LibStub) == "table" or type(LibStub) == "function" then
            local AceConfigDialog = LibStub("AceConfigDialog-3.0", true)
            if AceConfigDialog and AceConfigDialog.Close then
              AceConfigDialog:Close("ShadowUI")
            end
          end
          ns:ToggleEditMode(true)
        end,
      },
      reset = {
        type = "execute",
        name = "Reset reminders",
        order = 20,
        desc = "Reset reminder settings, scales, and box positions to defaults.",
        confirm = true,
        func = function()
          ns:ResetDefaults()
        end,
      },
    },
  }
end

function Options.Init()
  if Options._registered then
    return
  end
  local sui = ns:GetShadowUI()
  if sui and sui.RegisterOptionsGroup then
    sui:RegisterOptionsGroup("reminders", Options.BuildGroup())
    Options._registered = true
  end
end

function Options.Refresh()
  local sui = ns:GetShadowUI()
  if sui and sui.NotifyOptionsChange then
    sui:NotifyOptionsChange()
  end
end

function Options.Open()
  Options.Init()
  local sui = ns:GetShadowUI()
  if sui and sui.OpenOptions then
    sui:OpenOptions("reminders")
  end
end

function Options.Toggle()
  Options.Open()
end
