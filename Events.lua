local addonName, ns = ...
local L = ns.L

local eventFrame = CreateFrame("Frame")
local active
local hookedFrames = {}

-- The crafting cooldowns the open window shows (Cooldowns.lua), from your own windows only.
function ns.RecordCooldowns(provider)
  provider = provider or active
  if not (provider and provider.Cooldowns and provider.IsOwn and provider.IsOwn()) then
    return 0
  end
  local started = ns.Rescan.Start()
  local ok, list = pcall(provider.Cooldowns)
  ns.Rescan.Done(started)
  if not ok then
    return 0
  end
  return ns.RememberCooldowns(list, provider.GetTitle())
end

-- One refresh for everything that changed, as soon as the last one's cost allows (ns.Rescan, Core.lua).
local refreshPending, readCooldowns = false, false
local function Refresh(itemsOnly)
  ns.RowTags.Invalidate() -- the profession window's row tags (RowTags.lua)
  -- the panel also lists materials without a profession window (/psort); the route window stands alone
  if not (active or ns.UI:IsOpen() or ns.RouteWindow.IsShown()) then
    return
  end
  readCooldowns = readCooldowns or not itemsOnly -- an item that loaded changes no cooldown
  if refreshPending then
    return
  end
  refreshPending = true
  C_Timer.After(ns.Rescan.Delay(0.2), function()
    local cooldowns = readCooldowns
    refreshPending, readCooldowns = false, false
    if active and cooldowns then
      ns.RecordCooldowns(active)
    end
    ns.UI:Refresh()
    ns.RouteWindow.Refresh()
  end)
end

function ns.RequestRefresh()
  Refresh(false)
end

-- GET_ITEM_INFO_RECEIVED fires for every item any addon or the game loads, and for one that failed to load.
function ns.ItemReceived(itemID, success)
  if ns.Rescan.ItemLoaded(itemID, success) then
    Refresh(true)
  end
end

local function Activate(provider)
  if not provider or not provider.IsAvailable() then
    return
  end
  local parent = provider.GetFrame()
  if not parent then
    return
  end
  if not hookedFrames[parent] then
    hookedFrames[parent] = true
    parent:HookScript("OnHide", function()
      ns.Deactivate(provider)
    end)
  end
  active = provider
  ns.UI:Attach(provider)
  ns.RecordCooldowns(provider)
end

function ns.Deactivate(provider)
  if active ~= provider then
    return
  end
  active = nil
  ns.UI:Detach()
  ns.Rescan.Forget()

  -- Another profession window (e.g. Enchanting next to Tailoring) may still be open.
  for _, other in pairs(ns.Providers) do
    if other ~= provider and other.IsAvailable() then
      local frame = other.GetFrame()
      if frame and frame:IsShown() then
        Activate(other)
        return
      end
    end
  end
end

local function DetectTradeSkillProvider()
  local providers = ns.Providers
  if ProfessionsFrame and ProfessionsFrame:IsShown() and providers.Professions.IsAvailable() then
    return providers.Professions
  end
  if TradeSkillFrame and TradeSkillFrame:IsShown() and providers.TradeSkill.IsAvailable() then
    return providers.TradeSkill
  end
  return nil
end

-- The Blizzard window is created/shown by its own TRADE_SKILL_SHOW handler,
-- which may run after ours, so look for it a little later.
local function ActivateTradeSkill(retries)
  local provider = DetectTradeSkillProvider()
  if provider then
    Activate(provider)
  elseif retries > 0 then
    C_Timer.After(0.2, function()
      ActivateTradeSkill(retries - 1)
    end)
  end
end

local function ActivateCraft(retries)
  if CraftFrame and CraftFrame:IsShown() then
    Activate(ns.Providers.Craft)
  elseif retries > 0 then
    C_Timer.After(0.2, function()
      ActivateCraft(retries - 1)
    end)
  end
end

local handlers = {
  ADDON_LOADED = function(loadedName)
    if loadedName ~= addonName then
      return
    end
    ProfitSortDB = ProfitSortDB or {}
    for key, value in pairs(ns.defaults) do
      if ProfitSortDB[key] == nil then
        ProfitSortDB[key] = value
      end
    end
    ProfitSortDB.panelScale = ProfitSortDB.panelScale or {} -- the panel's Alt + drag scale (Tylesser.lua T.Scalable)
    ProfitSortCharDB = ProfitSortCharDB or {}
    for key, value in pairs(ns.charDefaults) do
      if ProfitSortCharDB[key] == nil then
        ProfitSortCharDB[key] = value
      end
    end
    ns.HookItemTooltips()
  end,
  PLAYER_LOGIN = function()
    ns.CallAuctionator("RegisterForDBUpdate", ns.RequestRefresh)
    -- crafting cooldowns of this character that are ready (after the login chat has settled)
    C_Timer.After(8, ns.ScheduleCooldownNote)
  end,
  TRADE_SKILL_SHOW = function()
    C_Timer.After(0, function()
      ActivateTradeSkill(3)
    end)
  end,
  TRADE_SKILL_CLOSE = function()
    ns.Deactivate(ns.Providers.TradeSkill)
    ns.Deactivate(ns.Providers.Professions)
  end,
  CRAFT_SHOW = function()
    C_Timer.After(0, function()
      ActivateCraft(3)
    end)
  end,
  CRAFT_CLOSE = function()
    ns.Deactivate(ns.Providers.Craft)
  end,
  GET_ITEM_INFO_RECEIVED = function(itemID, success)
    ns.ItemReceived(itemID, success)
  end,
}

local refreshEvents = {
  "TRADE_SKILL_UPDATE",
  "TRADE_SKILL_FILTER_UPDATE",
  "TRADE_SKILL_LIST_UPDATE",
  "TRADE_SKILL_DATA_SOURCE_CHANGED",
  "CRAFT_UPDATE",
  "BAG_UPDATE_DELAYED",
  "SKILL_LINES_CHANGED", -- a skill point (the route window)
}

-- Some events only exist on some clients; registering an unknown one errors.
local function SafeRegister(event)
  pcall(eventFrame.RegisterEvent, eventFrame, event)
end

for event in pairs(handlers) do
  SafeRegister(event)
end
for _, event in ipairs(refreshEvents) do
  SafeRegister(event)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
  local handler = handlers[event]
  if handler then
    handler(...)
  else
    ns.RequestRefresh()
  end
end)

local MATERIAL_COMMANDS = {
  herb = "herb", herbs = "herb",
  ore = "ore", ores = "ore", metal = "ore",
  cloth = "cloth", cloths = "cloth",
  leather = "leather", leathers = "leather",
  darkmoon = "darkmoon", decks = "darkmoon", deck = "darkmoon", -- the Darkmoon decks (Darkmoon.lua)
}

SLASH_PROFITSORT1 = "/profitsort"
SLASH_PROFITSORT2 = "/psort"
SlashCmdList.PROFITSORT = function(msg)
  msg = strtrim(msg or ""):lower()
  if msg == "reset" then
    ns.UI:ResetPosition()
    print("|cffffd700Tylesser - Auctionator Profit Sort|r: " .. L["panel docked to the profession window again."])
    return
  end
  if msg == "options" or msg == "config" then
    ns.OpenOptions()
    return
  end
  if msg == "feedback" then
    ns.T.ShowFeedback()
    return
  end
  if msg == "route" or msg == "level" or msg == "leveling" then
    ns.RouteWindow.Toggle() -- the leveling route (RouteWindow.lua)
    return
  end
  if msg == "cooldowns" or msg == "cd" then
    ns.PrintCooldowns()
    return
  end
  if msg == "flips" then
    ns.SetVendorFlips(not ProfitSortDB.vendorFlips)
    print("|cffffd700Tylesser - Auctionator Profit Sort|r: "
      .. L["vendor flip marks %s."]:format(ProfitSortDB.vendorFlips and L["on"] or L["off"]))
    return
  end
  -- /psort herb, /psort ore, /psort cloth, /psort leather, /psort darkmoon: that tab
  local kind = MATERIAL_COMMANDS[msg]
  if kind then
    ns.UI:ShowMaterials(kind)
    return
  end
  if active then
    ProfitSortDB.shown = not ProfitSortDB.shown
    ns.UI:UpdateVisibility()
  else
    ns.UI:ShowMaterials() -- no profession window: the material tabs on their own
  end
end
