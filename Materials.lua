local _, ns = ...

-- Material tabs (2026-12-07, a player's request on CurseForge: profit from herbs without crafting anything).
-- Herbs, metal & stone, cloth and leather: what each sells for at the auction house (after the 5% cut) and at a vendor,
-- how many you own and what they are worth. No item list ships with the addon: the game's own item data is read
-- once per game build with GetItemInfoInstant (class Trade Goods, the subclasses below), a few thousand IDs a
-- frame, and kept in ProfitSortDB.materialIDs. Only items with an Auctionator price or in your bags are listed,
-- so the game's unused items never show up. Tab names are the game's own subclass names (GetItemSubClassInfo).

local M = {}
ns.Materials = M

local TRADEGOODS = (Enum and Enum.ItemClass and Enum.ItemClass.Tradegoods) or 7
-- Trade Goods subclasses, as the auction house's Trade Goods category lists them.
M.KINDS = {
  { key = "herb", subclass = 9 },
  { key = "ore", subclass = 7 }, -- Metal & Stone: ores, bars and stones
  { key = "cloth", subclass = 5 },
  { key = "leather", subclass = 6 }, -- leather and hides (2026-12-08, the user's request)
}
M.byKey = {}
for _, kind in ipairs(M.KINDS) do
  M.byKey[kind.key] = kind
end

M.SCAN_LAST = 500000 -- highest item ID read (WoW Forever's items reach about 290000)
M.SCAN_STEP = 5000 -- item IDs read per frame

local GetItemInfoInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local GetItemSubClassInfo = (C_Item and C_Item.GetItemSubClassInfo) or GetItemSubClassInfo
local GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local GetItemCount = (C_Item and C_Item.GetItemCount) or GetItemCount
local RequestLoad = C_Item and C_Item.RequestLoadItemDataByID

-- The game's name for a kind ("Herb", "Metal & Stone", "Cloth" in the client's language).
function M.KindName(kind)
  if kind.label then
    return kind.label -- a tab of its own (Darkmoon.lua), not an item subclass
  end
  local name = GetItemSubClassInfo and GetItemSubClassInfo(TRADEGOODS, kind.subclass)
  return name or kind.key
end

local function BuildKey()
  if not GetBuildInfo then
    return "?"
  end
  local version, build = GetBuildInfo()
  return tostring(version) .. "." .. tostring(build)
end

-- The item IDs of each kind, once read for this game build.
function M.Ready()
  local saved = ProfitSortDB and ProfitSortDB.materialIDs
  return saved ~= nil and saved.build == BuildKey() and saved.done == true
end

local scanning, scanNext, found = false, 1, nil
local listeners = {}

-- Share of the item list read so far (0-1), or nil when no reading runs.
function M.Progress()
  if not scanning then
    return nil
  end
  return math.min(1, (scanNext - 1) / M.SCAN_LAST)
end

local function Finish()
  scanning = false
  local ids = { build = BuildKey(), done = true }
  for _, kind in ipairs(M.KINDS) do
    ids[kind.subclass] = found[kind.subclass]
  end
  ProfitSortDB.materialIDs = ids
  found = nil
  for _, fn in ipairs(listeners) do
    pcall(fn)
  end
end

local function Step()
  if not scanning then
    return
  end
  local last = math.min(scanNext + M.SCAN_STEP - 1, M.SCAN_LAST)
  for itemID = scanNext, last do
    local id, _, _, _, _, classID, subclassID = GetItemInfoInstant(itemID)
    if id and classID == TRADEGOODS then
      local list = found[subclassID]
      if list then
        list[#list + 1] = itemID
      end
    end
  end
  scanNext = last + 1
  for _, fn in ipairs(listeners) do
    pcall(fn)
  end
  if scanNext > M.SCAN_LAST then
    Finish()
  else
    C_Timer.After(0, Step)
  end
end

-- Read the game's item list (once per build). onProgress runs after every step and at the end.
function M.Scan(onProgress)
  if onProgress then
    for _, fn in ipairs(listeners) do
      if fn == onProgress then
        onProgress = nil
        break
      end
    end
    if onProgress then
      listeners[#listeners + 1] = onProgress
    end
  end
  if scanning or M.Ready() or not GetItemInfoInstant then
    return
  end
  scanning, scanNext, found = true, 1, {}
  for _, kind in ipairs(M.KINDS) do
    found[kind.subclass] = {}
  end
  Step()
end

-- One row per item of the kind that has an auction price or that you own:
-- { itemID, name, icon, quality, link, value (AH each, after the cut), auction (AH each), age, vendor (sells
-- for), owned (bags + bank, and your other characters with "Owned free counts your other characters"), alts
-- (list), worth (owned x the better of value and vendor) }.
function M.Entries(kind)
  local list = {}
  local saved = ProfitSortDB.materialIDs
  local ids = M.Ready() and saved[kind.subclass] or {}
  local alts = ProfitSortDB.ownedAlts
  for _, itemID in ipairs(ids) do
    local auction = ns.GetAuctionPrice(nil, itemID)
    local owned = GetItemCount and (GetItemCount(itemID, true) or 0) or 0
    local altCount, altList = 0, nil
    if alts then
      altCount, altList = ns.AltOwned(itemID)
      owned = owned + altCount
    end
    if auction or owned > 0 then
      local name, link, quality, _, _, _, _, _, _, icon, sellPrice = GetItemInfo(itemID)
      if not name and RequestLoad then
        RequestLoad(itemID) -- GET_ITEM_INFO_RECEIVED refreshes the list
      end
      if not icon then
        icon = select(5, GetItemInfoInstant(itemID))
      end
      local value = auction and math.floor(auction * ns.AH_CUT) or nil
      local vendor = sellPrice and sellPrice > 0 and sellPrice or nil
      local best = math.max(value or 0, vendor or 0)
      list[#list + 1] = {
        key = "item:" .. itemID,
        itemID = itemID,
        name = name or ns.ItemName(itemID) or ("item:" .. itemID),
        link = link,
        icon = icon,
        quality = quality,
        auction = auction,
        value = value,
        age = auction and ns.GetAuctionAge(nil, itemID) or nil,
        vendor = vendor,
        owned = owned,
        alts = altCount > 0 and altList or nil,
        worth = owned > 0 and best > 0 and owned * best or nil,
      }
    end
  end
  return list
end

-- Sort material rows by a column; rows without a value go last either way, then by name.
function M.Sort(list, key, ascending)
  table.sort(list, function(a, b)
    if key ~= "name" then
      local x, y = a[key], b[key]
      if key == "owned" then
        x, y = (x or 0) > 0 and x or nil, (y or 0) > 0 and y or nil
      end
      if x ~= y then
        if x == nil then
          return false
        elseif y == nil then
          return true
        end
        if ascending then
          return x < y
        end
        return x > y
      end
    end
    if a.name ~= b.name then
      if key == "name" and not ascending then
        return a.name > b.name
      end
      return a.name < b.name
    end
    return a.itemID < b.itemID
  end)
end
