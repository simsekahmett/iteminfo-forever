<p align="center"><img src="docs/logo.png" alt="ItemInfo Forever" width="200"></p>

# ItemInfo

**An in-game item encyclopedia for World of Warcraft: Forever.**

Search every item in the game, see how it is crafted, what it is used for,
which recipe teaches it and who sells that recipe, in a window of its own and
in every item tooltip. No dependencies: the database ships with the addon.
With Auctionator, tooltips also tell what crafting an item costs.

## Features

### Themes

Three looks for ItemInfo's windows, picked in the settings
(`/iteminfo settings`) and applied with a reload:

- **Classic**, the game's own dialog frames and buttons (the default).
- **Modern**, flat and dark.
- **Forever**, the framed panels of the Forever client's own windows.

![The window in the Classic theme](docs/screenshots/theme-classic.png)

![The window in the Modern theme](docs/screenshots/theme-modern.png)

![The window in the Forever theme](docs/screenshots/theme-forever.png)

### Encyclopedia window

![The encyclopedia window: a category tree, search results and the details of Green Silk Pack](docs/screenshots/window.png)

- **Search every item.** Type any part of a name: `green` lists everything
  with "green" in it. Works in your client's language.
- **Search by what an item does.** Weapons, armor and bags are found by
  their tooltips too: `18 slot` lists the 18 slot bags, `hit 1%` the items
  that improve your chance to hit by 1%. The words must be on one line of
  the tooltip, in any order, and numbers match whole.
- **Browse by category.** A tree of the game's own item classes and
  subclasses, plus every profession with its recipes ordered by skill.
- **Filter the results.** The *Filter* button narrows any search or category
  to item qualities, a range of required levels and the types of weapons and
  armor (daggers, cloth and so on). With a filter on, no name
  is needed: tick *Epic*, enter 50 to 60, and every such item is listed.
- **Search by reagent.** Tick *Used in* in the *Filter* panel and search for
  a reagent: `wool cloth` lists everything made with Wool Cloth, in any
  category. An exact name stands alone, so `linen cloth` leaves out what
  takes Bolts of Linen Cloth.
- **Sort the results.** The *Sort* button orders them by name, quality,
  required level, item level or sell price, and bags and quivers by their
  number of slots. Pick the same order again to reverse it.
- **Tier sets.** The *Tier sets* button lists the pieces of the T0, T0.5
  and Forever's T1 sets, set by set, for your class or every class. The
  T0.5 pieces Forever's quests offer for each role are listed as *T0.5
  roles*, and the rare and epic PvP class sets of Forever are there too, for
  either faction.
- **Raids.** The *Raids* category lists the loot of Hyjal Summit, Barrow Deeps
  and Onyxia's Lair boss by boss. Loot the game keeps hidden until it has
  dropped is found by its name all the same.
- **Dungeons.** The *Dungeons* category lists the loot of each dungeon boss
  by boss, the loot Forever added to them included.
- **Camping.** The *Camping* category lists the camp objects of every
  profession, from the campfire kits to the Fishing Hut, profession by
  profession.
- **PvP gear.** The *PvP gear* category lists the honor gear of the PvP vendors
  for each faction by PvP rank: the rare pieces the seals upgrade and the epic
  pieces they give, and at rank 14 the Premier weapons, shields and tomes. The
  seals follow in a section of their own, then what has no known rank, the
  cloaks and insignia among it. Pick a class under a
  faction to see only what it can wear, the epic pieces its seals give
  included. *PvP reputation* lists what the battleground factions sell.
- **How it's made.** Profession, required skill, when the recipe turns
  yellow and green, reagents and the amount created.
- **Where the recipe comes from.** The recipe item, the vendors who sell it
  with their zone and coordinates, the creatures that drop it, or whether a
  trainer teaches it.
- **What it's used for.** Every recipe the item is a reagent of.
- **Quest rewards.** The quests that reward the item, with their level, zone
  and quest giver.
- **Prices.** What a vendor pays you for the item, and what a vendor charges
  for it once you have visited one.
- **Everything is a link.** Click a reagent, a product or a recipe to open
  it, *Back* returns. Shift-click links the item in chat, Ctrl-click tries
  a piece of gear on in the dressing room, in the comparison too.

Drag a bottom corner of the window to resize it. For larger text, pick a **Text size** of up to 150% in the tooltip settings (`/iteminfo settings`): ItemInfo's windows grow along with their text.

### Item tooltips

Hover an item anywhere (bags, auction house, vendors, chat links) and its
tooltip gains:

- for a recipe, whether you know it, can learn it now or at which skill,
  and the same for your other characters on the realm,
- the profession and skill that make it, with the reagents,
- where to get the recipe, limited to vendors of your faction,
- for a mage's undeciphered scroll, the scrolls it may turn into, and for a
  deciphered one, where it may come from,
- the quests that ask for it, those in your quest log first,
- the quests that reward it, with their level and zone,
- for a piece of Dungeon Set 2 (T0.5), the Dungeon Set 1 (T0) piece its
  quest takes, and for a T0 piece the T0.5 pieces it becomes, each with
  whether you already have it; a T0.5 piece offered for a role also names
  the other roles' pieces its quest offers in its place,
- which vendors sell the item itself, the nearest first, with coordinates
  for those in your zone. A vendor whose faction you are Honored with, or
  more, shows its price with your 10% discount, and the title shows that
  price with the full one in brackets,
- which creatures drop it and their levels, or that it is a world drop and
  the levels it mostly drops at. Bosses of dungeons and raids show their drop
  rate,
- the recipes it is used in, with the icons of the professions involved.
  Hold **Shift** to unfold a long list.

![Item tooltips: how an item is made, where its recipe is sold, and what it is used in](docs/screenshots/tooltips.png)

The quests that reward an item, colored by difficulty:

![Idol of Shifting Tides: the quests that reward it, with their level and zone](docs/screenshots/tooltip-quests.png)

The vendors of an item, the nearest first:

![Sweet Nectar: its vendors, the nearest first with coordinates](docs/screenshots/tooltip-vendors.png)

The creatures that drop an item:

![Krol'dok Warplate Chest: the creature that drops it](docs/screenshots/tooltip-drops.png)

Holding **Shift** unfolds the full list:

![Holding Shift unfolds every recipe Golden Pearl is used in](docs/screenshots/tooltip-shift.png)

A quest item that no quest needs anymore says so, which frees a bag slot
without guessing: *No longer needed for quests*, and the quests completed.
ItemInfo stays cautious and says nothing unless:

- every quest known to use the item, for your race and class, is completed
  by this character, none is in your quest log, and none is repeatable,
- a quest that hands the item out has its next quest in the chain completed
  too,
- the item is bound, less than rare, and no recipe uses it.

Quests are only judged by their completion, so an item stays needed while
a quest that uses it is merely out of reach. `/iteminfo questitems` turns
this off.

#### Crafting cost

With [Auctionator](https://www.curseforge.com/wow/addons/auctionator)
installed, the tooltip of a crafted item tells what crafting it costs at the
prices of your last Auctionator scan:

- each reagent is counted at its auction price, or at what a vendor asks for
  it when it has none (not for what a vendor of the Darkmoon Faire or one
  with a limited stock sells),
- *To buy* is what is left to pay once the reagents in your bags and bank
  are taken off, or *You have every reagent*,
- the auction price of the item and the profit of selling it, after the 5%
  the auction house keeps,
- hold **Shift** for the price of each reagent and how many you have.

The cost of an item made by several recipes is the cheapest one. Prices
more than 3 days old are grayed out, and a reagent with no price makes the
cost *at least* what the others add up to, with no profit. With no auction
price for any reagent, or without Auctionator, the section stays empty.

A **Waylaid Crate** is filled with any one of several bundles. Its tooltip
tells the cheapest one at your Auctionator prices, and **Shift** lists the
others with theirs. It is a section of its own, **Waylaid Crate** in the
tooltip settings, so it can be turned off or kept for Shift.

![Holding Shift compares every bundle of a Waylaid Crate, the cheapest first](docs/screenshots/tooltip-waylaid-crate.png)

#### Choose what tooltips show

`/iteminfo settings`, or a right-click on the minimap button, opens the
tooltip settings. Every section of item tooltips has a row there:

- **Order:** move a section up or down, to have vendors before recipes, say.
- **Shown:** *Always*, *With Shift* (a line tells there is more, Shift shows
  it), or *Off*.
- **Lines:** how many lines a list shows, and how many while Shift is held.
  At 0, a list keeps only its title and how many there are.
- **Details:** click a section's name to leave out parts of it, such as the
  zone, coordinates or price of vendors, the reagents of a recipe, or guild
  members.

The *Compact* and *Minimal* presets put where to buy or loot an item first and
trim the rest; *Default* puts everything back as it was. A tooltip beside the
window shows the result on the last item you looked at, and Shift unfolds it.
The settings are saved for every character.

Turn it off with `/iteminfo tooltip` if you only want the window.

The recipes a character knows are only listed in its profession windows:
open each of them once on every character, and ItemInfo remembers them.

### Item links in chat

Type `[` and the start of a name in the chat, e.g. `[thunder`, and the matching
items are listed above the input. **Tab**, **Enter** or a click writes the one
picked as its link, the arrows move through the list, showing each tooltip, and **Esc** closes it. In
combat the game keeps the keys for the chat, so only a click picks an item.
`/iteminfo chat` turns it off. ItemAutocomplete is not needed for this; while
it is loaded, ItemInfo leaves the chat to it.

### Crafters of your guild

The ItemInfo users of a guild share the recipes their characters know, so you
know whom to ask:

- the tooltip of a crafted item lists the members of your guild who can make
  it, and the tooltip of a recipe those who know it already. Those online
  come first, in the color of their class, the others are grayed out. Hold
  **Shift** to see more of them.
- the window lists them under the recipe. Click one to whisper them, or for
  an alt, the character that shared it.

Your characters are shared with the guild they are in: an alt in another
guild is not. Recipes are sent once, then only when a character learns a
new one. `/iteminfo guild` stops sharing yours, and tells the guild to
forget them.

The tooltip of a recipe also names the guild members who have its
profession but don't know it yet, so you know whom to hand it to. The skill
is not shared: some of them may not be able to learn it yet.

*Guild professions* in the window, the ItemInfo tab at the side of the game's
guild window, or `/iteminfo professions`, lists who has
which profession and how many recipes each of them knows. Under each
profession, *Recipes nobody in your guild knows* unfolds the recipes learnt
from a recipe item that are still missing. Only ItemInfo users are counted,
for the professions whose window they have opened.

### Wishlists of your guild

The ItemInfo users of a guild share the wishlists of their characters too:
the tooltip of an item names who wants it, and *Guild wishlists* in the
window, the star tab at the side of the game's guild window, or
`/iteminfo wishlists`, lists what each member is after. `/iteminfo guild`
stops sharing yours, along with your recipes. The settings
(`/iteminfo settings`) turn the sharing of each on its own, and hide the tabs
on the guild window.

### What a creature drops

Hover a creature, or target it, and its tooltip lists the few items worth
knowing that it drops, out of what may be over a hundred:

- the items on your wishlist, always, marked with a star,
- then what the quests in your quest log ask for,
- then the three most notable: items few other creatures drop come first,
  being this creature's own loot, then better quality, recipes of your
  professions you don't know yet, and armor you can wear. Poor and common
  items are left out. A boss shows each item's drop rate.
- Hold **Shift** to unfold up to fifteen. The look-up key (see below) opens
  every item the creature drops in the window, and so does `/iteminfo target`.

Choose what creature tooltips show with `/iteminfo creature`: `all` (the
default), `wishlist` (only items on your wishlist) or `off`.

### Wishlist

Click the star beside an item's name in the window to add it to the wishlist
of your character, the *Wishlist* category lists them. They are grouped by
the zones where they are sold, dropped or rewarded, the zone you are in
first, so you know where to go. An item is listed under each of its zones;
crafted items and world drops have a group of their own.

Then, out in the world:

- **Targeting a creature** that drops one of them tells you in chat, with a
  sound. A creature is announced again after five minutes at the earliest.
- **Opening a vendor** that sells one of them tells you as well.
- **Getting one** takes it off the list. Having some already is fine, the
  next one counts.
- **Crafted items:** the tooltip of each reagent shows how many you have out
  of how many it takes, the chat tells when you loot more, and when you have
  every reagent. The window shows the same beside each reagent.

Turn the alerts off, or on again, with `/iteminfo alerts`.

An item on the wishlist says so in its tooltip:

![Coyote Jawbone: its tooltip tells it is on the wishlist](docs/screenshots/tooltip-wishlist.png)

The world map shows a star where each creature that drops an item on your
wishlist is, on its zone's map and on the continent's, so you know where to
go. A zone's map has a star at each place the creature spawns at, up to ten
spread over where it roams, the continent's map one per creature. Hover a
star for the creature and its items. `/iteminfo map` shows or hides the
stars.

![Coyote Jawbone on the wishlist: stars on the Badlands map where the coyotes that drop it are](docs/screenshots/wishlist-map.png)

### Shopping list

![The shopping list: two flasks to make, and their materials with how many are at hand](docs/screenshots/shoppinglist.png)

Below a recipe in the window, *Add to shopping list* plans one craft of it.
`/iteminfo shop` opens the list: how many of each you make, what to craft
first, and every material with how many your bags and bank hold and what the
rest costs at the prices known. It opens beside the auction house when there
is something to make, unless you untick that in `/iteminfo settings`. Reagents that are crafted themselves, such as
bolts of cloth, are broken down into their own materials; what vendors sell,
transmutes and leather conversions are not, unless you right-click them.

*Ask guild* writes the materials you are missing to guild chat with their
links, those vendors sell left out, so that members without ItemInfo see them
too.

### Gathering

Herbs and ores tell which plants and veins they come from, the skill needed
and the zones, in tooltips and in the window. The *Herbalism* and *Mining*
categories under *Gathering* list everything by skill. Skinning and fishing
are not covered.

### Places on the map

Click a vendor, a creature, a quest giver or a gathering zone in the window to
open the world map on it, marked with a cross; click it again to take the
mark off. With TomTom installed, a waypoint is set as well. The wishlist pins
show vendors, quest givers, herbs, veins and objects such as Blood of Heroes
besides the creatures that drop. Objects found in many places, such as world
chests, are left out.

### Compare items side by side

![Three pieces of plate armor side by side: their armor, stats and Equip effects lined up row by row, with how much each differs from the gauntlets, the reference](docs/screenshots/compare.png)

- **As many as you like.** The *Compare* button beside the wishlist star
  puts the item into the comparison; the second one opens a window with an
  item in each column. More than fit on screen page sideways, with the
  arrows or Shift and the mouse wheel.
- **Stats line up.** Every line of the tooltips with a number (`+14
  Stamina`, `Equip: Improves your chance to hit by 1%.`) gets a row of its
  own, so the same stat of every item is side by side, along with the type,
  item and required level, and prices.
- **Against a reference.** The first item is the reference, the others tell
  how much more or less they have, in green when it's better. Right-click an
  item's name to make it the reference.
- **Ctrl-Alt-click** an item anywhere, bags or chat links included, to add
  it. Pick another modifier, or turn it off, with `/iteminfo compareclick`.
- **Share it.** The *Share* button sends the comparison to party, raid or
  guild chat, or in a whisper, so players without ItemInfo can compare too:
  the reference's link, then each other item's link with how its stats differ,
  such as `+11 Armor, -3 Agility`. Up to five items are shared.

### Look up any item in one click

- **Alt-click** an item anywhere: bags, bank, loot, vendors, the auction
  house, chat links. The window opens with its name searched and its details
  shown, how to get its recipe included. Pick another modifier, or turn it
  off, with `/iteminfo click` (any but the compare click's).
- **A key of your own.** Bind *Look up the item under the mouse* in the
  game's key bindings (AddOns, ItemInfo) and press it while hovering an item.
  A gamepad button works too. Over a creature, it lists every item the
  creature drops. With neither under the mouse, it opens or closes the window.
- **Shift-click into the search box.** While the search box has focus, a
  shift-click on an item fills it in, as the auction house's does.

### Item database

- Scanned from your client in the background on first login; items found so
  far are searchable while it runs. It pauses in combat and resumes after a
  logout.
- Scanned again by itself only after a game patch. Otherwise it is updated
  when you ask for it, and items you come across in game are added right away.
- On every login, ItemInfo reports the state of the database in chat.

### What's new

After an update, a page tells once what the new version brings. It is not
shown on a fresh install, nor in combat, and `/iteminfo news` brings it back.

### Update notice

Addons cannot reach the internet, so ItemInfo compares versions with the
other ItemInfo users of your guild and group. When one of them has a newer
version, a single line in chat tells you so.

## Character items

Item tooltips tell which of your characters on the realm have an item: worn, in the bags, in the bank or in the mail. *Character items* in the window lists everything they have, and searching and filtering work in it.

A character is counted once you have logged in on it, its bank once the bank has been opened and its mail once the mailbox has. Items you mail to your own character are added to its mail right away. `/iteminfo forget <name>` removes a character that is gone.

## Installation

1. Download the latest release, or this repository.
2. Copy the `ItemInfo` folder into
   `World of Warcraft/_forever_/Interface/AddOns/`.
3. Restart the game. The first scan starts a few seconds after login.

## Usage

Click the book icon on the minimap, or use a command:

| Command | |
| --- | --- |
| `/iteminfo` or `/ii` | Open or close the window |
| `/iteminfo <name>` | Search, and open the item if the name is exact |
| `/iteminfo <link or ID>` | Open an item |
| `/iteminfo update` | Look for items missing from the database |
| `/iteminfo rebuild` | Rebuild the item database from scratch |
| `/iteminfo settings` | Choose what item tooltips show, in which order, and how much of it |
| `/iteminfo tooltip` | Show or hide the crafting info in item tooltips |
| `/iteminfo chat` | Turn the item names in chat on or off |
| `/iteminfo questitems` | Tell in tooltips when a quest item is no longer needed, or stop |
| `/iteminfo minimap` | Show or hide the minimap button |
| `/iteminfo click <modifier>` | The modifier of a look-up click: `alt` (default), `ctrl-alt`, `shift-alt` or `off` |
| `/iteminfo compare` | Open or close the comparison |
| `/iteminfo compare share <channel>` | Tell the comparison in chat: `party`, `raid`, `guild` or `w <name>` |
| `/iteminfo compareclick <modifier>` | The modifier of a click that adds an item to the comparison: `ctrl-alt` (default), `alt`, `shift-alt` or `off` |
| `/iteminfo creature <mode>` | What creature tooltips show: `all` (default), `wishlist` or `off` |
| `/iteminfo target` | List every item your target drops |
| `/iteminfo wishlist` | Open your wishlist |
| `/iteminfo forget <name>` | Forget the items of a character that is gone |
| `/iteminfo shop` | Open or close the shopping list |
| `/iteminfo alerts` | Turn the wishlist alerts on or off |
| `/iteminfo map` | Show or hide the wishlist stars on the world map |
| `/iteminfo guild` | Share your recipes and wishlist with your guild, or stop |
| `/iteminfo professions` | Open or close the guild professions |
| `/iteminfo wishlists` | Open or close the guild wishlists |
| `/iteminfo news` | Show what is new in this version |
| `/iteminfo help` | List the commands |

Other addons and macros can call `ItemInfo.Toggle()`, `ItemInfo.Search(text)`,
`ItemInfo.ShowItem(itemId)`, `ItemInfo.LookUpHovered()`,
`ItemInfo.ShowWishlist()` and `ItemInfo.ToggleWishlist(itemId)`.

## Languages

Item, spell, profession and zone names come from the game client, so they are
always in your language, and each language keeps an item database of its own.

The interface is translated to German, French, Spanish, Portuguese, Italian,
Russian, Korean, Simplified and Traditional Chinese. Vendor names are
localized for the same languages. To add or fix a translation, edit
`ItemInfo/Locales/Locales.lua`.

## Known limits

- Items that are hidden until they first drop on your server cannot be
  scanned. Run `/iteminfo update` to look for them again.
- Enchants are listed by their spell, since they create no item.
- The skill at which a recipe turns yellow and green is unknown for the
  recipes that are new in Forever.
- What a vendor charges is not part of the shipped data, it is recorded when
  you open a vendor.
- The crafting cost only knows the auction prices Auctionator has, and counts
  one recipe at a time: a reagent that is itself crafted is counted at its
  price, not at the cost of making it. The deposit is left out of the profit.
- Drop chances are not part of the data, a creature's tooltip tells what it
  can drop, not how often. Creatures new in Forever are not known yet.
- Which scroll a mage deciphers is up to the server. The scrolls listed are
  the possible ones, as gathered by players, and may be incomplete.

## Development

```
ItemInfo/        the addon
  Core/          scanner, lookups, tooltips, slash commands
  UI/            window, lists, minimap button
  Data/          generated recipe, vendor, NPC and quest data
  Locales/       interface translations
  Media/         logo
tools/           data generator
tests/           offline test harness
```

`tools/gen_data.py` regenerates `ItemInfo/Data` from a local AddOns folder
that holds AtlasLootContinued (with its DungeonsAndRaids module, for the
drop rates) and QuestieDB. `tests/harness.py` loads the
addon in Lua 5.1 against a stubbed WoW API with a simulated item server, and
runs a scenario over the scan, the search, the window and the tooltips.

The reagents come from the client's `SpellReagents` table with the server's
hotfixes, saved as `tools/cache/SpellReagents.csv` (not committed). Get the
current build's from
`https://wago.tools/db2/SpellReagents/csv?build=<build>&useHotfixes=true`;
without it AtlasLoot's reagents are used. The class restrictions of the PvP gear
come from the `ItemSparse` table of the same site, saved as
`tools/cache/ItemSparse.csv`; the tool needs it.

```sh
pip install cbor2 lupa
python3 tools/gen_data.py "<path to Interface/AddOns>" ItemInfo/Data
python3 tests/harness.py          # enUS
python3 tests/harness.py deDE     # any other locale
```

## Releasing

Releases are built by the [BigWigs packager](https://github.com/BigWigsMods/packager)
on GitHub Actions and uploaded to CurseForge and GitHub:

```sh
git tag -a v1.0.0 -m "v1.0.0"
git push origin v1.0.0
```

A release with news for the players adds an entry on top of `NOTES` in
`ItemInfo/UI/WhatsNew.lua`, with its texts in `ItemInfo/Locales/Locales.lua`.
Players who have not seen the newest entry get the page once.

A tag containing `beta` or `alpha` (`v1.0.0-beta1`) is published as such. The
tests run first, a failing test stops the release. The version in the TOC is
filled in from the tag, and the changelog from the commits since the last tag.

One-time setup:

1. Add `## X-Curse-Project-ID: <id>` to `ItemInfo/ItemInfo.toc`, the ID is on
   the project's CurseForge page.
2. Create a [CurseForge API token](https://authors.curseforge.com/#/settings/api-tokens)
   and save it as the repository secret `CF_API_TOKEN`.

## Credits and license

ItemInfo is released under the GPL-2.0, see `ItemInfo/LICENSE`.

- Recipe data is derived from **AtlasLootClassic** (GPL-2.0).
- Vendor, drop, NPC and quest data is derived from **QuestieDB**.
- The item scan is adapted from **ItemAutocomplete** by Elliott Linder (MIT).

The details are in `ItemInfo/NOTICE.md`.
