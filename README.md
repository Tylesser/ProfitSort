<img src="branding/profitsort-icon-512.png" width="96" align="right" alt="">

# Tylesser - Auctionator Profit Sort

A World of Warcraft addon that lists your profession recipes sorted by **profit**, **crafting cost**, **AH value** or **margin**, using the price data collected by [Auctionator](https://www.curseforge.com/wow/addons/auctionator).

![ProfitSort panel next to the Alchemy window](branding/screenshot.png)

## Features

- A panel docked next to the profession window, with one row per recipe:
  - **Cost**: reagent cost. The cheaper of a known vendor price and the Auctionator price. An orange `*` means a reagent has no price.
    When another recipe of the same profession makes a reagent for less, its crafting cost is used instead ("crafted" in the tooltip).
  - **AH Value**: auction price × average amount made × 0.95 (the auction house cut).
  - **Profit** and **Margin** (profit as a percentage of cost).
- Click a column header to sort; click again to reverse the order.
- **Profit on the profession window's own rows**: each recipe in the game's recipe list gets a small green or red tag like `+12g` or `-35s` (you can turn it off).
- **Worth more disenchanted?** Point at a recipe that makes gear to see what its disenchanted materials are worth, after the 5% cut. When that is more than the item sells for, the recipe gets a **DE** mark in the list, and **Min profit** counts the disenchanted profit. Uses Auctionator's average results and prices. You need an enchanter to disenchant.
- **Vendor** box: value crafted items at what a vendor pays for them instead of their auction price. The list, its sort and the row tags follow it; it works without auction prices.
- **Profit at the trainer** (WoW Forever): at a profession trainer, each recipe shows what one craft earns and how many crafts pay back the training cost (also in its tooltip).
- **Leveling route** (WoW Forever: it uses Forever's recipe data): the map button on the panel (or `/psort route`) shows the cheapest way from your skill to a target (25 points up by default, or type one): steps like "12 x Minor Healing Potion, 1-15, ~1g 20s", recipes to learn at a trainer marked with their cost, the total, and a **Shopping list** button that queues every craft and puts the reagents on the Auctionator list. Skill-up chances are estimates (certain while orange, then falling to nothing at grey).
- **Per Skill**: estimated cost per skill point (orange 100%, yellow ~75%, green ~25% chance). Sort by it to level a profession cheaply.
- **Owned free** option: count reagents already in your bags and bank as free. While it's on, the box shows how many recipes in the list it lowers the cost of, like "Owned free (12)".
- **Craft queue + shopping list**: right-click recipes to queue crafts, then **Shopping list** creates an Auctionator shopping list of the reagents you still need. A reagent that is cheaper to craft is replaced by what crafting it takes (its own reagents, minus what you own); the button's tooltip lists what to craft first.
- **Owned free on your other characters** (option): reagents on your other characters (bags, bank and mail, same realm and faction) count as free too, and the reagent tooltip says who has them. Needs [Syndicator](https://www.curseforge.com/wow/addons/syndicator) (it comes with Baganator).
- **Crafting cooldowns**: the clock on the panel lists the cooldowns (transmutes and the like) of all your characters and when each is ready again. A recipe shows up once you have used it with its profession window open. A chat line tells you when one of this character's cooldowns is over (you can turn it off).
- **Profit in item tooltips**: items you can craft show their profit, like "Profit Sort: +2g 10s profit (cost 1g 80s)". The value follows the current auction price; the reagent cost is from your last time in that profession window.
- Make or buy and the tooltip line only know the recipes the profession window lists: a search or filter in that window leaves the hidden recipes out.
- **Herbs, ores, cloth and leather** (no crafting needed): the Herb, Metal & Stone, Cloth and Leather tabs list every one with an auction price or in your bags: **AH Value** (after the 5% cut), **Vendor** (what a vendor pays), **Owned** and **Worth** (what yours fetch at the better of the two). Sort by any column; **Owned only** shows just yours. Open them without a profession window with `/psort`. The tab names are the game's own; the first time (and after a game patch) the addon reads the game's item list, which takes a moment.
- **Darkmoon decks**: the Darkmoon tab shows each Darkmoon Faire deck's auction price (after the 5% cut) against its eight cards bought one by one, how many of its cards you have and what the missing ones cost. Point at a deck for every card's price and the Darkmoon Card the Faire gives for the deck. `/psort darkmoon` opens it.
- **Vendor flip finder**: at any vendor, items worth at least 10% and 1 silver more on the auction house (after the 5% cut) get a green border, a "+profit" label and a tooltip line.
- Filters: **Craftable now**, **Has AH price** and **Raid** (only raid supplies: flasks, elixirs, potions, buff food, weapon stones and oils, armor kits, bombs, bandages and gear with fire resistance). The status line says how many recipes your filters hide ("3 hidden"); point at it to see which filter hides how many.
- **Min profit**: hide every recipe that loses money or earns less than the amount you type per craft (like `1s`, `50s` or `1g 50s`; a plain number is silver). Sort by Profit and the list ends where the profit stops.
- Click a row to select the recipe in the profession window; Shift-click to link the item in chat.
- Tooltip with the reagent cost breakdown and the age of the auction price.
- Refreshes automatically after Auctionator scans and when your bags change.
- **Bigger or smaller**: hold Alt and drag a corner of the profit list to change its size; Alt + right-click a corner gives it its normal size back.

## Requirements

- [Auctionator](https://www.curseforge.com/wow/addons/auctionator). Scan the auction house at least once so prices are available.

## Usage

Open any profession. The panel appears on the right of the profession window. Its tabs switch between the profession's recipes and herbs, metal & stone, cloth, leather and Darkmoon decks.

| Command | Action |
| --- | --- |
| `/psort` or `/profitsort` | Show or hide the panel (without a profession window: the herb, ore, cloth and leather tabs) |
| `/psort herb`, `/psort ore`, `/psort cloth`, `/psort leather`, `/psort darkmoon` | Open that tab |
| `/psort reset` | Dock the panel next to the profession window again after you moved it |
| `/psort flips` | Turn the vendor flip marks off or on |
| `/psort cooldowns` | List the crafting cooldowns of all your characters |
| `/psort route` | Open the leveling route |
| `/psort options` | Open the options page (also Esc > Options > AddOns > Tylesser) |
| `/psort feedback` | Get the link to report a bug or suggest an idea |

When the panel is closed, click the addon icon next to the profession window to open it again.

The options page (`/psort options`, Esc > Options > AddOns > Tylesser, or Profit Sort in the addon compartment by the minimap) turns the vendor flip marks, crafting cheaper reagents, the item tooltip line, counting your other characters' reagents, the profession window's profit tags, the trainer's profit marks, vendor values and the cooldown chat line on or off.

Languages: English, German, French, Spanish (Spain and Mexico), Russian and Brazilian Portuguese, following your game client.

## Look

Every Tylesser addon has the same eight looks (themes) as Codex: Runestone (dark stone, gold borders and studs, the
default), Hearthwood, Classic, Slate, Dusk, Obsidian, Onyx and Bronze. Pick one with **Theme** at the top of the
Tylesser settings window. One theme goes for every Tylesser addon, and for Codex when it's installed; it shows after a
reload (**Reload now** in the picker).

## Feedback

Found a bug or have an idea? Click **Feedback** on the options page or type `/psort feedback` in game to get the link, or go straight to [tylesser.com/feedback](https://tylesser.com/feedback/#profitsort).

No GitHub account? Join the [Tylesser Discord](https://discord.gg/n2rEB6mRxF) and post in #bug-reports or #ideas with the addon's tag; each post is copied to GitHub and the bot answers with the link.

Like the addons? You can support them on [GitHub Sponsors](https://github.com/sponsors/Tylesser) or [Buy Me a Coffee](https://buymeacoffee.com/tylesser). They stay free either way: supporting doesn't unlock anything in the game.

## Installation

Install from CurseForge, or download the latest zip from [Releases](https://github.com/Tylesser/ProfitSort/releases) and extract it to `Interface/AddOns`. The folder must be named `ProfitSort`.

## Releasing (maintainers)

Releases are built by [BigWigsMods/packager](https://github.com/BigWigsMods/packager). Push a version tag to publish to GitHub Releases and CurseForge:

```
git tag v1.0.0
git push origin v1.0.0
```

## License

[MIT](LICENSE)
