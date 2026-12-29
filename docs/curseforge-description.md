# ItemInfo

**An in-game item encyclopedia for World of Warcraft: Forever.**

Ever held a stack of Mystery Meat and wondered what it's good for? Or wanted to know at which Tailoring skill you can make a bag, and who sells the pattern? ItemInfo answers that without leaving the game: in a searchable window, and right in the item's tooltip.

It has **no dependencies**. The database ships with the addon. With [Auctionator](https://www.curseforge.com/wow/addons/auctionator) installed, tooltips also tell what crafting an item costs and what it would earn, and the cheapest way to fill a Waylaid Crate.

## New in 3.4.0: item links in chat

Type `[` and the start of a name, such as `[thunder`, and the matching items are
listed above the chat input. **Tab**, **Enter** or a click writes the one picked
as its link; the arrows move through the list and show each item's tooltip,
**Esc** closes it. In combat the game keeps the keys for the chat, so only a
click picks an item. `/iteminfo chat` turns it off.

No separate autocomplete addon is needed. While ItemAutocomplete is loaded,
ItemInfo leaves the chat to it.

## The cheapest way to fill a Waylaid Crate

A Waylaid Crate can be filled with any one of several bundles. Which one costs you the least today? **Hover the crate and ItemInfo tells you**, from the prices of your last [Auctionator](https://www.curseforge.com/wow/addons/auctionator) scan.

![Holding Shift compares every bundle of a Waylaid Crate, the cheapest first](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/tooltip-waylaid-crate.png)

- **The cheapest bundle** and what it costs, right in the crate's tooltip,
- hold **Shift** to compare **every bundle**, the cheapest first,
- **how many you already have** of each, in your bags and bank,
- all 30 crates, from Apprentice to Artisan,
- show it always, only with Shift, or not at all, in the tooltip settings.

## What it does

### Three themes

Pick **Classic** (the default), **Modern** (flat and dark) or **Forever** (the
framed panels of the client's own windows) in `/iteminfo settings`.

![The window in the Classic theme](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/theme-classic.png)

![The window in the Modern theme](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/theme-modern.png)

![The window in the Forever theme](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/theme-forever.png)

### A searchable encyclopedia

![The encyclopedia window](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/window.png)

Open it from the minimap button or with `/iteminfo`.

- **Search every item** by any part of its name. `/iteminfo green` lists everything with "green" in it.
- **Browse by category:** the game's own item classes and subclasses, plus every profession with its recipes sorted by skill.
- **How it's made:** profession, required skill, when it turns yellow and green, reagents, and how many you get.
- **Where the recipe comes from:** the recipe item, which vendors sell it (with zone and coordinates), which creatures drop it, or whether a trainer teaches it.
- **What it's used for:** every recipe the item is a reagent of. Tick *Used in* in the Filter panel and search `wool cloth` to list everything made with it.
- **Quest rewards:** the quests that reward the item, with their level, zone and quest giver.
- **Prices:** what a vendor pays you, and what a vendor charges once you have visited one.
- **Everything is clickable:** jump from an item to its reagents, from a reagent to what else it makes, and back. Shift-click links the item in chat, Ctrl-click tries gear on in the dressing room.

### Crafting info in every tooltip

Hover an item in your bags, at the auction house, at a vendor or in chat, and the tooltip also shows:

- for a recipe: **do you know it already?** Or can you learn it now, or at which skill? The same for your alts on the realm,
- the profession and skill that make it, with its reagents,
- with [Auctionator](https://www.curseforge.com/wow/addons/auctionator), **what crafting it costs** at the prices of your last scan, what is left to buy once your bags and bank are counted, and the profit of selling it after the auction house cut,
- where to get the recipe, limited to vendors of your faction,
- for a mage's undeciphered scroll, the scrolls it may turn into, and the other way around,
- the quests that ask for it, those in your quest log first,
- the quests that reward it, with their level and zone,
- for a Dungeon Set 2 (T0.5) piece, **the T0 piece its quest takes**, and for a T0 piece the T0.5 pieces it becomes; a piece Forever's quest offers for one role also names **the other roles' pieces**,
- which vendors sell the item itself, the nearest first, with coordinates for those in your zone,
- which creatures drop it and their levels, or that it is a world drop and the levels it mostly drops at, with the drop rate of dungeon and raid bosses,
- what it is used in, with the icons of the professions involved. Hold **Shift** to unfold a long list.

![Item tooltips](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/tooltips.png)

The quests that reward an item, colored by difficulty:

![The quests that reward an item](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/tooltip-quests.png)

The vendors of an item, the nearest first:

![The vendors of an item, the nearest first](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/tooltip-vendors.png)

The creatures that drop an item:

![The creatures that drop an item](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/tooltip-drops.png)

Holding **Shift** unfolds the full list:

![Holding Shift unfolds the full list](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/tooltip-shift.png)

**Is it worth crafting?** With Auctionator, a crafted item's tooltip adds a **Crafting cost** section, from the prices of your last Auctionator scan:

- each reagent is counted at its auction price, or at what a vendor asks for it when it has none (never for the Darkmoon Faire's or other limited stock),
- **To buy** is what you still have to pay once the reagents in your bags and bank are taken off, or it tells you have every reagent,
- the item's auction price and the **profit** of selling it, after the 5% the auction house keeps, in green or red,
- hold **Shift** for the price of each reagent and how many you have.

An item made by several recipes shows the cheapest. Prices older than 3 days are grayed out, and a reagent with no price makes the cost *at least* what the others add up to. Like every other section, it can be moved, kept for Shift or turned off in the tooltip settings.

A quest item that no quest needs anymore says **No longer needed for quests**, with the quests you completed, so you can free its bag slot. ItemInfo stays cautious: it only says so when every quest using the item is completed by your character, and never for items that can be traded, are rare or better, or are used in a recipe. `/iteminfo questitems` turns this off.

Too much at once? `/iteminfo settings` (or a right-click on the minimap button) chooses what tooltips show: move sections up or down, show them always, only while Shift is held, or never, set how many lines each list shows, and leave out details such as zones, prices or guild members. The **Compact** and **Minimal** presets put the vendors and drops of an item first and trim the rest, and a preview shows the result as you go.

Only want the window? `/iteminfo tooltip` turns the tooltip part off.

Open each profession window once on every character, and ItemInfo remembers the recipes it knows.

### What a creature drops

Hover or target a creature and its tooltip lists the few items worth knowing that it drops, even when it drops over a hundred: what your quests ask for first, then its own loot, better quality, recipes of your professions you don't know yet and armor you can wear. Bosses show the drop rate of each item. Junk is left out. Hold **Shift** for more, or press the look-up key over the creature (or type `/iteminfo target`) to see everything it drops in the window.

`/iteminfo creature all`, `wishlist` or `off` chooses what creature tooltips show.

### A wishlist that helps you find things

Click the star beside an item's name in the window to put it on your character's wishlist.

- **Stars on the world map** show where the creatures that drop your wishlist items are, every place they roam on the zone's map, and on the continent's. Hover one to see the creature and its items.
- **Crafted items:** each reagent's tooltip shows how many you have out of how many it takes, and the chat tells you as you loot more, and when you have them all.
- **Targeting a creature** that drops one of them tells you in chat, with a sound.
- **Opening a vendor** that sells one of them tells you too.
- **Getting one** takes it off the list.

![Wishlist stars on the world map](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/wishlist-map.png)

The item's tooltip tells it is on your wishlist:

![An item on the wishlist](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/tooltip-wishlist.png)

### Shopping list

![The shopping list: two flasks to make, and their materials with how many are at hand](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/shoppinglist.png)

Below a recipe in the window, *Add to shopping list* plans one craft of it.
`/iteminfo shop` opens the list: how many of each you make, what to craft
first, and every material with how many your bags and bank hold and what the
rest costs at the prices known. It opens beside the auction house when there
is something to make, unless you untick that in `/iteminfo settings`. Reagents that are crafted themselves, such as
bolts of cloth, are broken down into their own materials; what vendors sell,
transmutes and leather conversions are not, unless you right-click them.

*Ask guild* writes the materials you are missing to guild chat with their links, so members without ItemInfo see them too.

### Your guild's professions

*Guild professions* in the window, or `/iteminfo professions`, lists who in your guild has which profession, and the recipes none of them knows. The tooltip of a recipe names the members of its profession who don't know it yet, so you know whom to hand it to. Only ItemInfo users are counted, for the professions whose window they have opened.

### Your guild's wishlists

Guild members with ItemInfo share their wishlists: item tooltips name who wants an item, and *Guild wishlists* (the star tab on the guild window, or `/iteminfo wishlists`) lists what each of them is after. `/iteminfo guild` stops sharing yours.

### Gathering

Herbs and ores tell which plants and veins they come from, the skill needed
and the zones, in tooltips and in the window. The *Herbalism* and *Mining*
categories under *Gathering* list everything by skill. Skinning and fishing
are not covered.

### Places on the map

Click a vendor, a creature, a quest giver or a gathering zone in the window to
open the world map on it, marked with a cross; click it again to take the
mark off. With TomTom installed, a waypoint is set as well. The wishlist pins
show vendors, quest givers, herbs and veins besides the creatures that drop.

### Compare items side by side

![Items compared side by side](https://raw.githubusercontent.com/simsekahmett/iteminfo-forever/main/docs/screenshots/compare.png)

Click **Compare** beside the wishlist star, on as many items as you like: they open side by side in a window of their own. Their stats line up row by row, and each item tells how much it differs from the first one, in green when it's better. Right-click an item's name to compare the others against it. **Ctrl-Alt-click** an item in your bags or a chat link to add it (`/iteminfo compareclick` changes the click).

**Share** sends the comparison to party, raid or guild chat, or in a whisper, so players without ItemInfo can compare too: each item's link with how its stats differ from the first one's.

### Look up any item in one click

Found an ingredient and want to know what it makes, or how to get its recipe? No need to type its name:

- **Alt-click** the item in your bags, the bank, the loot window, at a vendor, at the auction house or in chat, and ItemInfo opens on it. Prefer another modifier? `/iteminfo click ctrl-alt`, `shift-alt` or `off`.
- **Bind a key**, or a gamepad button, to *Look up the item under the mouse* in the game's key bindings (AddOns, ItemInfo), and press it while hovering an item.
- **Shift-click into the search box:** while it has focus, a shift-click on an item fills it in, just like the auction house.

### A database that looks after itself

- Scans the client's items in the background on first login. You can search while it runs; it pauses in combat and resumes after a logout.
- Scans again by itself only after a game patch. Items you come across in game are added right away.
- Tells you the state of the database on every login.
- Tells you when a newer version is out, learnt from the other ItemInfo users in your guild and group.
- After an update, shows once what the new version brings.

## Character items

Item tooltips tell which of your characters on the realm have an item: worn, in the bags, in the bank or in the mail. *Character items* in the window lists everything they have, and searching and filtering work in it.

A character is counted once you have logged in on it, its bank once the bank has been opened and its mail once the mailbox has. Items you mail to your own character are added to its mail right away. `/iteminfo forget <name>` removes a character that is gone.

## Commands

- `/iteminfo` or `/ii` - open or close the window
- `/iteminfo <name>` - search, and open the item if the name is exact
- `/iteminfo <link or ID>` - open an item
- `/iteminfo update` - look for items missing from the database
- `/iteminfo rebuild` - rebuild the item database from scratch
- `/iteminfo settings` - choose what item tooltips show, in which order, and how much of it
- `/iteminfo tooltip` - show or hide the crafting info in tooltips
- `/iteminfo chat` - turn the item links in chat on or off
- `/iteminfo questitems` - tell in tooltips when a quest item is no longer needed, or stop
- `/iteminfo minimap` - show or hide the minimap button
- `/iteminfo click <modifier>` - the modifier of a look-up click: `alt` (default), `ctrl-alt`, `shift-alt` or `off`
- `/iteminfo compare` - open or close the comparison
- `/iteminfo compare share <channel>` - tell the comparison in chat: `party`, `raid`, `guild` or `w <name>`
- `/iteminfo compareclick <modifier>` - the modifier of a click that adds an item to the comparison: `ctrl-alt` (default), `alt`, `shift-alt` or `off`
- `/iteminfo creature <mode>` - what creature tooltips show: `all` (default), `wishlist` or `off`
- `/iteminfo target` - list every item your target drops
- `/iteminfo wishlist` - open your wishlist
- `/iteminfo forget <name>` - forget the items of a character that is gone
- `/iteminfo shop` - open or close the shopping list
- `/iteminfo professions` - open or close the guild professions
- `/iteminfo wishlists` - open or close the guild wishlists
- `/iteminfo alerts` - turn the wishlist alerts on or off
- `/iteminfo map` - show or hide the wishlist stars on the world map
- `/iteminfo news` - show what is new in this version

## Languages

Item, spell, profession and zone names always appear in your client's language. The interface itself is translated to German, French, Spanish, Portuguese, Italian, Russian, Korean, Simplified and Traditional Chinese.

## Good to know

- Items that are hidden until they first drop on your server can't be scanned yet. `/iteminfo update` looks for them again.
- Enchants are listed by their spell, since they create no item.
- Vendor buy prices are recorded when you open a vendor; they are not part of the shipped data.
- The crafting cost only knows the auction prices Auctionator has from your scans. A reagent that is itself crafted is counted at its price, not at the cost of making it, and the auction deposit is left out of the profit.
- Drop chances are not part of the data: a creature's tooltip tells what it can drop, not how often. A map star marks one spawn point of a creature, roughly where it is.
- Which scroll a mage deciphers is up to the server: the scrolls listed are the possible ones, as gathered by players, and may be incomplete.
- Replaces a separate profession tooltip addon. If you run one alongside, the same info shows twice.

## Credits

Recipe data is derived from AtlasLootClassic (GPL-2.0), vendor, NPC and quest data from QuestieDB, and the item scan and the chat completion are adapted from ItemAutocomplete by Elliott Linder (MIT). ItemInfo is released under the GPL-2.0.

Found a bug or a missing recipe? Open an issue on GitHub: https://github.com/simsekahmett/iteminfo-forever
