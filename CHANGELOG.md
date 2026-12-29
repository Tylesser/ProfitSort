# Changelog

## 1.20.1

- Fixed stutter and freezes while a profession window is open. The addon read all your recipes again for every item the game loaded, and never stopped when an item could not be loaded. It now reads them again only for items in the list, and waits longer between two reads when they take long.

## 1.20.0

- Crafted gear shows what it is worth disenchanted (Auctionator's averages and prices). A recipe that earns more disenchanted than sold gets a "DE" mark in the list, and Min profit counts the better of the two. You can turn it off in the options.

## 1.19.1

- Since the game's update of 20 November it can leave out your realm's name, and one character's crafting cooldowns could be saved twice. They are now joined into one list per character.

## 1.19.0

- Profit tags (+12g / -35s) on the profession window's own recipe rows.
- Vendor box: value crafts at what a vendor pays. Profession trainers show each recipe's profit and how many crafts pay back the training.
- Leveling route (`/psort route`, or the map button on the panel): the cheapest way to a target skill with recipes you know or can learn, and a shopping list.

## 1.18.2

- Recipe list: the queued mark (Q2) and the craftable count ([3]) now sit at the right end of the name column, and a long recipe name is shortened before them. Before, a long name such as Greater Stoneshield Potion pushed them out of sight.

## 1.18.1

- Marked as up to date for retail 12.1.7 and Titan Classic 3.80.2.

## 1.18.0

- New **Darkmoon** tab (`/psort darkmoon`): each Darkmoon Faire deck's auction price against its eight cards, the cards you have, what the missing ones cost, and the trinket the Faire gives for it (Blizzard made the decks work on 2026-12-09).

## 1.17.0

- **Raid** filter (Forever's raids are open): only recipes that make raid supplies, such as flasks, elixirs, protection and other potions, food that makes you well fed, weapon stones and oils, armor kits, bombs, bandages, and gear with fire resistance for Onyxia's Lair. Their rows also say so in the tooltip.
- The Tylesser settings window lists the addons in one column, each with its icon and name.

## 1.16.0

- Themes: pick one of eight looks (Runestone, Hearthwood, Classic, Slate, Dusk, Obsidian, Onyx, Bronze) with **Theme** at the top of the Tylesser settings window. One theme for every Tylesser addon, the same as Codex's when Codex is installed; it shows after a reload.

## 1.15.0

- The status line says how many recipes your filters hide ("3 hidden"); point at it to see which filter (the profession window's own search or filters, Craftable now, Has AH price, Min profit) hides how many. A recipe you can craft but don't see is most often hidden by one of them.

## 1.14.0

- New Leather tab next to Herb, Metal & Stone and Cloth: every leather and hide with an auction price or in your bags, with what it sells for and what yours are worth. `/psort leather` opens it straight away.

## 1.13.0

- New Herb, Metal & Stone and Cloth tabs on the profit list: every herb, ore, bar, stone and cloth with an auction price or in your bags, with what it sells for at the auction house (after the 5% cut) and at a vendor, how many you own and what they are worth. No crafting needed: `/psort` opens them without a profession window, `/psort herb`, `/psort ore` and `/psort cloth` open a tab straight away. The first time (and after a game patch) the addon reads the game's item list, which takes a moment.

## 1.12.0

- Profit Sort's panel and the Tylesser settings window work with a controller in gamepad mode: the panel beside the profession window joins it (switch to it with the triggers) without taking the controller, and B closes a window.

## 1.11.1

- Tylesser settings window: the addon list is narrower: each addon is a small square icon tile, three to a row; an addon with sub-pages (Buff Tracker's Party buffs and Dispels, ...) has a +/- in its tile's corner that shows or hides them.

## 1.11.0

- Hold **Alt** and drag a corner of the profit list to make it bigger or smaller; it stays beside the profession window. Alt + right-click a corner gives it its normal size back; each window keeps its size.

## 1.10.2

- Tylesser settings window: each addon's row in the list shows only its icon (hover it for the name); sub-pages keep their names.

## 1.10.1

- Tylesser settings window: drag its bottom right corner to make it bigger, and each addon in its list shows its icon.

## 1.10.0

- **Crafting cooldowns of all your characters**: a clock on the profit panel lists the cooldowns (transmutes and the like) of every character and when each is ready again; `/psort cooldowns` prints the list. A recipe shows up once you have used it with its profession window open. A chat line tells you when one of this character's cooldowns is over, at login or while you play (option "Tell me when a crafting cooldown is ready", on by default).
- **Shopping list with crafted reagents**: when a reagent is cheaper to craft, the shopping list now holds what crafting it takes (its own reagents, as many as the crafts need, minus what you own) instead of the reagent itself. The button's tooltip lists what to craft first.
- **Owned free on your other characters** (option, off by default): with Owned free ticked, reagents on your other characters (bags, bank and mail, same realm and faction) count as free too, and the reagent tooltip says who has them. Needs Syndicator (it comes with Baganator).

## 1.9.1

- **Fix: vendors that sell above the auction house**: a reagent now costs the cheaper of its vendor price and its auction price. Before, a vendor price always won, so after a visit to a dear vendor such as the Black Market, recipes like the dyes showed a big loss.

## 1.9.0

- **Clearer options page**: a thin line now separates each option from the next.
- **Tylesser settings window**: the options now open in a window of their own with room for everything, every Tylesser addon you have listed on its left. Options > AddOns has one **Tylesser** entry that opens it.

## 1.8.0

- **In your language**: German, French, Spanish, Russian and Brazilian Portuguese game clients now show the addon in their language (other clients stay in English). Russian clients get the game's own font for headings, since the addon's fonts have no Cyrillic letters.

## 1.7.0

- New **Min profit** filter under the list: hides every recipe that loses money or earns less than the amount you type per craft (like `1s`, `50s` or `1g 50s`). Typing an amount turns it on; hover the check box to see how many recipes it hides.

## 1.6.0

- Each crafted item now remembers its materials too, so **Commerce Authority** can search the auction house for them when crafting a writ's item is cheaper than buying it.

## 1.5.0

- **Make or buy**: when another recipe of the same profession makes a reagent for less than it costs to buy, Cost uses the crafting cost (also for that recipe's own reagents, up to 3 levels deep). The reagent tooltip shows "crafted", the recipe and what buying would cost. Turn it off with **Craft reagents when cheaper** on the options page.
- **Profit in item tooltips**: items you can craft get a line like "Profit Sort: +2g 10s profit (cost 1g 80s)", from your last profession scan on that character. No line while Auctionator has no price for the item. Turn it off with **Show profit in item tooltips** on the options page.
- Profit Sort is in the addon compartment (the addons button by the minimap) on clients that have it. Click it to open the options.

## 1.4.1

- A **More addons** button on the options page, and the feedback window points to tylesser.com for the other Tylesser addons.

## 1.4.0

- Owned free shows how many recipes in the list it applies to, like "Owned free (12)", and its tooltip says how many of the recipes shown that is.
- A Feedback button on the options page and a `/psort feedback` command: they show the link to tylesser.com/feedback, where you can report a bug or suggest an idea.

## 1.3.0

- New Tylesser look: the profit panel and the options page are dark stone with gold borders and Cinzel headings, shared by all Tylesser addons.

## 1.2.0

- New **vendor flip finder**: at any vendor, items that sell for at least 10% and 1 silver more on the auction house (after the 5% cut) get a green border, a "+profit" label and a tooltip line. Works with Tylesser - Vendor Search filtering. Turn it off or on in the new options page (Esc > Options > AddOns > Tylesser - Auctionator Profit Sort, or `/psort options`) or with `/psort flips`.

## 1.1.0

- New **Per Skill** column: estimated cost per skill point from the recipe's colour (orange 100%, yellow ~75%, green ~25%, gray none). Sort by it to find the cheapest way to level a profession.
- New **craft queue and shopping list**: right-click recipes to queue crafts (Shift-right-click to remove), then click **Shopping list** to create the Auctionator shopping list "Profit Sort" with the reagents you still need, minus what's in your bags and bank. At the auction house the search starts right away.
- New **Owned free** option: reagents already in your bags and bank count as free, so Cost and Profit show what crafting from your own stock earns. The tooltip shows how many of each reagent you have.
- The Margin column header is no longer cut off.
- When the panel is closed, the addon icon (instead of a "Profit" button) next to the profession window reopens it.
- Shorter status text ("17/17 priced") to make room for the new option.

## 1.0.0

- First release.
- Profit panel next to the profession window, listing each recipe's crafting cost, AH value, profit and margin.
- Click a column header to sort by it; click again to reverse.
- Filters: "Craftable now" and "Has AH price".
- Click a row to select the recipe, Shift-click to link the item.
- Tooltip with reagent cost breakdown and price age.
- Works with the classic trade skill window, the classic craft (Enchanting) window and the modern Professions window.
