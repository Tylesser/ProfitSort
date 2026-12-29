local _, ns = ...
local L = ns.L

-- The leveling route window ("cheapest way to skill X", Route.lua's R.Plan): a tab per profession you have, your
-- skill, a target (25 points up or the cap by default), the steps with their skill range and cost, the total, and a
-- button that puts the reagents on the Auctionator shopping list. Opened from the map button in the profit panel's
-- title bar and /psort route. Alt + drag scales it (T.Scalable), the controller reaches it (gamepad mode).
local RW = {}
ns.RouteWindow = RW

local ROWS, ROW_HEIGHT = 14, 20
local WIDTH, HEIGHT = 470, 470
local LIST_Y = -110
local COLUMNS = { name = 260, skill = 70, cost = 86 }

local frame, scroll, totalText, hintText, skillText, targetBox, shopButton
local rows, tabs = {}, {}
local plan
local line -- the profession shown

local COLORS = {
  optimal = { 1, 0.5, 0.25 }, medium = { 1, 1, 0 }, easy = { 0.25, 0.75, 0.25 }, trivial = { 0.5, 0.5, 0.5 },
}

local function Hide()
  GameTooltip:Hide()
end

local function Profession()
  for _, prof in ipairs(ns.Route.Professions()) do
    if prof.line == line then
      return prof
    end
  end
  return nil
end

-- The saved target (25 points up or the cap by default), never past the profession's cap.
local function Target(prof)
  local saved = ProfitSortDB.routeTarget and ProfitSortDB.routeTarget[prof.line]
  local target = (saved and saved > prof.skill) and saved or ns.Route.DefaultTarget(prof.skill, prof.max)
  if prof.max > prof.skill then
    target = math.min(target, prof.max)
  end
  return target
end

local function RowOnEnter(self)
  local step = self.step
  if not step then
    return
  end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetText(step.name, 1, 1, 1)
  GameTooltip:AddLine(L["Skill %d to %d: about %d crafts"]:format(step.from, step.to, step.crafts), 1, 0.82, 0)
  if step.trainer then
    local recipe = ns.Route.Recipe(step.spellID)
    if step.train then
      GameTooltip:AddLine(L["Learn it at a trainer (skill %d) for %s."]:format(recipe.learn or 0,
        ns.FormatMoney(step.train, true)), 0.4, 0.73, 1, true)
    else
      GameTooltip:AddLine(L["Learn it at a trainer (skill %d)."]:format(recipe.learn or 0), 0.4, 0.73, 1, true)
    end
  end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine(L["Reagents"], 1, 0.82, 0)
  for _, reagent in ipairs(step.entry.reagents) do
    local name = ns.ItemName(reagent.chosenItemID or reagent.itemID) or ("item:" .. tostring(reagent.itemID))
    local price = reagent.unitPrice and ns.FormatMoney(reagent.unitPrice * reagent.count * step.crafts)
      or ("|cffff5050" .. L["no price"] .. "|r")
    GameTooltip:AddDoubleLine(("%dx %s"):format(reagent.count * step.crafts, name), price, 1, 1, 1, 1, 1, 1)
  end
  if step.missing then
    GameTooltip:AddLine(L["Some reagents have no price, so the cost is too low"], 1, 0.5, 0)
  end
  GameTooltip:Show()
end

local function UpdateRows()
  local steps = plan and plan.steps or {}
  FauxScrollFrame_Update(scroll, #steps, ROWS, ROW_HEIGHT)
  local offset = FauxScrollFrame_GetOffset(scroll)
  for i, row in ipairs(rows) do
    local step = steps[offset + i]
    row.step = step
    if step then
      row.icon:SetTexture(step.icon)
      local color = COLORS[step.color] or COLORS.trivial
      local name = L["%d x %s"]:format(step.crafts, step.name)
      if step.trainer then
        name = name .. " |cff66bbff" .. L["(trainer)"] .. "|r"
      end
      row.name:SetText(name)
      row.name:SetTextColor(color[1], color[2], color[3])
      row.skill:SetText(("%d-%d"):format(step.from, step.to))
      row.cost:SetText("~" .. ns.FormatMoney(step.cost + (step.train or 0)) .. (step.missing and "|cffff8000*|r" or ""))
      row:Show()
    else
      row:Hide()
    end
  end
end

local function UpdateTabs()
  local professions = ns.Route.Professions()
  for i, tab in ipairs(tabs) do
    local prof = professions[i]
    tab.prof = prof
    if prof then
      tab:SetText(prof.name or "?")
      tab:SetWidth(math.ceil(tab.label:GetStringWidth()) + 20)
      local color = prof.line == line and ns.T.GOLD or { 0.82, 0.82, 0.82 }
      tab.label:SetTextColor(color[1], color[2], color[3])
      if prof.line == line then
        tab:LockHighlight()
      else
        tab:UnlockHighlight()
      end
      tab:Show()
    else
      tab:Hide()
    end
  end
  return professions
end

local function Draw()
  local professions = ns.Route.Professions()
  if not Profession() then
    line = ns.Route.OpenLine() or (professions[1] and professions[1].line)
    if line and not Profession() then
      line = professions[1] and professions[1].line
    end
  end
  UpdateTabs()
  local prof = Profession()
  if not prof then
    plan = nil
    skillText:SetText("")
    totalText:SetText(L["None of your professions has recipes to level with."])
    hintText:SetText("")
    shopButton:Disable()
    UpdateRows()
    return
  end
  local target = Target(prof)
  skillText:SetText(L["Skill %d, target"]:format(prof.skill))
  if not targetBox:HasFocus() then
    targetBox:SetText(tostring(target))
  end
  if prof.max > 0 and prof.skill >= prof.max then
    -- at the rank's cap no recipe gives a point: the next rank comes from a trainer
    plan = nil
    totalText:SetText("")
    hintText:SetText("|cffff8000" .. L["Skill %d is this rank's cap: learn the next rank at a trainer first."]:format(prof.max) .. "|r")
    shopButton:Disable()
    UpdateRows()
    return
  end
  plan = ns.Route.Plan(prof.line, prof.skill, target)
  local total = L["Total about %s"]:format(ns.FormatMoney(plan.total, true))
  if plan.train > 0 then
    total = total .. "  |cff66bbff" .. L["(training %s)"]:format(ns.FormatMoney(plan.train, true)) .. "|r"
  end
  totalText:SetText(total)
  local hint
  if plan.gap then
    hint = "|cffff8000" .. L["No recipe you know or can learn at a trainer gives points from skill %d."]:format(plan.gap) .. "|r"
  elseif not plan.known then
    hint = "|cffff8000" .. L["Open this profession's window once so the route knows your recipes."] .. "|r"
  else
    hint = L["Skill-up chances are estimates: certain while orange, then falling to nothing at grey."]
  end
  hintText:SetText(hint)
  shopButton:SetEnabled(#plan.steps > 0)
  UpdateRows()
end

function RW.Refresh()
  if not (frame and frame:IsShown()) then
    return
  end
  local started = ns.Rescan.Start()
  Draw()
  ns.Rescan.Done(started)
end

local function ApplyTarget(box)
  local prof = Profession()
  local value = tonumber(box:GetText() or "")
  if prof then
    -- an empty box (or no number) goes back to the default target
    ProfitSortDB.routeTarget = ProfitSortDB.routeTarget or {}
    ProfitSortDB.routeTarget[prof.line] = (value and math.floor(value) > prof.skill) and math.floor(value) or nil
  end
  box:ClearFocus()
  RW.Refresh()
end

local function Create()
  frame = CreateFrame("Frame", "ProfitSortRouteWindow", UIParent)
  frame:SetSize(WIDTH, HEIGHT)
  frame:SetPoint("CENTER")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    self:SetUserPlaced(false)
    local point, _, relativePoint, x, y = self:GetPoint(1)
    ProfitSortDB.routePosition = { point, relativePoint, x, y }
  end)
  frame:SetScript("OnShow", RW.Refresh)
  frame:Hide()
  table.insert(UISpecialFrames, "ProfitSortRouteWindow") -- Escape closes it
  local pos = ProfitSortDB.routePosition
  if pos then
    frame:ClearAllPoints()
    frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
  end
  ns.T.Scalable(frame, "route", ProfitSortDB.panelScale)

  ns.T.Stone(frame)
  local titleBar = ns.T.TitleBar(frame, L["Leveling route"])
  local close = ns.T.CloseButton(titleBar)
  close:SetPoint("RIGHT", -4, 0)
  close:SetScript("OnClick", function()
    frame:Hide()
  end)

  for i = 1, 4 do
    local tab = ns.T.Button(frame, 80, 18, "")
    tab:SetScript("OnClick", function(self)
      if self.prof then
        line = self.prof.line
        RW.Refresh()
      end
    end)
    if i == 1 then
      tab:SetPoint("TOPLEFT", 12, -39)
    else
      tab:SetPoint("LEFT", tabs[i - 1], "RIGHT", 4, 0)
    end
    tabs[i] = tab
  end

  skillText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  skillText:SetPoint("TOPLEFT", 14, -68)
  targetBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
  targetBox:SetSize(44, 18)
  targetBox:SetAutoFocus(false)
  targetBox:SetNumeric(true)
  targetBox:SetMaxLetters(4)
  ns.T.EditBox(targetBox)
  targetBox:SetPoint("LEFT", skillText, "RIGHT", 10, 0)
  targetBox:SetScript("OnEnterPressed", ApplyTarget)
  targetBox:SetScript("OnEscapePressed", function(self)
    self:ClearFocus()
    RW.Refresh()
  end)
  targetBox:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L["Target skill"], 1, 0.82, 0)
    GameTooltip:AddLine(L["Type the skill you want to reach, then press Enter. Empty: 25 points up, at most the cap."], 1, 1, 1, true)
    GameTooltip:Show()
  end)
  targetBox:SetScript("OnLeave", Hide)

  local headerY = LIST_Y + 18
  local function Header(text, x, width, justify)
    local header = frame:CreateFontString(nil, "OVERLAY")
    ns.T.Font(header, 10, ns.T.MUTED)
    header:SetPoint("TOPLEFT", x, headerY)
    header:SetWidth(width)
    header:SetJustifyH(justify)
    header:SetText(text)
  end
  Header(L["Recipe"], 32, COLUMNS.name - 20, "LEFT")
  Header(L["Skill"], 12 + COLUMNS.name + 4, COLUMNS.skill, "RIGHT")
  Header(L["Cost"], 12 + COLUMNS.name + COLUMNS.skill + 8, COLUMNS.cost, "RIGHT")
  local divider = frame:CreateTexture(nil, "ARTWORK")
  divider:SetColorTexture(ns.T.BRONZE[1], ns.T.BRONZE[2], ns.T.BRONZE[3], 0.8)
  divider:SetHeight(1)
  divider:SetPoint("TOPLEFT", 12, LIST_Y + 1)
  divider:SetWidth(WIDTH - 46)

  scroll = CreateFrame("ScrollFrame", "ProfitSortRouteScroll", frame, "FauxScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 12, LIST_Y)
  scroll:SetSize(WIDTH - 46, ROWS * ROW_HEIGHT)
  scroll:SetScript("OnVerticalScroll", function(self, offset)
    FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, UpdateRows)
  end)
  for i = 1, ROWS do
    local row = CreateFrame("Button", nil, frame)
    row:SetSize(WIDTH - 46, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 12, LIST_Y - (i - 1) * ROW_HEIGHT)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", 0, 0)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", 20, 0)
    row.name:SetWidth(COLUMNS.name - 20)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.skill = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.skill:SetPoint("LEFT", COLUMNS.name + 4, 0)
    row.skill:SetWidth(COLUMNS.skill)
    row.skill:SetJustifyH("RIGHT")
    row.cost = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.cost:SetPoint("LEFT", COLUMNS.name + COLUMNS.skill + 8, 0)
    row.cost:SetWidth(COLUMNS.cost)
    row.cost:SetJustifyH("RIGHT")
    row:SetScript("OnEnter", RowOnEnter)
    row:SetScript("OnLeave", Hide)
    rows[i] = row
  end

  totalText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  totalText:SetPoint("BOTTOMLEFT", 14, 44)
  totalText:SetJustifyH("LEFT")
  hintText = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  hintText:SetPoint("BOTTOMLEFT", 14, 16)
  hintText:SetWidth(WIDTH - 170)
  hintText:SetJustifyH("LEFT")

  shopButton = ns.T.Button(frame, 130, 22, L["Shopping list"])
  shopButton:SetPoint("BOTTOMRIGHT", -12, 12)
  shopButton:SetScript("OnClick", function()
    ns.Route.Shop(plan)
  end)
  shopButton:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(L["Auctionator shopping list"], 1, 0.82, 0)
    GameTooltip:AddLine(L["Queues every craft of the route and makes the list '%s' with the reagents you still need."]:format(ns.SHOPPING_LIST_NAME), 1, 1, 1, true)
    GameTooltip:Show()
  end)
  shopButton:SetScript("OnLeave", Hide)
end

-- Only on WoW Forever (its recipe data); elsewhere a chat line says so.
local function Available()
  if ns.Route.Available() then
    return true
  end
  print(ns.PREFIX .. L["the leveling route needs WoW Forever (its recipe data is Forever's)."])
  return false
end

function RW.Toggle()
  if not Available() then
    return
  end
  if not frame then
    Create()
  end
  frame:SetShown(not frame:IsShown())
end

function RW.Show()
  if not Available() then
    return
  end
  if not frame then
    Create()
  end
  frame:Show()
  RW.Refresh()
end

-- The plan shown (nil at a rank's cap or without a profession), and typing a target in the box (an empty one = the
-- default): for /commands and tests.
function RW.Plan()
  return plan
end

function RW.SetTarget(text)
  if targetBox then
    targetBox:SetText(text or "")
    ApplyTarget(targetBox)
  end
end

function RW.IsShown()
  return frame ~= nil and frame:IsShown()
end
