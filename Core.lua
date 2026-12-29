local addonName, ns = ...

ns.CALLER_ID = addonName
-- The auction house keeps 5% of every sale; Auctionator uses the same factor.
ns.AH_CUT = 0.95

ns.defaults = {
  sortKey = "profit",
  ascending = false,
  craftableOnly = false,
  hideUnpriced = false,
  raidOnly = false, -- only recipes that make raid supplies (ns.RAID_ITEMS)
  minProfitOn = false, -- hide recipes that earn less than minProfit per craft (and every loss)
  minProfit = 0, -- copper
  ownedFree = false,
  queue = {},
  vendorFlips = true,
  shown = true,
  position = nil,
  craftReagents = true, -- make or buy: craft a reagent when that is cheaper
  itemTooltips = true, -- profit line in the tooltips of items you can craft
  ownedAlts = false, -- Owned free also counts your other characters' reagents (Syndicator)
  tab = "recipes", -- the panel's open tab: "recipes" or a material kind (Materials.lua: herb, ore, cloth)
  materialSort = "value", -- the material tabs' sort column
  materialAscending = false,
  materialsOwnedOnly = false, -- the material tabs list only items you own
  -- materialsPosition: where the panel stands when opened without a profession window (/psort)
  -- materialIDs = { build, done, [subclass] = { itemID, ... } }: the game's item list, read once per build
  cooldownNote = true, -- a chat line when a crafting cooldown of this character is ready (Cooldowns.lua)
  -- cooldowns = { ["Name-Realm"] = { name, class, recipes = { [recipe name] = { readyAt, prof, icon, charges,
  --   maxCharges, told } } } }: crafting cooldowns seen in the profession window, account-wide (Cooldowns.lua)
  cooldowns = {},
  vendorMode = false, -- value = what the product sells for at a vendor (the game's sell price) instead of the AH
  rowTags = true, -- a "+12g" profit tag on each recipe row of the profession window (RowTags.lua)
  trainerProfit = true, -- profit and payback on a profession trainer's recipes (Trainer.lua)
  disenchant = true, -- what a crafted item is worth disenchanted, a mark when that is more than it sells for
  -- trainerSpells = { [recipe spell ID] = { rank, cost } }: what trainers the player opened ask (Trainer.lua)
  -- routeTarget: the leveling route's last target skill (RouteWindow.lua); routeQueued = { [recipe name] = crafts }:
  -- what the route put on the craft queue (Route.lua R.Shop)
}

-- Raid supplies (2026-12-10, Forever's first raids opened 2026-12-09): what the Raid filter keeps, by the crafted
-- item's ID (never its name). 1 = a raid consumable: flasks, elixirs, protection and other combat potions, food
-- that makes you well fed, weapon stones and oils, armor kits, bombs, bandages; 2 = gear with fire resistance
-- (Onyxia's Lair is a fire fight). Built from the game's own item tables for Forever (wago.tools, product wowf,
-- build 1.60.1.71346: Item, ItemSparse fire resistance stat 51, buff foods by their spell's "well fed" text).
-- Items no profession makes are listed too: they just never show up.
ns.RAID_ITEMS = {
  [3387]=1, [3928]=1, [5634]=1, [6048]=1, [6049]=1, [6050]=1, [6051]=1, [6052]=1, [6373]=1, [6887]=1, [9030]=1,
  [9088]=1, [9155]=1, [9179]=1, [9187]=1, [9206]=1, [9224]=1, [9264]=1, [10646]=1, [12212]=1, [12218]=1, [12404]=1,
  [12643]=1, [13442]=1, [13443]=1, [13444]=1, [13445]=1, [13446]=1, [13452]=1, [13453]=1, [13454]=1, [13455]=1,
  [13456]=1, [13457]=1, [13458]=1, [13459]=1, [13460]=1, [13461]=1, [13462]=1, [13506]=1, [13510]=1, [13511]=1,
  [13512]=1, [13513]=1, [13927]=1, [13928]=1, [13929]=1, [13931]=1, [13932]=1, [13933]=1, [13934]=1, [13935]=1,
  [14529]=1, [14530]=1, [15564]=1, [15993]=1, [16005]=1, [16040]=1, [16766]=1, [16971]=1, [17222]=1, [17708]=1,
  [18045]=1, [18251]=1, [18253]=1, [18254]=1, [18262]=1, [18641]=1, [20002]=1, [20004]=1, [20007]=1, [20008]=1,
  [20452]=1, [20746]=1, [20747]=1, [20748]=1, [20749]=1, [20750]=1, [21023]=1, [21217]=1, [21546]=1, [23122]=1,
  [23123]=1, [232433]=1, [238637]=1, [238638]=1, [238639]=1, [238641]=1, [238642]=1, [246948]=1, [249869]=1,
  [249870]=1, [249875]=1, [249876]=1, [250065]=1, [250066]=1, [250067]=1, [250068]=1, [250069]=1, [250070]=1,
  [250071]=1, [250072]=1, [250075]=1, [250076]=1, [250081]=1, [250327]=1, [250328]=1, [250329]=1, [250332]=1,
  [250333]=1, [250334]=1, [250335]=1, [250336]=1, [250337]=1, [250338]=1, [250341]=1, [250343]=1, [250346]=1,
  [250347]=1, [250348]=1, [250349]=1, [250350]=1, [250351]=1, [250354]=1, [250935]=1, [250936]=1, [250937]=1,
  [250940]=1, [250941]=1, [250942]=1, [250943]=1, [250948]=1, [250949]=1, [250950]=1, [250951]=1, [250953]=1,
  [250954]=1, [250955]=1, [252462]=1, [252463]=1, [252487]=1, [252488]=1, [260816]=1, [260817]=1, [260818]=1,
  [274273]=1, [274274]=1, [274275]=1, [274276]=1, [279258]=1, [286152]=1, [287973]=1, [287974]=1, [287980]=1,
  -- gear with fire resistance
  [4790]=2, [4797]=2, [4836]=2, [7056]=2, [8348]=2, [8367]=2, [10500]=2, [10543]=2, [10778]=2, [11604]=2, [11605]=2,
  [11606]=2, [12405]=2, [12406]=2, [12408]=2, [12409]=2, [12410]=2, [12414]=2, [12610]=2, [12611]=2, [12612]=2,
  [12613]=2, [12614]=2, [12631]=2, [13371]=2, [14128]=2, [14130]=2, [14132]=2, [14134]=2, [15047]=2, [15050]=2,
  [15051]=2, [15052]=2, [15053]=2, [15054]=2, [15069]=2, [15071]=2, [15138]=2, [15141]=2, [15857]=2, [16309]=2,
  [16979]=2, [16980]=2, [16982]=2, [16983]=2, [16984]=2, [16988]=2, [16989]=2, [16992]=2, [16993]=2, [17013]=2,
  [17014]=2, [17015]=2, [17016]=2, [17111]=2, [17182]=2, [17523]=2, [17782]=2, [17783]=2, [18263]=2, [18398]=2,
  [18399]=2, [18403]=2, [18404]=2, [18406]=2, [18509]=2, [18638]=2, [19019]=2, [19148]=2, [19149]=2, [19156]=2,
  [19157]=2, [19162]=2, [19163]=2, [19164]=2, [19165]=2, [19167]=2, [19170]=2, [20039]=2, [21527]=2, [23042]=2,
  [249469]=2, [249470]=2, [249473]=2, [275347]=2, [276337]=2, [289294]=2, [289295]=2,
}

-- 1 (raid consumable), 2 (fire resistance gear) or nil for an item ID.
function ns.RaidKind(itemID)
  return itemID and ns.RAID_ITEMS[itemID] or nil
end

-- ProfitSortCharDB (per character): products = { [itemID] = { profit, cost, value, recipe, time } },
-- the last scanned profit of each item you can craft (Tooltip.lua).
ns.charDefaults = {
  products = {},
  known = {}, -- [profession skill line] = { [recipe spell ID] = true }: the recipes this character knows (Route.lua)
}

-- Auctionator public API (Auctionator.API.v1). Only the documented, stable
-- functions are used so Auctionator updates don't break this addon.
local function CallAuctionator(fnName, ...)
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  local fn = api and api[fnName]
  if not fn then
    return nil
  end
  local ok, result = pcall(fn, ns.CALLER_ID, ...)
  if ok then
    return result
  end
  return nil
end
ns.CallAuctionator = CallAuctionator

-- Prefer the full item link (handles item level / suffix variants) and fall
-- back to the bare itemID.
local function Lookup(linkFn, idFn, link, itemID)
  local value
  if link then
    value = CallAuctionator(linkFn, link)
  end
  if value == nil and itemID then
    value = CallAuctionator(idFn, itemID)
  end
  return value
end

function ns.GetAuctionPrice(link, itemID)
  return Lookup("GetAuctionPriceByItemLink", "GetAuctionPriceByItemID", link, itemID)
end

function ns.GetVendorPrice(link, itemID)
  return Lookup("GetVendorPriceByItemLink", "GetVendorPriceByItemID", link, itemID)
end

function ns.GetAuctionAge(link, itemID)
  return Lookup("GetAuctionAgeByItemLink", "GetAuctionAgeByItemID", link, itemID)
end

-- "1g 50s", "75s", "2.5g", "30c" -> copper. A number without g, s or c is silver. nil when the text isn't money.
function ns.ParseMoney(text)
  text = tostring(text or ""):lower():gsub(",", ".")
  if not text:find("%d") then
    return text:match("^%s*$") and 0 or nil
  end
  local total, bare = 0, 0
  local rest = text:gsub("(%d*%.?%d+)%s*([gsc]?)", function(number, unit)
    local factor = unit == "g" and 10000 or unit == "c" and 1 or 100
    if unit == "" then
      bare = bare + 1
    end
    total = total + tonumber(number) * factor
    return ""
  end)
  if bare > 1 or rest:find("%S") then
    return nil
  end
  return math.floor(total + 0.5)
end

-- A number the addon may read (not a secret value), else nil.
function ns.Number(value)
  if type(value) ~= "number" or (issecretvalue and issecretvalue(value)) then
    return nil
  end
  return value
end

function ns.ItemIDFromLink(link)
  if not link then
    return nil
  end
  return tonumber(link:match("item:(%d+)"))
end

function ns.ItemLinkOrNil(link)
  if type(link) == "string" and link:find("|Hitem:", 1, true) then
    return link
  end
  return nil
end

-- Rescans without a freeze (2026-12-29, a CurseForge player's "causing my game to complete seize sometimes"): a
-- rescan reads and prices every recipe, which asks the game for items it hasn't loaded; every answer
-- (GET_ITEM_INFO_RECEIVED) used to start the next rescan, without end when an item never loads.
--  * R.ItemLoaded: only an item the list waits for (R.Want, ns.ItemName, R.Ask), once per opening, never a failed one;
--  * R.Delay: after a pass of c seconds the next automatic one waits SHARE x c (at least the caller's time, at
--    most MAX), so rescans never take more than a small share of the time. The player's clicks refresh at once.
local R = {}
ns.Rescan = R
R.SHARE, R.MAX = 10, 10

local wanted, heard, asked = {}, {}, {} -- [itemID] = true, since the list was opened
local wantAny = false
local Clock = GetTimePreciseSec or GetTime
local free = 0 -- when the next automatic pass may run

function R.Start()
  return Clock()
end

function R.Done(started)
  local now = Clock()
  free = math.max(free, now + math.min(R.MAX, math.max(0, now - started) * R.SHARE))
end

function R.Delay(atLeast)
  return math.max(atLeast, math.min(R.MAX, free - Clock()))
end

-- The items a scan's prices and names come from. A classic window gives no ID at all for an item it hasn't loaded
-- (knowsIDs false): then any item may be the one.
function R.Want(entries, knowsIDs)
  wantAny = false
  for _, entry in ipairs(entries) do
    if entry.itemID then
      wanted[entry.itemID] = true
    elseif not knowsIDs then
      wantAny = true
    end
    for _, reagent in ipairs(entry.reagents or {}) do
      if reagent.itemID then
        wanted[reagent.itemID] = true
      elseif not knowsIDs then
        wantAny = true
      end
      for _, itemID in ipairs(reagent.alternatives or {}) do
        wanted[itemID] = true
      end
    end
  end
end

-- GET_ITEM_INFO_RECEIVED: whether the list has to be read again for this item.
function R.ItemLoaded(itemID, success)
  if success == false or not itemID or heard[itemID] or not (wantAny or wanted[itemID]) then
    return false
  end
  heard[itemID] = true
  return true
end

-- Ask the game to load an item, once per opening.
function R.Ask(itemID)
  wanted[itemID] = true
  if not asked[itemID] and C_Item and C_Item.RequestLoadItemDataByID then
    asked[itemID] = true
    C_Item.RequestLoadItemDataByID(itemID)
  end
end

-- The window was closed (or the list opened on its own): start over.
function R.Forget()
  wanted, heard, asked = {}, {}, {}
  wantAny, free = false, 0
end

function ns.ItemName(itemID)
  if not itemID then
    return nil
  end
  if C_Item and C_Item.GetItemNameByID then
    local name = C_Item.GetItemNameByID(itemID)
    if name then
      return name
    end
  end
  local name = GetItemInfo and (GetItemInfo(itemID)) or nil
  if not name then
    wanted[itemID] = true -- the list shows it once the game has it
  end
  return name
end

-- Crafted items the game never lets you disenchant (ITEM_FLAG_NO_DISENCHANT in the game's item table, wago.tools
-- product wowf, build 1.60.1.71542, crossed with RecipeData.lua's items): the magic wands and Forever's own. Auctionator
-- gives them a value all the same.
ns.NO_DISENCHANT = {
  [11287] = true, [11288] = true, [11289] = true, [217287] = true, [249144] = true, [249232] = true, [249234] = true,
  [249237] = true, [249385] = true,
}

-- What disenchanting one of the item gives on average (copper, after the auction house cut), or nil: Auctionator's
-- public API, its own chances times its prices of the materials. Materials without a price count as nothing (0 = none
-- has one), so it is never too high.
function ns.DisenchantValue(link, itemID)
  if (ProfitSortDB and ProfitSortDB.disenchant == false) or not (link or itemID) or ns.NO_DISENCHANT[itemID or 0] then
    return nil
  end
  local value = ns.Number(Lookup("GetDisenchantPriceByItemLink", "GetDisenchantPriceByItemID", link, itemID))
  return value and value > 0 and math.floor(value * ns.AH_CUT) or nil
end

-- What a vendor pays for one of the item (the game's own sell price, GetItemInfo's 11th value), or nil when the
-- item isn't loaded yet or can't be sold.
local function Eleventh(ok, ...)
  if ok then
    return (select(11, ...))
  end
  return nil
end

function ns.SellPrice(itemID)
  local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  if not (itemID and getInfo) then
    return nil
  end
  local price = ns.Number(Eleventh(pcall(getInfo, itemID)))
  return price and price > 0 and price or nil
end

-- The cheaper of a known vendor price and the auction price. Some vendors sell
-- reagents far above the auction house (WoW Forever's Black Market), so a
-- vendor price alone must not win.
function ns.GetReagentUnitPrice(link, itemID)
  local vendor = ns.GetVendorPrice(link, itemID)
  local auction = ns.GetAuctionPrice(link, itemID)
  if vendor and (not auction or vendor <= auction) then
    return vendor, "vendor"
  end
  if auction then
    return auction, "auction"
  end
  return nil, "missing"
end

local GetItemCount = (C_Item and C_Item.GetItemCount) or GetItemCount

-- Your other characters ------------------------------------------------------------------------------------
-- Only through Syndicator's public API (Syndicator.API), never its saved data: characters on this connected
-- realm and faction (the ones you can mail), their bags, bank and mailbox. The current character is left out
-- (GetItemCount counts it). Cached for a few seconds: a refresh asks for every reagent of every recipe.
local altCache, altCacheTime = {}, 0

function ns.SyndicatorReady()
  local api = Syndicator and Syndicator.API
  if not (api and api.GetInventoryInfoByItemID) then
    return false
  end
  if api.IsReady then
    local ok, ready = pcall(api.IsReady)
    return ok and ready and true or false
  end
  return true
end

-- How many of an item your other characters have, and { { name = "Alt", count = n }, ... } most first.
function ns.AltOwned(itemID)
  if not itemID or not ns.SyndicatorReady() then
    return 0, {}
  end
  local now = GetTime and GetTime() or 0
  if now - altCacheTime > 5 then
    altCache, altCacheTime = {}, now
  end
  local cached = altCache[itemID]
  if cached then
    return cached.total, cached.list
  end
  local api = Syndicator.API
  local total, list = 0, {}
  local ok, info = pcall(api.GetInventoryInfoByItemID, itemID, true, true)
  local currentOk, current = pcall(api.GetCurrentCharacter or function() return nil end)
  current = currentOk and current or nil
  if ok and type(info) == "table" then
    for _, char in ipairs(info.characters or {}) do
      local name = char.character
      if type(name) == "string" then
        local realm = char.realmNormalized
        local full = (realm and realm ~= "") and (name .. "-" .. realm) or name
        local count = (char.bags or 0) + (char.bank or 0) + (char.mail or 0)
        if full ~= current and count > 0 then
          total = total + count
          table.insert(list, {name = name, count = count})
        end
      end
    end
  end
  table.sort(list, function(a, b)
    if a.count ~= b.count then
      return a.count > b.count
    end
    return a.name < b.name
  end)
  altCache[itemID] = {total = total, list = list}
  return total, list
end

-- "Ann 5, Bob 2" for a reagent's list of characters (at most four, then "...").
function ns.AltText(list)
  local parts = {}
  for index, char in ipairs(list or {}) do
    if index > 4 then
      table.insert(parts, "...")
      break
    end
    table.insert(parts, char.name .. " " .. char.count)
  end
  return table.concat(parts, ", ")
end

-- How many of a reagent you have in your bags and bank (any of its qualities); with alts, also on your other
-- characters (the second value lists them).
local function OwnedCount(reagent, alts)
  local itemIDs = reagent.alternatives or {reagent.itemID}
  local total, where = 0, nil
  for _, itemID in ipairs(itemIDs) do
    if itemID then
      total = total + (GetItemCount(itemID, true) or 0)
      if alts then
        local count, list = ns.AltOwned(itemID)
        if count > 0 then
          total = total + count
          where = where or {}
          for _, char in ipairs(list) do
            table.insert(where, char)
          end
        end
      end
    end
  end
  return total, where
end

-- Estimated chance of a skill point by recipe colour. The game uses
-- (gray - skill) / (gray - yellow): 100% while orange, falling from 100% to
-- 50% through yellow and from 50% to 0% through green, so yellow and green
-- use the middle of their range.
ns.SKILL_CHANCE = {
  optimal = 1,
  medium = 0.75,
  easy = 0.25,
  trivial = 0,
}

function ns.OwnedCount(itemID)
  if not itemID then
    return 0
  end
  return GetItemCount(itemID, true) or 0
end

-- Make or buy -------------------------------------------------------------------
-- A reagent that another recipe of the same scan makes (its product item ID is the
-- reagent's item ID) can be crafted instead of bought. Its craft cost is that
-- recipe's cost / average amount made, where the recipe's own reagents are again
-- bought or crafted, whichever is cheaper. Sub-recipes always use market prices
-- (Owned free only applies to the recipe being evaluated).
ns.MAX_CRAFT_DEPTH = 3 -- crafts nested inside each other, counted from the recipe's own reagents

-- Recipes of one scan by the item they make. Pass the result to ns.Evaluate.
function ns.BuildCraftIndex(entries)
  local index = {byItem = {}, buyPrices = {}}
  for _, entry in ipairs(entries) do
    if entry.itemID and entry.numMade and entry.numMade > 0 and entry.reagents and #entry.reagents > 0 then
      local list = index.byItem[entry.itemID]
      if not list then
        list = {}
        index.byItem[entry.itemID] = list
      end
      table.insert(list, entry)
    end
  end
  return index
end

-- Unit buy price (the cheaper of vendor and AH), remembered for the rest of the scan.
local function BuyPrice(index, itemID)
  local cached = index.buyPrices[itemID]
  if cached == nil then
    cached = ns.GetReagentUnitPrice(nil, itemID) or false
    index.buyPrices[itemID] = cached
  end
  return cached or nil
end

local CraftUnitCost

-- Cheapest unit price of a reagent slot (any of its qualities), bought or crafted.
local function SlotUnitCost(index, reagent, depth, visiting)
  local best
  for _, itemID in ipairs(reagent.alternatives or {reagent.itemID}) do
    local unit = BuyPrice(index, itemID)
    local craft = CraftUnitCost(index, itemID, depth, visiting)
    if craft and (unit == nil or craft < unit) then
      unit = craft
    end
    if unit and (best == nil or unit < best) then
      best = unit
    end
  end
  return best
end

-- Cheapest cost of making one of itemID with a recipe from the index, and that
-- recipe. nil when no recipe makes it, a reagent has no price, the depth limit
-- is reached or the item is already being crafted further up (a cycle).
function CraftUnitCost(index, itemID, depth, visiting)
  if not itemID or depth > ns.MAX_CRAFT_DEPTH or visiting[itemID] then
    return nil
  end
  local recipes = index.byItem[itemID]
  if not recipes then
    return nil
  end
  visiting[itemID] = true
  local best, bestRecipe
  for _, recipe in ipairs(recipes) do
    local cost = 0
    for _, reagent in ipairs(recipe.reagents) do
      local unit = SlotUnitCost(index, reagent, depth + 1, visiting)
      if not unit then
        cost = nil
        break
      end
      cost = cost + unit * reagent.count
    end
    if cost then
      local unitCost = cost / recipe.numMade
      if best == nil or unitCost < best then
        best, bestRecipe = unitCost, recipe
      end
    end
  end
  visiting[itemID] = nil
  return best, bestRecipe
end

-- For tests and tooltips: the craft cost of one item, as at the first level.
function ns.CraftUnitCost(index, itemID, depth)
  return CraftUnitCost(index, itemID, depth or 1, {})
end

-- Fills in cost/value/profit/margin on a recipe entry produced by a provider.
-- With ownedFree, reagents you already own cost nothing; only the part of a
-- reagent you would still have to buy is counted.
-- With crafts (from ns.BuildCraftIndex), a reagent that is cheaper to craft than
-- to buy uses its craft cost (source "craft"). Without it, nothing is crafted.
-- entry.fullCost is the cost without Owned free (fullCostMissing: a reagent had no price).
function ns.Evaluate(entry, ownedFree, crafts)
  local cost, fullCost, missing, fullMissing = 0, 0, false, false
  local visiting
  if crafts then
    visiting = {}
    if entry.itemID then
      visiting[entry.itemID] = true
    end
  end

  for _, reagent in ipairs(entry.reagents) do
    local unit, source = ns.GetReagentUnitPrice(reagent.link, reagent.itemID)
    local chosenID = reagent.itemID
    -- Reagents that come in several qualities: use the cheapest one.
    if reagent.alternatives then
      for _, altID in ipairs(reagent.alternatives) do
        local altUnit, altSource = ns.GetReagentUnitPrice(nil, altID)
        if altUnit and (unit == nil or altUnit < unit) then
          unit, source, chosenID = altUnit, altSource, altID
        end
      end
    end

    reagent.buyPrice, reagent.craftPrice, reagent.craftRecipe, reagent.craftEntry = unit, nil, nil, nil
    if crafts then
      local craftID
      for _, itemID in ipairs(reagent.alternatives or {reagent.itemID}) do
        local craftUnit, recipe = CraftUnitCost(crafts, itemID, 1, visiting)
        if craftUnit and (reagent.craftPrice == nil or craftUnit < reagent.craftPrice) then
          -- craftEntry: the recipe that makes it, for the shopping list (Shopping.lua expands it)
          reagent.craftPrice, reagent.craftRecipe, reagent.craftEntry, craftID = craftUnit, recipe.name, recipe, itemID
        end
      end
      if reagent.craftPrice and (unit == nil or reagent.craftPrice < unit) then
        unit, source, chosenID = reagent.craftPrice, "craft", craftID
      end
    end
    reagent.unitPrice, reagent.source, reagent.chosenItemID = unit, source, chosenID

    local toBuy = reagent.count
    reagent.owned, reagent.ownedAlts = nil, nil
    if ownedFree then
      reagent.owned, reagent.ownedAlts = OwnedCount(reagent, ProfitSortDB and ProfitSortDB.ownedAlts)
      toBuy = math.max(0, reagent.count - reagent.owned)
    end
    reagent.toBuy = toBuy

    if unit then
      fullCost = fullCost + unit * reagent.count
    elseif reagent.count > 0 then
      fullMissing = true
    end
    if toBuy > 0 then
      if unit then
        cost = cost + unit * toBuy
      else
        missing = true
      end
    end
  end

  entry.cost = cost
  entry.fullCost = fullCost
  entry.missingReagents = missing
  entry.fullCostMissing = fullMissing
  entry.ownedFree = ownedFree and true or false

  local chance = entry.difficulty and ns.SKILL_CHANCE[entry.difficulty]
  entry.skillChance = chance
  if chance and chance > 0 then
    entry.skillCost = cost / (chance * (entry.skillUps or 1))
  else
    entry.skillCost = nil
  end

  local unitAH
  if entry.link or entry.itemID then
    unitAH = ns.GetAuctionPrice(entry.link, entry.itemID)
  end
  entry.unitAH = unitAH

  -- Vendor mode: the value is what a vendor pays for what one craft makes (no AH cut, no Auctionator needed)
  entry.valueSource = ns.VendorMode() and "vendor" or "auction"
  entry.unitSell = nil
  if entry.valueSource == "vendor" then
    entry.unitSell = ns.SellPrice(entry.itemID)
    entry.age = nil
    entry.value = entry.unitSell and math.floor(entry.unitSell * entry.numMade) or nil
  elseif unitAH then
    entry.age = ns.GetAuctionAge(entry.link, entry.itemID)
    entry.value = math.floor(unitAH * entry.numMade * ns.AH_CUT)
  else
    entry.age, entry.value = nil, nil
  end
  if entry.value then
    entry.profit = entry.value - cost
    entry.margin = cost > 0 and entry.profit / cost or nil
  else
    entry.profit, entry.margin = nil, nil
  end

  -- Disenchanted instead of sold: deGain only when that earns more than the value above
  local each = ns.DisenchantValue(entry.link, entry.itemID)
  entry.deValue = each and math.floor(each * (entry.numMade or 1)) or nil
  entry.deProfit = entry.deValue and entry.deValue - cost or nil
  entry.deGain = entry.deValue and entry.value and entry.deValue > entry.value and entry.deValue - entry.value or nil
end

-- What a craft earns the better way, sold or disenchanted (the Min profit filter).
function ns.BestProfit(entry)
  return entry.deGain and entry.deProfit or entry.profit
end

-- Whether values are vendor sell prices instead of auction prices (the panel's Vendor value box).
function ns.VendorMode()
  return ProfitSortDB ~= nil and ProfitSortDB.vendorMode == true
end

-- "+12g", "-35s", "+80c": a profit in its largest coin only (the profession window's row tags, trainer marks).
function ns.ShortMoney(amount)
  if amount == nil then
    return nil
  end
  local sign = amount < 0 and "-" or "+"
  amount = math.floor(math.abs(amount) + 0.5)
  if amount >= 10000 then
    return sign .. (BreakUpLargeNumbers and BreakUpLargeNumbers(math.floor(amount / 10000)) or math.floor(amount / 10000)) .. "g"
  elseif amount >= 100 then
    return sign .. math.floor(amount / 100) .. "s"
  end
  return sign .. amount .. "c"
end

-- Entries without a value for the sort key always go to the bottom.
function ns.SortEntries(entries, key, ascending)
  table.sort(entries, function(a, b)
    local va, vb = a[key], b[key]
    if va == nil or vb == nil or va == vb then
      if va ~= nil and vb == nil then
        return true
      elseif va == nil and vb ~= nil then
        return false
      end
      return a.name < b.name
    end
    if ascending then
      return va < vb
    end
    return va > vb
  end)
end

local GOLD = "|cffffd700g|r"
local SILVER = "|cffc7c7cfs|r"
local COPPER = "|cffeda55fc|r"

-- plain: no colour codes ("1g 20s"), for a line that has one colour of its own.
function ns.FormatMoney(amount, plain)
  if amount == nil then
    return plain and "--" or "|cff808080--|r"
  end
  local digitColor = amount < 0 and "|cffff5050" or "|cffffffff"
  local sign = amount < 0 and "-" or ""
  amount = math.floor(math.abs(amount) + 0.5)

  local gold = math.floor(amount / 10000)
  local silver = math.floor(amount / 100) % 100
  local copper = amount % 100

  local function Part(n, suffix)
    if plain then
      return n .. suffix:sub(11, 11) -- the letter in "|cffRRGGBBg|r"
    end
    return digitColor .. n .. "|r" .. suffix
  end

  local text
  if gold > 0 then
    local goldText = BreakUpLargeNumbers and BreakUpLargeNumbers(gold) or tostring(gold)
    text = Part(goldText, GOLD)
    if silver > 0 and gold < 1000 then
      text = text .. " " .. Part(silver, SILVER)
    end
  elseif silver > 0 then
    text = Part(silver, SILVER)
    if copper > 0 then
      text = text .. " " .. Part(copper, COPPER)
    end
  else
    text = Part(copper, COPPER)
  end
  if sign ~= "" then
    text = plain and (sign .. text) or (digitColor .. sign .. "|r" .. text)
  end
  return text
end

function ns.FormatMargin(margin)
  if margin == nil then
    return "|cff808080--|r"
  end
  local pct = math.floor(margin * 100 + 0.5)
  if pct >= 0 then
    return ("|cff40ff40%d%%|r"):format(pct)
  end
  return ("|cffff5050%d%%|r"):format(pct)
end
