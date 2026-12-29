local _, ns = ...

-- A small "+12g" / "-35s" profit tag on each recipe row of the profession window's own recipe list (Forever's
-- ProfessionsFrame.CraftingPage.RecipeList). Post-hooks only: ProfessionsRecipeListRecipeMixin:Init (the row
-- initializer of Blizzard_ProfessionsRecipeList.lua, forever branch) runs ours after Blizzard's, and the tag is a
-- font string of ours on the row; only the name's width is set (FitLabel). The figures are the profit list's (UI.lua
-- hands its scan over, RT.Store); with the list closed the rows get a scan of their own. Option rowTags.
local RT = {}
ns.RowTags = RT

local tags = setmetatable({}, { __mode = "k" }) -- row -> our font string
local profits = {} -- [recipeID] = profit (copper) of the last scan
local dirty, pending = true, false
local installed = false

local function Enabled()
  return ProfitSortDB ~= nil and ProfitSortDB.rowTags ~= false
end

-- The recipe ID a row shows (its tree node's recipeInfo), or nil for a category row.
local function RecipeID(row)
  if type(row.GetElementData) ~= "function" then
    return nil
  end
  local ok, node = pcall(row.GetElementData, row)
  if not ok or type(node) ~= "table" then
    return nil
  end
  local data = type(node.GetData) == "function" and node:GetData() or node.data
  local info = type(data) == "table" and data.recipeInfo
  return type(info) == "table" and ns.Number(info.recipeID) or nil
end

-- Blizzard's Init gives the recipe name the row's width less the lock icon, the skill-up icon and 10 px
-- (ProfessionsRecipeListRecipeMixin:Init, forever branch; the craftable count "[3]" hangs on the name's right end).
-- With our tag on the row the name also leaves room for the tag and the count, so a long name never runs under
-- them; without the tag it gets Blizzard's room back.
local narrowed = setmetatable({}, { __mode = "k" })
local function FitLabel(row, tagWidth)
  local label = row.Label
  if not (label and type(label.SetWidth) == "function") or (tagWidth == 0 and not narrowed[row]) then
    return
  end
  local width = row:GetWidth() or 0
  if width <= 0 then
    return
  end
  local used = 10 + tagWidth + (tagWidth > 0 and 6 or 0)
  if row.SkillUps then
    used = used + (row.SkillUps:GetWidth() or 0)
  end
  if row.LockedIcon and row.LockedIcon:IsShown() then
    used = used + (row.LockedIcon:GetWidth() or 0)
  end
  if row.Count and row.Count:IsShown() then
    used = used + (row.Count:GetStringWidth() or 0)
  end
  label:SetWidth(width)
  local full = label.GetUnboundedStringWidth and label:GetUnboundedStringWidth() or label:GetStringWidth() or 0
  label:SetWidth(math.max(1, math.min(width - used, full)))
  narrowed[row] = tagWidth > 0 or nil
end

local function RecipeList()
  local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
  return page and page.RecipeList
end

local Compute

function RT.Update(row)
  local tag = tags[row]
  local recipeID = Enabled() and RecipeID(row)
  if dirty and recipeID and not pending then
    pending = true
    -- not inside Blizzard's layout pass, and after the profit list opened: its scan serves the rows too
    C_Timer.After(ns.Rescan.Delay(0.3), Compute)
  end
  local profit = recipeID and profits[recipeID]
  if not profit then
    if tag then
      tag:Hide()
    end
    FitLabel(row, 0)
    return
  end
  if not tag then
    tag = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    tag:SetJustifyH("RIGHT")
    tags[row] = tag
  end
  tag:ClearAllPoints()
  local locked = row.LockedIcon
  if locked and locked:IsShown() then
    tag:SetPoint("RIGHT", locked, "LEFT", -2, 0)
  else
    tag:SetPoint("RIGHT", row, "RIGHT", -4, 0)
  end
  tag:SetText(ns.ShortMoney(profit))
  if profit >= 0 then
    tag:SetTextColor(0.25, 1, 0.25)
  else
    tag:SetTextColor(1, 0.31, 0.31)
  end
  tag:Show()
  FitLabel(row, tag:GetStringWidth() or 0)
end

-- Every row the list shows now (after a new scan or an option change).
function RT.UpdateVisible()
  local list = RecipeList()
  local box = list and list.ScrollBox
  if box and type(box.ForEachFrame) == "function" then
    pcall(box.ForEachFrame, box, RT.Update)
  end
end

-- The profit list's evaluated scan (UI:Refresh), or the rows' own (Compute).
function RT.Store(entries)
  dirty = false
  wipe(profits)
  for _, entry in ipairs(entries or {}) do
    if type(entry.key) == "number" and entry.profit and not entry.missingReagents then
      profits[entry.key] = entry.profit
    end
  end
  RT.UpdateVisible()
end

-- Prices, bags or the window changed: the next row drawn asks for a new scan.
function RT.Invalidate()
  dirty = true
  if Enabled() and ProfessionsFrame and ProfessionsFrame:IsShown() and not pending then
    pending = true
    C_Timer.After(ns.Rescan.Delay(0.3), function()
      Compute()
    end)
  end
end

function Compute()
  pending = false
  if not dirty then
    return
  end
  local provider = ns.Providers.Professions
  if not (Enabled() and provider.IsAvailable() and ProfessionsFrame and ProfessionsFrame:IsShown()) then
    return
  end
  if ns.UI and ns.UI:IsOpen() and ns.UI:ShowsRecipes() then
    return -- the profit list refreshes too and hands its scan over
  end
  local started = ns.Rescan.Start()
  local ok, entries = pcall(provider.Scan)
  if not ok or type(entries) ~= "table" then
    ns.Rescan.Done(started)
    return
  end
  ns.Rescan.Want(entries, true)
  local crafts = ProfitSortDB.craftReagents and ns.BuildCraftIndex(entries) or nil
  for _, entry in ipairs(entries) do
    ns.Evaluate(entry, ProfitSortDB.ownedFree, crafts)
  end
  RT.Store(entries)
  ns.Rescan.Done(started)
end

-- The option was switched: tags on or off at once.
function RT.Refresh()
  if Enabled() then
    RT.Invalidate()
  end
  RT.UpdateVisible()
end

-- Hooks the row mixin once Blizzard_ProfessionsTemplates has loaded (rows made later copy the hooked Init; rows
-- that already exist get a hook of their own).
function RT.Install()
  if installed or type(ProfessionsRecipeListRecipeMixin) ~= "table"
    or type(ProfessionsRecipeListRecipeMixin.Init) ~= "function" then
    return
  end
  installed = true
  hooksecurefunc(ProfessionsRecipeListRecipeMixin, "Init", RT.Update)
  local list = RecipeList()
  local box = list and list.ScrollBox
  if box and type(box.ForEachFrame) == "function" then
    pcall(box.ForEachFrame, box, function(row)
      if type(row.Init) == "function" then
        hooksecurefunc(row, "Init", RT.Update)
      end
    end)
  end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function()
  RT.Install()
  if installed then
    events:UnregisterAllEvents()
  end
end)
