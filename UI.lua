local _, ns = ...
local L = ns.L

local UI = {}
ns.UI = UI

local ROW_HEIGHT = 18
local NUM_ROWS = 20
local LEFT = 12
local TAB_Y = -39 -- the tab row under the title bar: Recipes, then the material kinds (Materials.lua)
local TAB_HEIGHT = 18
local HEADER_Y = -63
local ROWS_Y = HEADER_Y - 20
local COL_GAP = 4
local ICON_SPACE = 20

local COLUMNS = {
  {key = "name", label = L["Recipe"], width = 168, justify = "LEFT"},
  {key = "cost", label = L["Cost"], width = 60, justify = "RIGHT"},
  {key = "value", label = L["AH Value"], width = 62, justify = "RIGHT"},
  {key = "profit", label = L["Profit"], width = 60, justify = "RIGHT"},
  {key = "margin", label = L["Margin"], width = 52, justify = "RIGHT"},
  {key = "skillCost", label = L["Per Skill"], width = 60, justify = "RIGHT"},
}

-- The material tabs (herbs, metal & stone, cloth, leather): the same width as the recipe columns.
local MATERIAL_COLUMNS = {
  {key = "name", label = L["Item"], width = 220, justify = "LEFT"},
  {key = "value", label = L["AH Value"], width = 66, justify = "RIGHT"},
  {key = "vendor", label = L["Vendor"], width = 62, justify = "RIGHT"},
  {key = "owned", label = L["Owned"], width = 50, justify = "RIGHT"},
  {key = "worth", label = L["Worth"], width = 68, justify = "RIGHT"},
}

-- The Darkmoon tab (Darkmoon.lua): per deck its AH value, its eight cards bought one by one, the gain, how many
-- cards you have and what the missing ones cost.
local DARKMOON_COLUMNS = {
  {key = "name", label = L["Deck"], width = 156, justify = "LEFT"},
  {key = "value", label = L["AH Value"], width = 66, justify = "RIGHT"},
  {key = "cards", label = L["Cards"], width = 66, justify = "RIGHT"},
  {key = "gain", label = L["Gain"], width = 62, justify = "RIGHT"},
  {key = "have", label = L["Have"], width = 44, justify = "RIGHT"},
  {key = "missing", label = L["To finish"], width = 68, justify = "RIGHT"},
}

-- Every column key once (headers and row cells are made for all of them and laid out per tab).
local ALL_COLUMNS = {}
do
  local seen = {}
  for _, list in ipairs({COLUMNS, MATERIAL_COLUMNS, DARKMOON_COLUMNS}) do
    for _, column in ipairs(list) do
      if not seen[column.key] then
        seen[column.key] = true
        table.insert(ALL_COLUMNS, column)
      end
    end
  end
end

local CONTENT_WIDTH = -COL_GAP
for _, column in ipairs(COLUMNS) do
  CONTENT_WIDTH = CONTENT_WIDTH + column.width + COL_GAP
end
local PANEL_WIDTH = LEFT + CONTENT_WIDTH + 34
local FILTER_ROW = 24 -- the footer has two rows: filters on top, Min profit / status / Shopping list under them
local PANEL_HEIGHT = -ROWS_Y + NUM_ROWS * ROW_HEIGHT + 40 + FILTER_ROW

local panel, scrollFrame, toggle, status, shoppingButton, ownedCheck
local ownedApplied = 0 -- recipes in the list whose cost Owned free lowered
local minCheck, minBox
local vendorCheck -- the Vendor box: follows the option (Options.lua) on every refresh
local minHidden, minTotal = 0, 0 -- recipes Min profit hides, of all recipes the other filters keep
-- recipes left out of the list, per reason (the status line says how many, its tooltip why; 2026-12-09, a player
-- on CurseForge: "the fire protection potion doesn't show up, but I can still craft it")
local hiddenBy = nil
local rows, headers = {}, {}
local entries = {}
local provider, dockParent
local selectedKey
local standalone = false -- the panel open without a profession window (material tabs only)
local tabs = {}
local recipeControls, materialControls = {}, {}
local shownColumns -- the column list laid out last

-- The material kind of the open tab, or nil on the Recipes tab. Without a profession window only the
-- material tabs work, so the Recipes tab shows the first kind.
local function CurrentKind()
  local kind = ns.Materials.byKey[ProfitSortDB.tab or ""]
  if kind or provider then
    return kind
  end
  return ns.Materials.KINDS[1]
end

local function ApplyPosition()
  panel:ClearAllPoints()
  local pos = ProfitSortDB.position
  if not dockParent then
    pos = ProfitSortDB.materialsPosition -- the standalone panel keeps a place of its own
  end
  if pos then
    panel:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
  elseif dockParent then
    panel:SetPoint("TOPLEFT", dockParent, "TOPRIGHT", provider.dockX, provider.dockY)
  else
    panel:SetPoint("CENTER")
  end

  if dockParent then
    toggle:ClearAllPoints()
    toggle:SetPoint("TOPLEFT", dockParent, "TOPRIGHT", provider.dockX, provider.dockY - 4)
  end
end

local function SetSort(key)
  -- the material tabs keep a sort of their own
  local sortField, ascendingField = "sortKey", "ascending"
  if CurrentKind() then
    sortField, ascendingField = "materialSort", "materialAscending"
  end
  if ProfitSortDB[sortField] == key then
    ProfitSortDB[ascendingField] = not ProfitSortDB[ascendingField]
  else
    ProfitSortDB[sortField] = key
    -- names and cost per skill point read best cheapest/A first
    ProfitSortDB[ascendingField] = key == "name" or key == "skillCost"
  end
  UI:Refresh()
end

local function InsertLink(link)
  local insertLink = ChatEdit_InsertLink or (ChatFrameUtil and ChatFrameUtil.InsertLink)
  return link and insertLink and insertLink(link)
end

local function RowOnClick(self, button)
  local entry = self.entry
  if not entry then
    return
  end
  if entry.material then
    if button == "LeftButton" and IsModifiedClick("CHATLINK") then
      InsertLink(entry.link)
    end
    return
  end
  if button == "RightButton" then
    ns.ChangeQueue(entry, IsShiftKeyDown() and -1 or 1)
    UI:UpdateRows()
    UI:UpdateShoppingButton()
    return
  end
  if IsModifiedClick("CHATLINK") and entry.link and InsertLink(entry.link) then
    return
  end
  selectedKey = entry.key
  if provider then
    provider.Select(entry)
  end
  UI:UpdateRows()
end

-- Whether make or buy chose to craft at least one reagent.
local function UsesCrafted(entry)
  for _, reagent in ipairs(entry.reagents) do
    if reagent.source == "craft" and (reagent.toBuy or reagent.count) > 0 then
      return true
    end
  end
  return false
end

local function AddAgeLine(age)
  if not age then
    return
  end
  local ageText = age == 0 and L["today"] or L["%s day(s) ago"]:format(age)
  if age > 10 then
    GameTooltip:AddLine(L["Price last seen %s"]:format(ageText), 1, 0.5, 0.25)
  else
    GameTooltip:AddLine(L["Price last seen %s"]:format(ageText), 0.6, 0.6, 0.6)
  end
end

-- A row of a material tab: the item, then what it sells for and what yours are worth.
local function MaterialOnEnter(self, entry)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  if entry.link then
    GameTooltip:SetHyperlink(entry.link)
  elseif GameTooltip.SetItemByID then
    GameTooltip:SetItemByID(entry.itemID)
  else
    GameTooltip:SetText(entry.name, 1, 1, 1)
  end
  GameTooltip:AddLine(" ")
  if entry.value then
    GameTooltip:AddDoubleLine(L["AH value%s (after 5%% cut)"]:format(""), ns.FormatMoney(entry.value), 1, 1, 1, 1, 1, 1)
    AddAgeLine(entry.age)
  else
    GameTooltip:AddLine(L["No Auctionator price for this item"], 1, 0.5, 0.25)
  end
  if entry.vendor then
    GameTooltip:AddDoubleLine(L["Sells to a vendor for"], ns.FormatMoney(entry.vendor), 1, 1, 1, 1, 1, 1)
    if not entry.value or entry.vendor >= entry.value then
      GameTooltip:AddLine(L["A vendor pays more than the auction house"], 1, 0.82, 0, true)
    end
  end
  if entry.owned > 0 then
    GameTooltip:AddDoubleLine(L["Owned"], entry.owned, 1, 1, 1, 1, 1, 1)
    if entry.alts then
      GameTooltip:AddLine("   |cff909090" .. L["on your other characters: %s"]:format(ns.AltText(entry.alts)) .. "|r",
        1, 1, 1, true)
    end
    if entry.worth then
      GameTooltip:AddDoubleLine(L["Worth"], ns.FormatMoney(entry.worth), 1, 1, 1, 1, 1, 1)
    end
  end
  GameTooltip:AddLine(L["Shift-click to link"], 0.5, 0.5, 0.5)
  GameTooltip:Show()
end

-- A deck of the Darkmoon tab: its value against its cards, each card with its price and how many you have, and
-- the trinket the Darkmoon Faire gives for it.
local function DarkmoonOnEnter(self, entry)
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  if entry.link then
    GameTooltip:SetHyperlink(entry.link)
  elseif GameTooltip.SetItemByID then
    GameTooltip:SetItemByID(entry.itemID)
  else
    GameTooltip:SetText(entry.name, 1, 1, 1)
  end
  GameTooltip:AddLine(" ")
  if entry.value then
    GameTooltip:AddDoubleLine(L["AH value%s (after 5%% cut)"]:format(""), ns.FormatMoney(entry.value), 1, 1, 1, 1, 1, 1)
    AddAgeLine(entry.age)
  else
    GameTooltip:AddLine(L["No Auctionator price for this item"], 1, 0.5, 0.25)
  end
  GameTooltip:AddDoubleLine(L["The eight cards bought one by one"], ns.FormatMoney(entry.cards), 1, 1, 1, 1, 1, 1)
  if entry.gain then
    GameTooltip:AddDoubleLine(L["Gain"], ns.FormatMoney(entry.gain), 1, 1, 1, 1, 1, 1)
    if entry.gain < 0 then
      GameTooltip:AddLine(L["The cards cost more than the deck sells for."], 1, 0.82, 0, true)
    end
  end
  if entry.decks > 0 then
    GameTooltip:AddDoubleLine(L["Decks owned"], entry.decks, 1, 1, 1, 1, 1, 1)
    if entry.deckAlts then
      GameTooltip:AddLine("   |cff909090" .. L["on your other characters: %s"]:format(ns.AltText(entry.deckAlts)) .. "|r",
        1, 1, 1, true)
    end
  end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine(L["Cards"], 1, 0.82, 0)
  for _, card in ipairs(entry.cardList) do
    local left = card.name
    local color = card.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[card.quality]
    if color and color.hex then
      left = color.hex .. left .. "|r"
    end
    if card.owned > 0 then
      left = left .. " |cff40ff40" .. L["(have %d)"]:format(card.owned) .. "|r"
    end
    local right = card.auction and ns.FormatMoney(card.auction) or ("|cffff5050" .. L["no price"] .. "|r")
    GameTooltip:AddDoubleLine(left, right, 1, 1, 1, 1, 1, 1)
    if card.alts then
      GameTooltip:AddLine("   |cff909090" .. L["on your other characters: %s"]:format(ns.AltText(card.alts)) .. "|r",
        1, 1, 1, true)
    end
  end
  if entry.missingCount > 0 then
    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine(L["To finish: %d card(s)"]:format(entry.missingCount), ns.FormatMoney(entry.missing),
      1, 1, 1, 1, 1, 1)
    if entry.missingPartial then
      GameTooltip:AddLine(L["Some cards have no price, so the cost is too low"], 1, 0.5, 0, true)
    end
  else
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["You have all eight cards: use the Ace to make the deck."], 0.25, 1, 0.25, true)
  end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine(L["The Darkmoon Faire gives for the deck:"], 1, 0.82, 0)
  local trinket = entry.trinket
  local trinketName = trinket.name
  local trinketColor = trinket.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[trinket.quality]
  if trinketColor and trinketColor.hex then
    trinketName = trinketColor.hex .. trinketName .. "|r"
  end
  GameTooltip:AddDoubleLine(trinketName, trinket.value and ns.FormatMoney(trinket.value) or "", 1, 1, 1, 1, 1, 1)
  GameTooltip:AddLine(L["Shift-click to link"], 0.5, 0.5, 0.5)
  GameTooltip:Show()
end

-- What the craft gives when you disenchant it, and by how much that beats selling it (entry.de*: ns.Evaluate).
local function AddDisenchantLines(entry)
  if not entry.deValue then
    return
  end
  GameTooltip:AddDoubleLine(L["Disenchanted (after 5%% cut)"]:format(), ns.FormatMoney(entry.deValue), 1, 1, 1, 1, 1, 1)
  if entry.deGain then
    GameTooltip:AddDoubleLine(L["Profit when disenchanted"], ns.FormatMoney(entry.deProfit), 1, 1, 1, 1, 1, 1)
    GameTooltip:AddLine(L["Earns %s more disenchanted than sold (needs an enchanter)."]:format(ns.FormatMoney(entry.deGain)), 0.75, 0.6, 0.95, true)
  end
end

local function RowOnEnter(self)
  local entry = self.entry
  if not entry then
    return
  end
  if entry.darkmoon then
    DarkmoonOnEnter(self, entry)
    return
  end
  if entry.material then
    MaterialOnEnter(self, entry)
    return
  end

  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  if entry.link then
    GameTooltip:SetHyperlink(entry.link)
  elseif entry.itemID and GameTooltip.SetItemByID then
    GameTooltip:SetItemByID(entry.itemID)
  else
    GameTooltip:SetText(entry.name, 1, 1, 1)
  end

  local raid = ns.RaidKind(entry.itemID)
  if raid then
    GameTooltip:AddLine(raid == 2 and L["Raid supplies: fire resistance"] or L["Raid supplies"], 1, 0.5, 0.25)
  end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine(L["Reagents"], 1, 0.82, 0)
  for _, reagent in ipairs(entry.reagents) do
    local itemID = reagent.chosenItemID or reagent.itemID
    local name = reagent.name or ns.ItemName(itemID) or ("item:" .. tostring(itemID))
    local toBuy = reagent.toBuy or reagent.count
    local right
    if toBuy == 0 then
      right = "|cff40ff40" .. L["owned"] .. "|r"
    elseif reagent.source == "craft" then
      right = "|cff909090" .. L["crafted:"] .. "|r " .. ns.FormatMoney(reagent.unitPrice * toBuy)
    elseif reagent.unitPrice then
      right = ns.FormatMoney(reagent.unitPrice * toBuy)
      if reagent.source == "vendor" then
        right = "|cff909090" .. L["(vendor)"] .. "|r " .. right
      end
    else
      right = "|cffff5050" .. L["no price"] .. "|r"
    end
    local left = ("%dx %s"):format(reagent.count, name)
    if reagent.owned and reagent.owned > 0 then
      left = left .. " |cff40ff40" .. L["(have %d)"]:format(reagent.owned) .. "|r"
    end
    GameTooltip:AddDoubleLine(left, right, 1, 1, 1, 1, 1, 1)
    if reagent.ownedAlts then
      GameTooltip:AddLine("   |cff909090" .. L["on your other characters: %s"]:format(ns.AltText(reagent.ownedAlts)) .. "|r",
        1, 1, 1, true)
    end
    -- Crafted reagents: which recipe makes it, and what buying would cost.
    if reagent.source == "craft" and toBuy > 0 then
      local buy = reagent.buyPrice and ns.FormatMoney(reagent.buyPrice * toBuy) or ("|cff909090" .. L["no price"] .. "|r")
      GameTooltip:AddDoubleLine("   |cff909090" .. L["made with %s"]:format(reagent.craftRecipe or "?") .. "|r",
        "|cff909090" .. L["buy:"] .. "|r " .. buy, 1, 1, 1, 1, 1, 1)
    end
  end

  GameTooltip:AddLine(" ")
  local costLabel = entry.ownedFree and L["Cost to buy what you lack"] or L["Crafting cost"]
  GameTooltip:AddDoubleLine(costLabel, ns.FormatMoney(entry.cost), 1, 1, 1, 1, 1, 1)
  if UsesCrafted(entry) then
    GameTooltip:AddLine(L["Includes reagents you craft because that is cheaper than buying them"], 0.6, 0.6, 0.6, true)
  end
  if entry.valueSource == "vendor" then
    -- vendor mode: what a vendor pays for what one craft makes
    if entry.value then
      GameTooltip:AddDoubleLine(L["Vendor value"], ns.FormatMoney(entry.value), 1, 1, 1, 1, 1, 1)
      GameTooltip:AddDoubleLine(L["Profit"], ns.FormatMoney(entry.profit), 1, 1, 1, 1, 1, 1)
    else
      GameTooltip:AddLine(L["A vendor doesn't buy the crafted item"], 1, 0.5, 0.25)
    end
  elseif entry.unitAH then
    local made = entry.numMade ~= 1 and (" x%g"):format(entry.numMade) or ""
    GameTooltip:AddDoubleLine(L["AH value%s (after 5%% cut)"]:format(made), ns.FormatMoney(entry.value),
      1, 1, 1, 1, 1, 1)
    GameTooltip:AddDoubleLine(L["Profit"], ns.FormatMoney(entry.profit), 1, 1, 1, 1, 1, 1)
    AddAgeLine(entry.age)
  else
    GameTooltip:AddLine(L["No Auctionator price for the crafted item"], 1, 0.5, 0.25)
  end
  AddDisenchantLines(entry)
  if entry.missingReagents then
    GameTooltip:AddLine(L["Some reagents have no price, so the cost is too low"], 1, 0.5, 0)
  end
  if entry.skillChance then
    if entry.skillCost then
      local points = entry.skillUps and entry.skillUps > 1 and (" x" .. entry.skillUps) or ""
      GameTooltip:AddDoubleLine(L["Skill-up chance ~%d%%%s"]:format(entry.skillChance * 100, points),
        ns.FormatMoney(entry.skillCost) .. " " .. L["per point"], 1, 1, 1, 1, 1, 1)
    else
      GameTooltip:AddLine(L["Gray recipe: no more skill points"], 0.6, 0.6, 0.6)
    end
  end
  local queued = ns.QueuedCount(entry)
  if queued > 0 then
    GameTooltip:AddLine(L["Queued: %d for the shopping list"]:format(queued), 0.4, 0.73, 1)
  end
  GameTooltip:AddLine(L["Click to select - Shift-click to link"], 0.5, 0.5, 0.5)
  GameTooltip:AddLine(L["Right-click to queue - Shift-right-click to unqueue"], 0.5, 0.5, 0.5)
  GameTooltip:Show()
end

local function RowOnLeave()
  GameTooltip:Hide()
end

-- Whether Owned free lowered the recipe's cost: you have some of at least one reagent.
local function UsesOwned(entry)
  if not entry.ownedFree then
    return false
  end
  for _, reagent in ipairs(entry.reagents) do
    if reagent.owned and reagent.owned > 0 and reagent.count > 0 then
      return true
    end
  end
  return false
end

local OWNED_TOOLTIP = L["Count reagents already in your bags and bank as free, so Cost and Profit show what crafting from your own stock earns."]
local VENDOR_TOOLTIP = L["Value crafted items at what a vendor pays for them instead of their auction price. The list, its sort and the profession window's profit tags follow it."]
local RAID_TOOLTIP = L["Only recipes that make raid supplies: flasks, elixirs, potions, food that makes you well fed, weapon stones and oils, armor kits, bombs, bandages, and gear with fire resistance."]

-- "Owned free (12)": how many recipes in the list it applies to.
local function UpdateOwnedLabel()
  if not ownedCheck then
    return
  end
  if ProfitSortDB.ownedFree then
    ownedCheck.label:SetText(L["Owned free (%d)"]:format(ownedApplied))
  else
    ownedCheck.label:SetText(L["Owned free"])
  end
  ownedCheck:SetHitRectInsets(0, -(ownedCheck.label:GetStringWidth() + 4), 0, 0)
end

-- Exact money text for the Min profit box: "1g 5s 20c", "75s", "0".
local function PlainMoney(copper)
  copper = math.max(0, math.floor(copper or 0))
  local parts = {}
  local gold, silver = math.floor(copper / 10000), math.floor(copper / 100) % 100
  if gold > 0 then
    parts[#parts + 1] = gold .. "g"
  end
  if silver > 0 then
    parts[#parts + 1] = silver .. "s"
  end
  if copper % 100 > 0 then
    parts[#parts + 1] = (copper % 100) .. "c"
  end
  return #parts > 0 and table.concat(parts, " ") or "0"
end

local MIN_TOOLTIP = L["Hide recipes that earn less than this per craft (after the 5% AH cut), every recipe that loses money, and recipes without an AH price."]
  .. " " .. L["At 0 only losses and break-even recipes are hidden."]

-- The amount box: Enter or clicking elsewhere applies the amount (and turns the filter on), Escape undoes.
local function ApplyMinProfit(box)
  local amount = ns.ParseMoney(box:GetText())
  if amount and (amount ~= ProfitSortDB.minProfit or not ProfitSortDB.minProfitOn) and box.edited then
    ProfitSortDB.minProfit = amount
    ProfitSortDB.minProfitOn = true
    minCheck:SetChecked(true)
    UI:Refresh()
  end
  box.edited = false
  box:SetText(PlainMoney(ProfitSortDB.minProfit))
end

local function CreateCheck(label, dbKey, tooltip)
  local check = ns.T.Check(panel, label, "GameFontHighlightSmall")
  check:SetHitRectInsets(0, -(check.label:GetStringWidth() + 4), 0, 0)

  check:SetScript("OnShow", function(self)
    self:SetChecked(ProfitSortDB[dbKey])
  end)
  check:SetScript("OnClick", function(self)
    ProfitSortDB[dbKey] = self:GetChecked() and true or false
    UI:Refresh()
  end)
  check:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:SetText(tooltip, 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  check:SetScript("OnLeave", RowOnLeave)
  return check
end

local function Create()
  panel = CreateFrame("Frame", "ProfitSortPanel", UIParent)
  panel:SetSize(PANEL_WIDTH, PANEL_HEIGHT)
  panel:SetToplevel(true)
  panel:SetClampedToScreen(true)
  panel:EnableMouse(true)
  panel:SetMovable(true)
  panel:RegisterForDrag("LeftButton")
  local moved -- (a drag of the panel itself, not a scale)
  panel:SetScript("OnDragStart", function(self)
    moved = true
    self:StartMoving()
  end)
  -- Also run after an Alt + drag scale (Tylesser.lua T.Scalable): a panel docked to the profession window (no
  -- position of its own) is then docked again, at its new size; a moved one keeps the place the scale left it at.
  panel:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    self:SetUserPlaced(false)
    if not dockParent then
      local point, _, relativePoint, x, y = self:GetPoint(1)
      ProfitSortDB.materialsPosition = {point, relativePoint, x, y}
    elseif moved or ProfitSortDB.position then
      local point, _, relativePoint, x, y = self:GetPoint(1)
      ProfitSortDB.position = {point, relativePoint, x, y}
    else
      ApplyPosition()
    end
    moved = nil
  end)
  panel:Hide()
  ns.T.Scalable(panel, "panel", ProfitSortDB.panelScale, { gamepad = "side" }) -- Alt + drag a corner: bigger or smaller

  ns.T.Stone(panel)
  local titleBar = ns.T.TitleBar(panel, "Profit Sort")
  panel.title = titleBar.title

  local closeButton = ns.T.CloseButton(titleBar)
  closeButton:SetPoint("RIGHT", -4, 0)
  closeButton:SetScript("OnClick", function()
    panel:Hide()
    if provider then
      ProfitSortDB.shown = false
    end
    standalone = false
    UI:UpdateVisibility()
  end)

  -- Crafting cooldowns of all your characters (Cooldowns.lua): hover for the list, click to print it.
  local cooldownButton = CreateFrame("Button", nil, titleBar)
  cooldownButton:SetSize(20, 20)
  cooldownButton:SetPoint("RIGHT", closeButton, "LEFT", -6, 0)
  cooldownButton.icon = cooldownButton:CreateTexture(nil, "ARTWORK")
  cooldownButton.icon:SetAllPoints()
  cooldownButton.icon:SetTexture("Interface\\Icons\\INV_Misc_PocketWatch_01")
  cooldownButton.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  cooldownButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  cooldownButton.count = cooldownButton:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
  cooldownButton.count:SetPoint("BOTTOMRIGHT", 2, -2)
  cooldownButton.count:SetTextColor(0.25, 1, 0.25)
  cooldownButton:SetScript("OnClick", ns.PrintCooldowns)
  cooldownButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetText(L["Crafting cooldowns"], 1, 0.82, 0)
    ns.AddCooldownLines(GameTooltip)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Click to print the list in chat (also /psort cooldowns)."], 0.5, 0.5, 0.5, true)
    GameTooltip:Show()
  end)
  cooldownButton:SetScript("OnLeave", RowOnLeave)
  panel.cooldownButton = cooldownButton

  -- The leveling route (RouteWindow.lua): the cheapest way to raise a profession's skill.
  local routeButton = CreateFrame("Button", nil, titleBar)
  routeButton:SetSize(20, 20)
  routeButton:SetPoint("RIGHT", cooldownButton, "LEFT", -6, 0)
  routeButton.icon = routeButton:CreateTexture(nil, "ARTWORK")
  routeButton.icon:SetAllPoints()
  routeButton.icon:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
  routeButton.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  routeButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  routeButton:SetScript("OnClick", function()
    ns.RouteWindow.Toggle()
  end)
  routeButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetText(L["Leveling route"], 1, 0.82, 0)
    GameTooltip:AddLine(L["The cheapest way to raise a profession's skill with recipes you know or can learn at a trainer."], 1, 1, 1, true)
    GameTooltip:AddLine(L["Click to open (also /psort route)."], 0.5, 0.5, 0.5, true)
    GameTooltip:Show()
  end)
  routeButton:SetScript("OnLeave", RowOnLeave)
  routeButton:SetShown(ns.Route ~= nil and ns.Route.Available()) -- WoW Forever's recipe data only
  panel.routeButton = routeButton

  -- Tabs: Recipes (needs a profession window), then each material kind by the game's own name.
  local function MakeTab(key, label, tip)
    local tab = ns.T.Button(panel, 60, TAB_HEIGHT, label)
    tab:SetWidth(math.ceil(tab.label:GetStringWidth()) + 20)
    tab.key = key
    tab:SetMotionScriptsWhileDisabled(true)
    tab:SetScript("OnClick", function()
      ProfitSortDB.tab = key
      UI:Refresh()
    end)
    tab:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(label, 1, 0.82, 0)
      GameTooltip:AddLine(tip, 1, 1, 1, true)
      if key == "recipes" and not provider then
        GameTooltip:AddLine(L["Open a profession window to see its recipes."], 1, 0.5, 0.25, true)
      end
      GameTooltip:Show()
    end)
    tab:SetScript("OnLeave", RowOnLeave)
    if #tabs == 0 then
      tab:SetPoint("TOPLEFT", LEFT, TAB_Y)
    else
      tab:SetPoint("LEFT", tabs[#tabs], "RIGHT", 4, 0)
    end
    table.insert(tabs, tab)
  end
  MakeTab("recipes", L["Recipes"], L["The recipes of the open profession window, sorted by profit."])
  for _, kind in ipairs(ns.Materials.KINDS) do
    MakeTab(kind.key, ns.Materials.KindName(kind),
      L["What each one sells for at the auction house and at a vendor, and what yours are worth. No crafting needed."])
  end
  MakeTab("darkmoon", ns.Materials.KindName(ns.Darkmoon.KIND),
    L["Darkmoon Faire decks: what a deck sells for against its eight cards bought one by one, the cards you have and what the missing ones cost."])

  -- Column headers (click to sort); placed per tab by ApplyColumns.
  for _, column in ipairs(ALL_COLUMNS) do
    local header = CreateFrame("Button", nil, panel)
    header:SetHeight(18)
    header.key = column.key
    header.justify = column.justify

    local text = header:CreateFontString(nil, "OVERLAY")
    ns.T.Font(text, 10, ns.T.MUTED)
    text:SetJustifyH(column.justify)
    header.text = text

    local arrow = header:CreateTexture(nil, "OVERLAY")
    arrow:SetTexture("Interface\\Buttons\\UI-SortArrow")
    arrow:SetSize(9, 8)
    if column.justify == "LEFT" then
      local indent = column.key == "name" and ICON_SPACE or 0
      text:SetPoint("TOPLEFT", indent, 0)
      text:SetPoint("BOTTOMRIGHT")
      header.indent = indent
    else
      text:SetPoint("TOPLEFT")
      text:SetPoint("BOTTOMRIGHT", -12, 0)
      arrow:SetPoint("RIGHT", header, "RIGHT", 0, 0)
    end
    header.arrow = arrow

    header:SetScript("OnClick", function()
      SetSort(column.key)
    end)
    header:SetScript("OnEnter", function()
      text:SetTextColor(1, 1, 1)
    end)
    header:SetScript("OnLeave", function()
      text:SetTextColor(ns.T.MUTED[1], ns.T.MUTED[2], ns.T.MUTED[3])
    end)

    headers[column.key] = header
  end

  local divider = panel:CreateTexture(nil, "ARTWORK")
  divider:SetColorTexture(ns.T.BRONZE[1], ns.T.BRONZE[2], ns.T.BRONZE[3], 0.8)
  divider:SetHeight(1)
  divider:SetPoint("TOPLEFT", LEFT, ROWS_Y + 1)
  divider:SetWidth(CONTENT_WIDTH)

  -- Scrolling list
  scrollFrame = CreateFrame("ScrollFrame", "ProfitSortScrollFrame", panel, "FauxScrollFrameTemplate")
  scrollFrame:SetPoint("TOPLEFT", LEFT, ROWS_Y)
  scrollFrame:SetSize(CONTENT_WIDTH, NUM_ROWS * ROW_HEIGHT)
  scrollFrame:SetScript("OnVerticalScroll", function(self, offset)
    FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, function()
      UI:UpdateRows()
    end)
  end)

  for i = 1, NUM_ROWS do
    local row = CreateFrame("Button", nil, panel)
    row:SetSize(CONTENT_WIDTH, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", LEFT, ROWS_Y - (i - 1) * ROW_HEIGHT)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.profitSortRow = true -- Tooltip.lua leaves these tooltips alone

    if i % 2 == 0 then
      local stripe = row:CreateTexture(nil, "BACKGROUND")
      stripe:SetAllPoints()
      stripe:SetColorTexture(1, 1, 1, 0.03)
    end

    row.selected = row:CreateTexture(nil, "BORDER")
    row.selected:SetAllPoints()
    row.selected:SetColorTexture(1, 0.82, 0, 0.18)
    row.selected:Hide()

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", 0, 0)

    row.cells = {} -- one per column key; ApplyColumns places them for the open tab
    for _, column in ipairs(ALL_COLUMNS) do
      local cell = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      cell:SetJustifyH(column.justify)
      cell:SetWordWrap(false)
      cell:SetHeight(ROW_HEIGHT)
      row.cells[column.key] = cell
    end
    -- "[3] Q2" (craftable now, queued) at the right end of the name column, so a long name never pushes it out
    row.badge = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.badge:SetJustifyH("RIGHT")
    row.badge:SetWordWrap(false)
    row.badge:Hide()

    row:SetScript("OnClick", RowOnClick)
    row:SetScript("OnEnter", RowOnEnter)
    row:SetScript("OnLeave", RowOnLeave)
    rows[i] = row
  end

  -- Footer
  local craftable = CreateCheck(L["Craftable now"], "craftableOnly",
    L["Only show recipes you have the reagents for right now."])
  craftable:SetPoint("BOTTOMLEFT", 10, 9 + FILTER_ROW)

  local priced = CreateCheck(L["Has AH price"], "hideUnpriced",
    L["Hide recipes whose crafted item has no Auctionator price."])
  priced:SetPoint("LEFT", craftable.label, "RIGHT", 12, 0)

  local owned = CreateCheck(L["Owned free"], "ownedFree", OWNED_TOOLTIP)
  owned:SetPoint("LEFT", priced.label, "RIGHT", 12, 0)
  owned:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:SetText(OWNED_TOOLTIP, 1, 1, 1, 1, true)
    if ProfitSortDB.ownedAlts then
      if ns.SyndicatorReady() then
        GameTooltip:AddLine(L["Also counts your other characters' bags, bank and mail (from Syndicator)."], 0.6, 0.6, 0.6, true)
      else
        GameTooltip:AddLine(L["Your other characters are only counted with Syndicator installed."], 1, 0.5, 0.25, true)
      end
    end
    if ProfitSortDB.ownedFree then
      GameTooltip:AddLine(L["Lowers the cost of %d of the %d recipes in the list."]:format(ownedApplied, #entries),
        0.25, 1, 0.25, true)
    end
    GameTooltip:Show()
  end)
  ownedCheck = owned

  local raid = CreateCheck(L["Raid"], "raidOnly", RAID_TOOLTIP)
  raid:SetPoint("LEFT", owned.label, "RIGHT", 12, 0)

  -- Vendor mode: value = what a vendor pays (the game's sell price) instead of the auction house
  local vendorMode = CreateCheck(L["Vendor"], "vendorMode", VENDOR_TOOLTIP)
  vendorCheck = vendorMode
  vendorMode:SetPoint("LEFT", raid.label, "RIGHT", 12, 0)
  vendorMode:HookScript("OnClick", function()
    if ns.RowTags then
      ns.RowTags.Invalidate()
    end
  end)

  -- the material tabs' filter
  local ownedOnly = CreateCheck(L["Owned only"], "materialsOwnedOnly",
    L["Only show items in your bags and bank (and on your other characters when Owned free counts them)."])
  ownedOnly:SetPoint("BOTTOMLEFT", 10, 9)
  table.insert(materialControls, ownedOnly)

  minCheck = CreateCheck(L["Min profit"], "minProfitOn", MIN_TOOLTIP)
  minCheck:SetPoint("BOTTOMLEFT", 10, 9)
  minCheck:SetHitRectInsets(0, -(minCheck.label:GetStringWidth() + 4), 0, 0)
  minCheck:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:SetText(MIN_TOOLTIP, 1, 1, 1, 1, true)
    if ProfitSortDB.minProfitOn then
      GameTooltip:AddLine(L["Hides %d of %d recipes."]:format(minHidden, minTotal), 0.25, 1, 0.25, true)
    end
    GameTooltip:Show()
  end)

  minBox = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
  minBox:SetSize(64, 18)
  minBox:SetAutoFocus(false)
  minBox:SetMaxLetters(16)
  ns.T.EditBox(minBox)
  minBox:SetPoint("LEFT", minCheck.label, "RIGHT", 10, 0)
  minBox:SetText(PlainMoney(ProfitSortDB.minProfit))
  minBox:SetScript("OnTextChanged", function(self, userInput)
    if userInput then
      self.edited = true
    end
  end)
  minBox:SetScript("OnEnterPressed", function(self)
    ApplyMinProfit(self)
    self:ClearFocus()
  end)
  minBox:HookScript("OnEditFocusLost", ApplyMinProfit) -- the template clears the highlight there
  minBox:SetScript("OnEscapePressed", function(self)
    self.edited = false
    self:ClearFocus()
  end)
  minBox:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:SetText(L["Min profit per craft"], 1, 0.82, 0)
    GameTooltip:AddLine(L["Type an amount like 50s, 1g or 1g 50s (a plain number is silver), then press Enter."],
      1, 1, 1, true)
    GameTooltip:Show()
  end)
  minBox:SetScript("OnLeave", RowOnLeave)

  shoppingButton = ns.T.Button(panel, 116, 20)
  shoppingButton:SetPoint("BOTTOMRIGHT", -12, 11)
  shoppingButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  shoppingButton:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
      ns.ClearQueue()
      UI:UpdateRows()
      UI:UpdateShoppingButton()
    else
      ns.CreateShoppingList()
    end
  end)
  shoppingButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L["Auctionator shopping list"], 1, 0.82, 0)
    GameTooltip:AddLine(L["Right-click recipes to queue crafts, then click here."], 1, 1, 1, true)
    GameTooltip:AddLine(L["Creates the list '%s' with the reagents you still need (minus what's in your bags and bank). At the auction house the search starts right away."]:format(ns.SHOPPING_LIST_NAME), 1, 1, 1, true)
    local toBuy, toCraft = ns.ReagentsToBuy()
    if #toBuy > 0 then
      GameTooltip:AddLine(" ")
      for _, reagent in ipairs(toBuy) do
        GameTooltip:AddDoubleLine(reagent.name or ("item:" .. tostring(reagent.itemID)), reagent.count, 1, 1, 1, 1, 1, 1)
      end
    end
    if #toCraft > 0 then
      GameTooltip:AddLine(" ")
      GameTooltip:AddLine(L["Craft first (their reagents are in the list):"], 1, 0.82, 0)
      for _, reagent in ipairs(toCraft) do
        GameTooltip:AddDoubleLine(reagent.name or ("item:" .. tostring(reagent.itemID)),
          ("%dx %s"):format(reagent.count, reagent.recipe or "?"), 1, 1, 1, 0.6, 0.6, 0.6)
      end
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Right-click to clear the queue"], 0.6, 0.6, 0.6)
    GameTooltip:Show()
  end)
  shoppingButton:SetScript("OnLeave", RowOnLeave)

  status = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  -- left of the Shopping list button (116 wide, 12 from the edge), anchored to the panel: the material tabs hide the button
  status:SetPoint("RIGHT", panel, "BOTTOMRIGHT", -136, 21)
  status:SetJustifyH("RIGHT")
  -- hovering the status line: which filters hide how many recipes
  local statusHover = CreateFrame("Frame", nil, panel)
  statusHover:SetAllPoints(status)
  statusHover:EnableMouse(true)
  statusHover:SetScript("OnEnter", function(self)
    if not (hiddenBy and hiddenBy.total > 0 and not CurrentKind()) then
      return
    end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:AddLine(L["Recipes your filters hide"])
    for _, reason in ipairs({ { "window", L["The profession window's search or filters"] }, { "craftable", L["Craftable now"] },
      { "priced", L["Has AH price"] }, { "raid", L["Raid"] }, { "min", L["Min profit"] } }) do
      if hiddenBy[reason[1]] > 0 then
        GameTooltip:AddDoubleLine(reason[2], hiddenBy[reason[1]], 1, 1, 1, 1, 0.82, 0)
      end
    end
    GameTooltip:Show()
  end)
  statusHover:SetScript("OnLeave", function()
    GameTooltip:Hide()
  end)

  for _, control in ipairs({craftable, priced, owned, raid, vendorMode, minCheck, minBox, shoppingButton}) do
    table.insert(recipeControls, control)
  end

  -- Addon icon next to the profession window that reopens the panel
  toggle = CreateFrame("Button", "ProfitSortToggle", UIParent)
  toggle:SetSize(36, 36)
  toggle:SetNormalTexture("Interface\\AddOns\\ProfitSort\\Media\\Icon")
  toggle:SetPushedTexture("Interface\\AddOns\\ProfitSort\\Media\\Icon")
  local pushed = toggle:GetPushedTexture()
  if pushed then
    pushed:SetVertexColor(0.75, 0.75, 0.75)
  end
  toggle:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  toggle:SetScript("OnClick", function()
    ProfitSortDB.shown = true
    UI:UpdateVisibility()
  end)
  toggle:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Tylesser - Auctionator Profit Sort", 1, 0.82, 0)
    GameTooltip:AddLine(L["Click to show the profit list."], 1, 1, 1)
    GameTooltip:Show()
  end)
  toggle:SetScript("OnLeave", RowOnLeave)
  toggle:Hide()
end

-- Place the headers and row cells of a column list (recipe or material columns); the others are hidden.
local function ApplyColumns(columns)
  if shownColumns == columns then
    return
  end
  shownColumns = columns
  local used = {}
  local x = LEFT
  for c, column in ipairs(columns) do
    used[column.key] = true
    local header = headers[column.key]
    header:ClearAllPoints()
    header:SetPoint("TOPLEFT", x, HEADER_Y)
    header:SetWidth(column.width)
    header.text:SetText(column.label)
    if header.justify == "LEFT" then
      header.arrow:ClearAllPoints()
      header.arrow:SetPoint("LEFT", header, "LEFT", header.indent + header.text:GetStringWidth() + 3, 0)
    end
    header:Show()
    for _, row in ipairs(rows) do
      local cell = row.cells[column.key]
      cell:ClearAllPoints()
      if c == 1 then
        cell:SetPoint("LEFT", x - LEFT + ICON_SPACE, 0)
        cell:SetWidth(column.width - ICON_SPACE)
        row.nameWidth = column.width - ICON_SPACE
        row.badge:ClearAllPoints()
        row.badge:SetPoint("RIGHT", row, "LEFT", x - LEFT + column.width, 0)
      else
        cell:SetPoint("LEFT", x - LEFT, 0)
        cell:SetWidth(column.width)
      end
      cell:Show()
    end
    x = x + column.width + COL_GAP
  end
  for key, header in pairs(headers) do
    if not used[key] then
      header:Hide()
      for _, row in ipairs(rows) do
        row.cells[key]:Hide()
      end
    end
  end
end

local function UpdateArrows(sortKey, ascending)
  for key, header in pairs(headers) do
    if key == sortKey then
      if ascending then
        header.arrow:SetTexCoord(0, 0.5625, 1, 0)
      else
        header.arrow:SetTexCoord(0, 0.5625, 0, 1)
      end
      header.arrow:Show()
    else
      header.arrow:Hide()
    end
  end
end

local OTHER_TAB = {0.82, 0.82, 0.82}

-- The tab row and the footer for the open tab.
local function ApplyTab(kind)
  local open = kind and kind.key or "recipes"
  for _, tab in ipairs(tabs) do
    -- the open tab: gold and lit; the others light grey (Tylesser.lua greys a disabled one)
    tab.textColor = tab.key == open and ns.T.GOLD or OTHER_TAB
    tab:SetEnabled(tab.key ~= "recipes" or provider ~= nil)
    local color = tab:IsEnabled() and tab.textColor or ns.T.GREY
    tab.label:SetTextColor(color[1], color[2], color[3])
    if tab.key == open then
      tab:LockHighlight()
    else
      tab:UnlockHighlight()
    end
  end
  for _, control in ipairs(recipeControls) do
    control:SetShown(not kind)
  end
  for _, control in ipairs(materialControls) do
    control:SetShown(kind ~= nil)
  end
  ApplyColumns(kind and (kind.darkmoon and DARKMOON_COLUMNS or MATERIAL_COLUMNS) or COLUMNS)
end

local function UpdateMaterialRow(row, entry)
  row.icon:SetTexture(entry.icon)
  row.cells.name:SetText(entry.name)
  local color = entry.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[entry.quality]
  if color then
    row.cells.name:SetTextColor(color.r, color.g, color.b)
  else
    row.cells.name:SetTextColor(1, 1, 1)
  end
  row.cells.value:SetText(ns.FormatMoney(entry.value))
  row.cells.vendor:SetText(ns.FormatMoney(entry.vendor))
  row.cells.owned:SetText(entry.owned > 0 and entry.owned or "")
  row.cells.worth:SetText(entry.worth and ns.FormatMoney(entry.worth) or "")
  row.selected:Hide()
end

-- "*" after an amount that leaves out cards without a price
local PARTIAL = "|cffff8000*|r"

local function UpdateDarkmoonRow(row, entry)
  row.icon:SetTexture(entry.icon)
  row.cells.name:SetText(entry.name)
  local color = entry.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[entry.quality]
  if color then
    row.cells.name:SetTextColor(color.r, color.g, color.b)
  else
    row.cells.name:SetTextColor(1, 1, 1)
  end
  row.cells.value:SetText(ns.FormatMoney(entry.value))
  row.cells.cards:SetText(ns.FormatMoney(entry.cards) .. (entry.cardsPartial and PARTIAL or ""))
  row.cells.gain:SetText(ns.FormatMoney(entry.gain))
  row.cells.have:SetText((entry.have == 8 and "|cff40ff40%d/8|r" or "%d/8"):format(entry.have))
  if entry.missingCount == 0 then
    row.cells.missing:SetText("|cff40ff40" .. L["Ready##deck"] .. "|r")
  else
    row.cells.missing:SetText(ns.FormatMoney(entry.missing) .. (entry.missingPartial and PARTIAL or ""))
  end
  row.selected:Hide()
end

-- The badge beside the name ("[3] Q2"), or none; the name gets the rest of the column and is cut there.
local function SetNameBadge(row, text)
  local name, badge = row.cells.name, row.badge
  local width = row.nameWidth or name:GetWidth()
  if not text then
    badge:SetText("")
    badge:Hide()
    name:SetWidth(width)
    return
  end
  badge:SetText(text)
  badge:Show()
  local used = badge:GetStringWidth() or 0
  if used <= 0 then -- not drawn yet: about 6 px a character at this size
    used = #text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") * 6
  end
  name:SetWidth(math.max(20, width - used - 4))
end

function UI:UpdateRows()
  if not panel then
    return
  end
  FauxScrollFrame_Update(scrollFrame, #entries, NUM_ROWS, ROW_HEIGHT)
  local offset = FauxScrollFrame_GetOffset(scrollFrame)

  for i, row in ipairs(rows) do
    local entry = entries[offset + i]
    row.entry = entry
    if entry and entry.darkmoon then
      SetNameBadge(row, nil)
      UpdateDarkmoonRow(row, entry)
      row:Show()
    elseif entry and entry.material then
      SetNameBadge(row, nil)
      UpdateMaterialRow(row, entry)
      row:Show()
    elseif entry then
      row.icon:SetTexture(entry.icon)

      local badge = {}
      if entry.numAvailable > 0 then
        badge[#badge + 1] = "|cff80ff80[" .. entry.numAvailable .. "]|r"
      end
      local queued = ns.QueuedCount(entry)
      if queued > 0 then
        badge[#badge + 1] = "|cff66bbffQ" .. queued .. "|r"
      end
      if entry.deGain then
        badge[#badge + 1] = "|cffbf99f2" .. L["DE##disenchant"] .. "|r"
      end
      SetNameBadge(row, #badge > 0 and table.concat(badge, " ") or nil)
      row.cells.name:SetText(entry.name)
      local color = entry.color
      if color then
        row.cells.name:SetTextColor(color.r, color.g, color.b)
      else
        row.cells.name:SetTextColor(1, 1, 1)
      end

      local warning = entry.missingReagents and "|cffff8000*|r" or ""
      row.cells.cost:SetText(ns.FormatMoney(entry.cost) .. warning)
      row.cells.value:SetText(ns.FormatMoney(entry.value))
      row.cells.profit:SetText(ns.FormatMoney(entry.profit))
      row.cells.margin:SetText(ns.FormatMargin(entry.margin))
      if entry.skillCost then
        row.cells.skillCost:SetText(ns.FormatMoney(entry.skillCost) .. warning)
      else
        row.cells.skillCost:SetText(ns.FormatMoney(nil))
      end
      row.selected:SetShown(entry.key == selectedKey)
      row:Show()
    else
      row:Hide()
    end
  end
end

local Materials = ns.Materials

-- While the game's item list is read (once per game build): the share read so far, then the full list.
local function OnMaterialScan()
  if not (panel and panel:IsShown() and CurrentKind()) then
    return
  end
  local progress = Materials.Progress()
  if progress then
    status:SetText(L["Reading the game's item list... %d%%"]:format(math.floor(progress * 100)))
  else
    UI:Refresh()
  end
end

-- The Darkmoon tab: one row per deck (Darkmoon.lua), always all of them unless Owned only is on.
local function RefreshDarkmoon(kind)
  local all = ns.Darkmoon.Entries()
  local priced = 0
  for _, entry in ipairs(all) do
    if entry.value then
      priced = priced + 1
    end
    if not ProfitSortDB.materialsOwnedOnly or entry.owned > 0 then
      table.insert(entries, entry)
    end
  end
  Materials.Sort(entries, ProfitSortDB.materialSort, ProfitSortDB.materialAscending)
  if priced == 0 then
    status:SetText("|cffff8000" .. L["No AH prices yet - scan at the AH"] .. "|r")
  else
    status:SetText(L["%d/%d priced"]:format(priced, #all))
  end
  local ready = ns.ReadyCooldowns()
  panel.cooldownButton.count:SetText(ready > 0 and ready or "")
  UI:UpdateRows()
end

local function RefreshMaterials(kind)
  wipe(entries)
  panel.title:SetText(L["Profit - %s"]:format(Materials.KindName(kind)))
  UpdateArrows(ProfitSortDB.materialSort, ProfitSortDB.materialAscending)
  if kind.darkmoon then
    RefreshDarkmoon(kind)
    return
  end
  if not Materials.Ready() then
    Materials.Scan(OnMaterialScan)
    if Materials.Progress() then
      status:SetText(L["Reading the game's item list... %d%%"]:format(math.floor(Materials.Progress() * 100)))
    else
      status:SetText("")
    end
    UI:UpdateRows()
    return
  end
  local all = Materials.Entries(kind)
  local priced = 0
  for _, entry in ipairs(all) do
    entry.material = true
    if entry.value then
      priced = priced + 1
    end
    if not ProfitSortDB.materialsOwnedOnly or entry.owned > 0 then
      table.insert(entries, entry)
    end
  end
  Materials.Sort(entries, ProfitSortDB.materialSort, ProfitSortDB.materialAscending)
  if priced == 0 then
    status:SetText("|cffff8000" .. L["No AH prices yet - scan at the AH"] .. "|r")
  else
    status:SetText(L["%d/%d priced"]:format(priced, #all))
  end
  local ready = ns.ReadyCooldowns()
  panel.cooldownButton.count:SetText(ready > 0 and ready or "")
  UI:UpdateRows()
end

function UI:IsOpen()
  return panel ~= nil and panel:IsShown()
end

-- Whether the open panel lists the profession window's recipes (not a material tab).
function UI:ShowsRecipes()
  return provider ~= nil and CurrentKind() == nil
end

local function RefreshList(self)
  local kind = CurrentKind()
  ApplyTab(kind)
  if kind then
    RefreshMaterials(kind)
    return
  end
  if not provider then
    return
  end

  local all = provider.Scan()
  ns.Rescan.Want(all, ns.Providers and provider == ns.Providers.Professions)
  wipe(entries)
  local pricedCount = 0
  local crafts = ProfitSortDB.craftReagents and ns.BuildCraftIndex(all) or nil
  minHidden, minTotal = 0, 0
  hiddenBy = { window = 0, craftable = 0, priced = 0, raid = 0, min = 0, total = 0 }
  for _, entry in ipairs(all) do
    ns.Evaluate(entry, ProfitSortDB.ownedFree, crafts)
    if entry.value then
      pricedCount = pricedCount + 1
    end
    local keep, why = true, nil
    if entry.visible == false then
      keep, why = false, "window"
    end
    if keep and ProfitSortDB.craftableOnly and entry.numAvailable <= 0 then
      keep, why = false, "craftable"
    end
    if keep and ProfitSortDB.hideUnpriced and entry.value == nil then
      keep, why = false, "priced"
    end
    if keep and ProfitSortDB.raidOnly and not ns.RaidKind(entry.itemID) then
      keep, why = false, "raid"
    end
    if keep then
      minTotal = minTotal + 1
      local profit = ns.BestProfit(entry)
      if ProfitSortDB.minProfitOn and not (profit and profit > 0 and profit >= ProfitSortDB.minProfit) then
        keep, why = false, "min"
        minHidden = minHidden + 1
      end
    end
    if why then
      hiddenBy[why] = hiddenBy[why] + 1
      hiddenBy.total = hiddenBy.total + 1
    end
    if keep then
      table.insert(entries, entry)
    end
  end
  ns.SortEntries(entries, ProfitSortDB.sortKey, ProfitSortDB.ascending)
  ns.RememberProducts(all)
  if ns.Providers and provider == ns.Providers.Professions then
    -- the recipes this character knows (the leveling route) and the profession window's row tags
    if ns.Route and provider.IsOwn() then
      ns.Route.RememberKnown(all, ns.Route.OpenLine())
    end
    if ns.RowTags then
      ns.RowTags.Store(all)
    end
  end

  ownedApplied = 0
  for _, entry in ipairs(entries) do
    if UsesOwned(entry) then
      ownedApplied = ownedApplied + 1
    end
  end
  UpdateOwnedLabel()

  panel.title:SetText(L["Profit - %s"]:format(provider.GetTitle() or L["Profession"]))
  headers.value.text:SetText(ns.VendorMode() and L["Vendor Value"] or L["AH Value"])
  vendorCheck:SetChecked(ns.VendorMode())
  if #all > 0 and pricedCount == 0 and ns.VendorMode() then
    status:SetText("|cffff8000" .. L["No vendor prices yet"] .. "|r")
  elseif #all > 0 and pricedCount == 0 then
    status:SetText("|cffff8000" .. L["No AH prices yet - scan at the AH"] .. "|r")
  else
    status:SetText(L["%d/%d priced"]:format(pricedCount, #all))
  end
  if hiddenBy.total > 0 then
    status:SetText(status:GetText() .. "  |cffffd100" .. L["%d hidden"]:format(hiddenBy.total) .. "|r")
  end

  UpdateArrows(ProfitSortDB.sortKey, ProfitSortDB.ascending)

  local ready = ns.ReadyCooldowns()
  panel.cooldownButton.count:SetText(ready > 0 and ready or "")

  self:UpdateRows()
  self:UpdateShoppingButton()
end

function UI:Refresh()
  if not (panel and panel:IsShown()) then
    return
  end
  local started = ns.Rescan.Start()
  RefreshList(self)
  ns.Rescan.Done(started)
end

function UI:UpdateShoppingButton()
  if not shoppingButton then
    return
  end
  local total = ns.QueueTotal()
  shoppingButton:SetText(total > 0 and L["Shopping list (%d)"]:format(total) or L["Shopping list"])
end

function UI:UpdateVisibility()
  if not panel then
    return
  end
  local attached = provider ~= nil
  panel:SetShown((attached and ProfitSortDB.shown) or (not attached and standalone))
  toggle:SetShown(attached and not ProfitSortDB.shown)
  if panel:IsShown() then
    self:Refresh()
  end
end

-- /psort without a profession window, and /psort herb / ore / cloth: the material tabs on their own.
-- kindKey opens that tab (and keeps the panel open); without it the panel opens or closes.
function UI:ShowMaterials(kindKey)
  if not panel then
    Create()
  end
  if kindKey then
    ProfitSortDB.tab = kindKey
  end
  if provider then
    ProfitSortDB.shown = kindKey and true or not ProfitSortDB.shown
  else
    standalone = kindKey and true or not standalone
    ns.Rescan.Forget()
    ApplyPosition()
  end
  self:UpdateVisibility()
end

function UI:Attach(newProvider)
  if not panel then
    Create()
  end
  standalone = false
  provider = newProvider
  dockParent = newProvider.GetFrame()
  selectedKey = nil
  ApplyPosition()
  self:UpdateVisibility()
end

function UI:Detach()
  provider = nil
  dockParent = nil
  if panel then
    panel:Hide()
    toggle:Hide()
  end
end

function UI:ResetPosition()
  ProfitSortDB.position = nil
  if panel then
    ApplyPosition()
  end
end
