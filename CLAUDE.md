# ProfitSort ("Tylesser - Auctionator Profit Sort")

Shared conventions, release steps and the game client are in the workspace file `../../CLAUDE.md` (if present). This file covers this addon only.

## Files (load order from ProfitSort.toc)

- `Tylesser.lua`: the shared Tylesser "Runestone" look (`ns.T`: stone panels, gold borders, studs, Cinzel, buttons,
  check boxes, options page header, chat prefix). Loaded first. The same file is in every Tylesser addon: edit them together
  (see the workspace CLAUDE.md).
- `Core.lua`: constants (`ns.AH_CUT = 0.95`), `ProfitSortDB` defaults (applied on load in `Events.lua`), and price lookups. Prices come
  **only** from the documented `Auctionator.API.v1` (caller ID = addon name); never read Auctionator internals.
  A reagent costs the cheaper of its vendor and auction price (2026-11-28: WoW Forever's Black Market vendor
  sells reagents far above the AH, and Auctionator records its prices too).
  Make or buy: `ns.BuildCraftIndex(entries)` maps product item IDs to the recipes of one scan; `ns.Evaluate(entry,
  ownedFree, crafts)` then uses a reagent's craft cost (recipe cost / average amount made, source `"craft"`) when it is
  cheaper than buying, recursively up to `ns.MAX_CRAFT_DEPTH` (3) with a cycle guard on item IDs. Without `crafts` the
  result is the same as before. Owned free applies only to the evaluated recipe's own reagents; sub-recipes use market
  prices. `entry.fullCost` is the cost without Owned free.
- `Shopping.lua`: the craft queue (right-click rows) and the Auctionator shopping list "Profit Sort". A queued
  reagent is a plain saved plan (`ns.PlanReagent`): `{ name, itemID, count }`, and when make or buy crafted it
  (`reagent.source == "craft"`, `reagent.craftEntry` = the recipe from `ns.Evaluate`) also `{ recipe, made,
  reagents = { one level down } }` (up to `ns.MAX_CRAFT_DEPTH`, cycle guard). `ns.ReagentsToBuy()` uses what you own
  first, then expands the rest (crafts rounded up) and returns `toBuy, toCraft`. Old queue entries (no plan) stay flat.
- `Cooldowns.lua` (2026-11-28): crafting cooldowns of all characters in `ProfitSortDB.cooldowns["Name-Realm"]`
  (`ns.CharacterKey()`: first word of UnitName, last realm when GetRealmName is ""). `provider.Cooldowns()` gives
  `{ name, icon, cooldown, charges, maxCharges }` per listed recipe (Professions: `C_TradeSkillUI.GetRecipeCooldown`,
  as Blizzard_ProfessionsRecipeSchematicForm reads it; TradeSkill: `GetTradeSkillCooldown`; Craft: none);
  `ns.RecordCooldowns` (Events.lua, own windows only: `provider.IsOwn()`) stores `readyAt = time() + left`, a listed
  recipe without one is ready now. A recipe appears only once seen on cooldown (the API can't tell a ready recipe
  has one). Same-profession recipes ready at the same minute are one group (shared transmute cooldown). The clock
  button in the panel's title bar (tooltip, click = `/psort cooldowns`), and `ns.ScheduleCooldownNote` (login + 8 s,
  then a timer for the next one; each cooldown told once: `record.told`).
- `Providers.lua`: one provider per profession window: the classic `TradeSkillFrame`, the classic `CraftFrame`
  (Enchanting) and the modern `ProfessionsFrame`. Each `Scan()` returns the same entry shape, documented at the top of
  the file. All three are kept on purpose: it is still unverified which one WoW Forever uses. Make or buy and the
  tooltip cache need `entry.itemID` (the product): TradeSkill reads it from `GetTradeSkillItemLink`, Craft from
  `GetCraftItemLink` (only item links; enchants have none), Professions from `GetRecipeOutputItemData` / `outputItemID`.
- `Materials.lua` (2026-12-07, a CurseForge player's request: herb profit without crafting): the Herb, Metal & Stone
  and Cloth tabs. No shipped item list: `C_Item.GetItemInfoInstant` over item IDs 1..`M.SCAN_LAST` (500000; Forever's
  items reach ~290000), `M.SCAN_STEP` a frame, class Trade Goods (7) and subclasses 9 / 7 / 5 / 6 (leather since 2026-12-08), saved once per game
  build in `ProfitSortDB.materialIDs`. Rows only for items with an Auctionator price or owned (the item data has unused
  items). Tab names come from `GetItemSubClassInfo` (the client's language). Subclass numbers are not in Blizzard's
  generated docs: if a tab shows a wrong name in game, the number is wrong.
- `Darkmoon.lua` (2026-12-11, after Blizzard's 2026-12-09 hotfix made Forever's Darkmoon decks work): the Darkmoon
  tab. Ships only item IDs (`D.DECKS`: deck, its eight cards Ace-Eight, the trinket the deck's Faire quest gives;
  sources in the workspace `tools/data/README.md`); names, icons and links from the game. Registers
  `Materials.byKey.darkmoon` (a kind with its own `label`, not in `KINDS`, so the item-list scan skips it).
  `D.Entries()`: per deck value (after the cut), cards (all eight at AH prices), gain, have, missing (+ partial
  flags), decks owned, card list, trinket. Twin: Codex `Modules/Professions/Darkmoon.lua`.
- `UI.lua`: the docked panel (columns Cost, AH Value, Profit, Margin, Per Skill; sort on header click; filters). A tab
  row (Recipes + the material kinds, `ProfitSortDB.tab`); headers and row cells exist for every column key and
  `ApplyColumns` lays out the recipe or material set. Without a profession window `/psort` opens the panel on its own
  (`UI:ShowMaterials`, material tabs only, place in `materialsPosition`).
- `Events.lua`: event wiring, refresh after Auctionator scans and bag changes, slash commands `/psort` and `/profitsort`
  (`reset`, `flips`, `cooldowns` / `cd`, `options`, the tab words `herb` / `ore` / `cloth` / `leather` / `darkmoon`).
- `Vendor.lua`: flip finder at vendors (green border, "+profit", tooltip line). It works alongside VendorSearch's
  filtering, so test the two together. It lives here, not in VendorSearch: the user wants all AH-price features in ProfitSort.
- `Tooltip.lua`: profit line in item tooltips ("Profit Sort: +2g 10s profit (cost 1g 80s)") for items a scanned recipe
  makes. `ns.RememberProducts` (called from `UI:Refresh`) stores them in `ProfitSortCharDB.products`; `ns.HookItemTooltips`
  (called on ADDON_LOADED in `Events.lua`) uses TooltipDataProcessor, or OnTooltipSetItem on GameTooltip and ItemRefTooltip
  on clients without it. Skips shopping/compare tooltips, hidden scanner tooltips and the panel's own rows
  (`row.profitSortRow`). No line when Auctionator has no price for the item.
- `Options.lua`: Esc > Options > AddOns page, and the addon compartment entry (`ns.T.AddCompartment`, opens the options).

## Saved variables

- `ProfitSortDB` (account): defaults in `ns.defaults` (Core.lua): sort, filters, `ownedFree`, `queue`, `vendorFlips`,
  `shown`, `position`, `minProfitOn` + `minProfit` (copper; the Min profit row, `ns.ParseMoney`), `craftReagents` (make or buy, default on), `itemTooltips` (default on), `ownedAlts` (Owned free also counts other
  characters through Syndicator's public API `Syndicator.API.GetInventoryInfoByItemID(id, true, true)`: bags + bank +
  mail, the current character left out, cached 5 s; `ns.AltOwned`), `cooldownNote` (default on), `cooldowns`, `lastRealm`.
- `ProfitSortCharDB` (per character, `## SavedVariablesPerCharacter`): defaults in `ns.charDefaults`. `products[itemID] =
  { profit, cost, value, recipe, time }`: the last scan of each item you can craft, cost without Owned free, recipes with
  unpriced reagents or no AH price left out. Bounded to `ns.MAX_PRODUCTS` (500); the oldest scans are dropped first.

## Notes

- Requires Auctionator (`## RequiredDeps`, `.pkgmeta` `required-dependencies`). Show a clear message, not a Lua error,
  when Auctionator has no price yet.
- When the user reports a problem, first ask which profession window or provider was open, and whether
  `/console scriptErrors 1` shows a Lua error.
- The shopping list expands crafted reagents (2026-11-28) from the plan saved when the recipe was queued: requeue a
  recipe after changing "Craft reagents when cheaper" or after prices moved the make-or-buy choice.
- `README.md` and `CHANGELOG.md` also appear on tylesser.com. After a release, rebuild the site
  (see `../../tylesser-site/CLAUDE.md`, repo Tylesser/tylesser-site).
- 2026-12-20 (the user's "do all" of the CurseForge ideas; ported to Codex Modules/Professions): `RowTags.lua` (post
  hook on `ProfessionsRecipeListRecipeMixin:Init`: "+12g"/"-35s" on Blizzard's recipe rows, option `rowTags`),
  vendor mode (`vendorMode`: value = sell price x made, no AH cut), `Trainer.lua` (profession trainer rows and
  tooltips: profit and payback, `ClassTrainerFrame_InitServiceButton` / `SetTrainerService` post hooks; visits saved
  in `trainerSpells`), `Route.lua` + `RouteWindow.lua` (`/psort route`: cheapest expected cost per skill point,
  classic chance estimate 100 % to yellow then (grey - skill) / (grey - yellow), training cost spread; `routeTarget`,
  `routePosition`), `RecipeData.lua` (generated by tools/data/profession_recipes.py, see its README section),
  `ProfitSortCharDB.known` (recipes this character knows). Test `ps_route_test.lua`. Untested in game.
- Disenchanted value (2026-12-24, the user's request; also in Codex Modules/Professions): `ns.DisenchantValue(link, itemID)` =
  Auctionator's public `GetDisenchantPriceByItemLink` / `ByItemID` (average materials times its prices, before the fee) after
  the 5% cut, never for `ns.NO_DISENCHANT` (crafted items the game flags); `entry.deValue`, `deProfit`, `deGain` (only when it
  beats the sale), `ns.BestProfit` (Min profit), the row's DE mark, option `disenchant`. The list's Profit column and sort stay
  the sale's. Untested in game.
- Rescans (2026-12-29, a CurseForge player's "complete seize"): a rescan makes the game load items (Auctionator's gear
  price and disenchant value, sell prices, `Rescan.Ask`), and every answer (GET_ITEM_INFO_RECEIVED, also with success =
  false) used to start the next full rescan, without end for an item that never loads. `ns.Rescan` (Core.lua): `ItemLoaded`
  lets through only items the list waits for (`Want`, `ItemName`, `Ask`), once per opening, never a failed one; `Delay`
  spaces automatic passes by 10 x the last one's cost (0.2 s to 10 s). Clicks call `UI:Refresh` at once. Codex's twin: `P.Rescan` in Modules/Professions/Data.lua. Never call a full scan straight from an event,
  and never `RequestLoadItemDataByID` in a refresh without `Rescan.Ask`. Test `prof_freeze_test.lua` (both addons, a
  clock and a game that answers item requests). One pass still reads every recipe at once. Untested in game.
